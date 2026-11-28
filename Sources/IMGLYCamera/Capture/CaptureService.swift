@preconcurrency import AVFoundation
import Foundation
import UIKit
@_spi(Internal) import IMGLYCore

/// Manages the camera and microphone device state and provides a stream of `CaptureStreamUpdate`s.
final class CaptureService: NSObject, CaptureSource, @unchecked Sendable {
  private let videoOrientation: AVCaptureVideoOrientation = .portrait
  weak var delegate: CaptureServiceDelegate?

  private(set) var isStreaming = false
  private(set) var isRecording = false

  private(set) var isFlipped = false
  private(set) var cameraMode: CameraMode = .standard

  var currentlyRecordedClipDuration: CMTime?

  private let captureType: CaptureType

  private let videoFileType = AVFileType.mp4
  private let videoFileExtension = "mp4"
  private let videoCodec = AVVideoCodecType.h264

  static var isMultiCamSupported: Bool {
    AVCaptureMultiCamSession.isMultiCamSupported
  }

  static var hasCamera: Bool {
    let cameraDiscovery = AVCaptureDevice.DiscoverySession(
      deviceTypes:
      [.builtInDualCamera,
       .builtInDualWideCamera,
       .builtInTelephotoCamera,
       .builtInTripleCamera,
       .builtInUltraWideCamera,
       .builtInWideAngleCamera],
      mediaType: .video,
      position: .unspecified,
    )
    return !cameraDiscovery.devices.isEmpty
  }

  static func authorizationStatus(for mediaType: AVMediaType) -> AVAuthorizationStatus {
    AVCaptureDevice.authorizationStatus(for: mediaType)
  }

  static func requestAccess(for mediaType: AVMediaType) async -> Bool {
    await AVCaptureDevice.imgly.requestAccess(for: mediaType)
  }

  // MARK: -

  private lazy var queue = DispatchQueue(label: "ly.img.camera", qos: .userInteractive)

  // This is either an AVCaptureSession or an AVCaptureMultiCamSession, depending on the device.
  let captureSession: AVCaptureSession
  private var streamingContinuation: AsyncThrowingStream<CaptureStreamUpdate, Swift.Error>.Continuation?

  private var camera1Input: AVCaptureDeviceInput?
  private var camera2Input: AVCaptureDeviceInput?
  private var audioInput: AVCaptureDeviceInput?

  private var camera1Connection: AVCaptureConnection?
  private var camera2Connection: AVCaptureConnection?

  private let videoOutput1 = AVCaptureVideoDataOutput()
  private let videoOutput2 = AVCaptureVideoDataOutput()
  private let audioOutput = AVCaptureAudioDataOutput()
  private let photoOutput = AVCapturePhotoOutput()
  private let photoOutput2 = AVCapturePhotoOutput()
  private var photoConnection: AVCaptureConnection?
  private var photoConnection2: AVCaptureConnection?

  private var recorder1: VideoRecorder?
  private var recorder2: VideoRecorder?

  private var remainingRecordingDuration: CMTime = .positiveInfinity

  private var requiresAudio: Bool {
    captureType != .photo
  }

  private var requiresPhotoOutput: Bool {
    captureType != .video
  }

  // MARK: -

  init(captureType: CaptureType) {
    self.captureType = captureType
    captureSession = AVCaptureMultiCamSession.isMultiCamSupported ? AVCaptureMultiCamSession() : AVCaptureSession()

    super.init()

    captureSession.automaticallyConfiguresApplicationAudioSession = false

    configure()
    rewireConnections(cameraMode: cameraMode, isFlipped: isFlipped)
  }

  private func configure() {
    captureSession.beginConfiguration()

    if captureSession.canAddOutput(videoOutput1) {
      captureSession.addOutputWithNoConnections(videoOutput1)
    }

    if captureSession.canAddOutput(videoOutput2) {
      captureSession.addOutputWithNoConnections(videoOutput2)
    }

    if requiresPhotoOutput {
      if captureSession.canAddOutput(photoOutput) {
        captureSession.addOutputWithNoConnections(photoOutput)
      }
      // Second photo output for dual-camera capture. Only multicam sessions allow more than one.
      if AVCaptureMultiCamSession.isMultiCamSupported, captureSession.canAddOutput(photoOutput2) {
        captureSession.addOutputWithNoConnections(photoOutput2)
      }
    }

    videoOutput1.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
    videoOutput2.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]

    camera1Input = backCameraInput()
    camera2Input = frontCameraInput()

    if requiresAudio {
      attachAudio()
    }

    videoOutput1.setSampleBufferDelegate(self, queue: queue)
    videoOutput2.setSampleBufferDelegate(self, queue: queue)

    captureSession.commitConfiguration()
  }

  private func attachAudio() {
    if captureSession.canAddOutput(audioOutput) {
      captureSession.addOutputWithNoConnections(audioOutput)
    }
    if let input = microphoneInput(), captureSession.canAddInput(input) {
      audioInput = input
      captureSession.addInputWithNoConnections(input)
      let connection = AVCaptureConnection(inputPorts: input.ports, output: audioOutput)
      captureSession.addConnection(connection)
    }
    audioOutput.setSampleBufferDelegate(self, queue: queue)
  }

  private func removePhotoConnections() {
    if let connection = photoConnection {
      captureSession.removeConnection(connection)
      photoConnection = nil
    }
    if let connection = photoConnection2 {
      captureSession.removeConnection(connection)
      photoConnection2 = nil
    }
  }

  private func attachPhotoConnectionIfNeeded(
    for input: AVCaptureDeviceInput,
    output: AVCapturePhotoOutput,
  ) -> AVCaptureConnection? {
    guard requiresPhotoOutput else { return nil }
    let connection = AVCaptureConnection(inputPorts: input.ports, output: output)
    connection.automaticallyAdjustsVideoMirroring = false
    connection.isVideoMirrored = input.device.position == .front
    connection.videoOrientation = videoOrientation
    captureSession.addConnection(connection)
    return connection
  }

  private func frontCameraInput() -> AVCaptureDeviceInput? {
    guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front) else {
      return nil
    }
    return try? AVCaptureDeviceInput(device: device)
  }

  private func backCameraInput() -> AVCaptureDeviceInput? {
    guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else {
      return nil
    }
    return try? AVCaptureDeviceInput(device: device)
  }

  private func microphoneInput() -> AVCaptureDeviceInput? {
    guard let device = AVCaptureDevice.default(for: .audio) else {
      return nil
    }
    return try? AVCaptureDeviceInput(device: device)
  }

  // MARK: - Connections

  func setCameraMode(_ cameraMode: CameraMode) {
    guard cameraMode != self.cameraMode else { return }
    if cameraMode.isMultiCamera, !AVCaptureMultiCamSession.isMultiCamSupported {
      return
    }
    rewireConnections(cameraMode: cameraMode, isFlipped: isFlipped)
  }

  func flipCamera() {
    rewireConnections(cameraMode: cameraMode, isFlipped: !isFlipped)
  }

  private func rewireConnections(cameraMode: CameraMode, isFlipped: Bool) {
    queue.async { [weak self] in
      guard let self else { return }

      defer {
        self.cameraMode = cameraMode
        self.isFlipped = isFlipped
      }

      captureSession.beginConfiguration()

      if let camera1Connection {
        captureSession.removeConnection(camera1Connection)
        self.camera1Connection = nil
      }

      if let camera2Connection {
        captureSession.removeConnection(camera2Connection)
        self.camera2Connection = nil
      }

      removePhotoConnections()

      if let input = isFlipped ? camera2Input : camera1Input {
        if !AVCaptureMultiCamSession.isMultiCamSupported,
           let oldInput = isFlipped ? camera1Input : camera2Input {
          // If we don’t have multicam support, we must remove the old input.
          captureSession.removeInput(oldInput)
        }

        // For multicam sessions, this is skipped after the first time.
        // For single cam sessions, the connection is re-established every time.
        if captureSession.canAddInput(input) {
          captureSession.addInputWithNoConnections(input)
        }

        let connection = AVCaptureConnection(inputPorts: input.ports, output: videoOutput1)
        camera1Connection = connection
        connection.automaticallyAdjustsVideoMirroring = false
        connection.isVideoMirrored = input.device.position == .front
        connection.videoOrientation = videoOrientation
        connection.preferredVideoStabilizationMode = .standard
        captureSession.addConnection(connection)

        photoConnection = attachPhotoConnectionIfNeeded(for: input, output: photoOutput)
      }

      if AVCaptureMultiCamSession.isMultiCamSupported, cameraMode.isMultiCamera {
        if let input = isFlipped ? camera1Input : camera2Input {
          if captureSession.canAddInput(input) {
            captureSession.addInputWithNoConnections(input)
          }
          let connection = AVCaptureConnection(inputPorts: input.ports, output: videoOutput2)
          camera2Connection = connection
          connection.automaticallyAdjustsVideoMirroring = false
          connection.isVideoMirrored = input.device.position == .front
          connection.videoOrientation = videoOrientation
          connection.preferredVideoStabilizationMode = .standard
          captureSession.addConnection(connection)

          photoConnection2 = attachPhotoConnectionIfNeeded(for: input, output: photoOutput2)
        }
      }

      captureSession.commitConfiguration()
    }
  }

  // MARK: -

  func resumeStreaming(with flashMode: FlashMode) -> AsyncThrowingStream<CaptureStreamUpdate, Swift.Error> {
    startRunning()
    setFlash(mode: flashMode)
    return .init { continuation in
      streamingContinuation = continuation

      continuation.onTermination = { [weak self] _ in
        guard let self else { return }
        stopRunning()
      }
    }
  }

  func pauseStreaming(callback: (@MainActor () -> Void)?) {
    stopRunning(callback: callback)
  }

  private func startRunning() {
    queue.async { [weak self] in
      guard let self else { return }
      if requiresAudio {
        DispatchQueue.main.sync {
          do {
            AVAudioSession.push()
            try AVAudioSession.prepareForRecording()
          } catch {
            print("Couldn't prepare session for recording")
          }
        }
      }
      captureSession.startRunning()
      isStreaming = true
    }
  }

  private func stopRunning(callback: (@MainActor () -> Void)? = nil) {
    guard isStreaming else { return }

    isStreaming = false

    queue.async { [weak self] in
      guard let self else { return }
      captureSession.stopRunning()
      DispatchQueue.main.sync {
        callback?()
        if requiresAudio {
          do {
            try AVAudioSession.pop()
          } catch {
            print("Couldn't return session to previous mode \(error)")
          }
        }
      }
    }
  }

  // MARK: -

  func startRecording(remainingRecordingDuration: CMTime = .positiveInfinity,
                      orientation: CameraOrientation = .portrait) {
    guard remainingRecordingDuration > .zero else { return }

    guard let audioSettings = audioSettings(),
          let output1Settings = output1Settings() else { return }
    queue.async { [weak self] in
      guard let self else { return }
      isRecording = true

      let fileURL1 = URL(fileURLWithPath: NSTemporaryDirectory() + UUID().uuidString + "." + videoFileExtension)
      recorder1 = VideoRecorder(
        audioSettings: audioSettings,
        videoSettings: output1Settings,
        orientation: orientation,
        rect: cameraMode.firstRecordingRect,
      )
      recorder1?.startRecording(to: fileURL1, fileType: videoFileType)
      recorder2 = nil

      if case .dualCamera = cameraMode {
        guard let output2Settings = output2Settings() else { return }
        let fileURL2 = URL(fileURLWithPath: NSTemporaryDirectory() + UUID().uuidString + "." + videoFileExtension)
        recorder2 = VideoRecorder(
          audioSettings: audioSettings,
          videoSettings: output2Settings,
          orientation: orientation,
          rect: cameraMode.rect2 ?? .zero,
        )
        recorder2?.startRecording(to: fileURL2, fileType: videoFileType)
      }
      self.remainingRecordingDuration = remainingRecordingDuration
    }
  }

  func capturePhoto(flashMode: FlashMode, orientation: CameraOrientation = .portrait) async throws -> [Photo.Image] {
    let cameraMode = await withCheckedContinuation { continuation in
      queue.async { [self] in
        photoConnection?.videoOrientation = orientation.videoOrientation
        photoConnection2?.videoOrientation = orientation.videoOrientation
        continuation.resume(returning: self.cameraMode)
      }
    }
    let avFlashMode: AVCaptureDevice.FlashMode = switch flashMode {
    case .off: .off
    case .on: .on
    }
    if case .dualCamera = cameraMode {
      // Capture both photos in parallel; if one throws after the other succeeded,
      // delete the successful side's JPEG so it doesn't leak on disk.
      let task1 = Task { try await PhotoCapture().capture(with: photoOutput, flashMode: avFlashMode) }
      let task2 = Task { try await PhotoCapture().capture(with: photoOutput2, flashMode: avFlashMode) }
      switch (await task1.result, await task2.result) {
      case let (.success(firstURL), .success(secondURL)):
        return [
          Photo.Image(url: firstURL, rect: orientation.captureRect(cameraMode.rect1)),
          Photo.Image(url: secondURL, rect: orientation.captureRect(cameraMode.rect2 ?? .zero)),
        ]
      case let (.success(orphan), .failure(error)),
           let (.failure(error), .success(orphan)):
        try? FileManager.default.removeItem(at: orphan)
        throw error
      case let (.failure(error), .failure):
        throw error
      }
    }
    let url = try await PhotoCapture().capture(with: photoOutput, flashMode: avFlashMode)
    return [Photo.Image(url: url, rect: orientation.captureRect(cameraMode.rect1))]
  }

  func stopRecording() throws {
    guard isRecording else { return }
    isRecording = false

    if let recorder1, let recorder2 {
      Task {
        async let (firstVideoURL, recordedDuration) = recorder1.stopRecording()
        async let (secondVideoURL, _) = recorder2.stopRecording()

        let recordedClip = try await Recording(
          videos: [
            .init(url: firstVideoURL, rect: recorder1.rect),
            .init(url: secondVideoURL, rect: recorder2.rect),
          ],
          duration: recordedDuration,
        )
        self.streamingContinuation?.yield(.recording(recordedClip))
        currentlyRecordedClipDuration = nil
      }
    } else if let recorder1 {
      Task {
        async let (firstVideoURL, recordedDuration) = recorder1.stopRecording()

        let recordedClip = try await Recording(
          videos: [
            .init(url: firstVideoURL, rect: recorder1.rect),
          ],
          duration: recordedDuration,
        )
        self.streamingContinuation?.yield(.recording(recordedClip))
        currentlyRecordedClipDuration = nil
      }
    }

    recorder1 = nil
    recorder2 = nil
  }

  private func audioSettings() -> [String: NSObject]? {
    audioOutput.recommendedAudioSettingsForAssetWriter(
      writingTo: videoFileType,
    ) as? [String: NSObject]
  }

  private func output1Settings() -> [String: NSObject]? {
    videoOutput1.recommendedVideoSettings(
      forVideoCodecType: videoCodec,
      assetWriterOutputFileType: videoFileType,
    ) as? [String: NSObject]
  }

  private func output2Settings() -> [String: NSObject]? {
    videoOutput2.recommendedVideoSettings(
      forVideoCodecType: videoCodec,
      assetWriterOutputFileType: videoFileType,
    ) as? [String: NSObject]
  }

  // MARK: - Hardware Features

  var zoom: Double {
    get {
      guard let device = isFlipped ? camera2Input?.device : camera1Input?.device else { return 1 }
      return device.videoZoomFactor
    }
    set {
      guard let device = isFlipped ? camera2Input?.device : camera1Input?.device else { return }
      let minZoom = device.minAvailableVideoZoomFactor
      let maxZoom = device.maxAvailableVideoZoomFactor
      queue.async {
        let resolvedZoomFactor = max(minZoom, min(maxZoom, newValue))
        do {
          try device.lockForConfiguration()
          device.videoZoomFactor = resolvedZoomFactor
          device.unlockForConfiguration()
        } catch {
          print(error.localizedDescription)
        }
      }
    }
  }

  func setFlash(mode: FlashMode) {
    guard let device = camera1Input?.device, device.hasTorch else { return }

    queue.async {
      do {
        try device.lockForConfiguration()
        switch mode {
        case .off:
          device.torchMode = .off
        case .on:
          device.torchMode = .on
        }
        device.unlockForConfiguration()
      } catch {
        print(error.localizedDescription)
      }
    }
  }
}

// MARK: - Video / Audio Output Delegate

extension CaptureService: AVCaptureVideoDataOutputSampleBufferDelegate, AVCaptureAudioDataOutputSampleBufferDelegate {
  func captureOutput(
    _ output: AVCaptureOutput,
    didOutput sampleBuffer: CMSampleBuffer,
    from _: AVCaptureConnection,
  ) {
    if let videoDataOutput = output as? AVCaptureVideoDataOutput {
      guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
      if videoDataOutput == videoOutput1 {
        streamingContinuation?.yield(.output1Frame(pixelBuffer))

        if let recorder = recorder1 {
          recorder.recordVideoSample(sampleBuffer: sampleBuffer)
          currentlyRecordedClipDuration = recorder.recordedDuration

          // Stop recording when limit is reached
          if let duration = recorder.recordedDuration,
             duration > remainingRecordingDuration {
            try? stopRecording()
            delegate?.captureServiceDidStopRecording(self)
          }
        }
      } else {
        streamingContinuation?.yield(.output2Frame(pixelBuffer))
        recorder2?.recordVideoSample(sampleBuffer: sampleBuffer)
      }
    } else {
      recorder1?.recordAudioSample(sampleBuffer: sampleBuffer)
    }
  }
}
