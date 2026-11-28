@preconcurrency import AVFoundation
import Foundation

/// The camera and microphone that `CameraModel` records from. `CaptureService` drives the device's hardware. The
/// simulator has none, so a test sets `CameraModel.captureSourceType` to a stand-in.
protocol CaptureSource: AnyObject, Sendable {
  /// Whether the device can stream two cameras at once.
  static var isMultiCamSupported: Bool { get }
  /// Whether the device has a camera.
  static var hasCamera: Bool { get }
  static func authorizationStatus(for mediaType: AVMediaType) -> AVAuthorizationStatus
  static func requestAccess(for mediaType: AVMediaType) async -> Bool

  init(captureType: CaptureType)

  var delegate: CaptureServiceDelegate? { get set }
  var isRecording: Bool { get }
  var currentlyRecordedClipDuration: CMTime? { get }
  var zoom: Double { get set }
  /// The session whose runtime errors and interruptions `CameraModel` observes.
  var captureSession: AVCaptureSession { get }

  func setCameraMode(_ cameraMode: CameraMode)
  func flipCamera()
  func setFlash(mode: FlashMode)
  func resumeStreaming(with flashMode: FlashMode) -> AsyncThrowingStream<CaptureStreamUpdate, Swift.Error>
  func pauseStreaming(callback: (@MainActor () -> Void)?)
  func startRecording(remainingRecordingDuration: CMTime, orientation: CameraOrientation)
  func stopRecording() throws
  func capturePhoto(flashMode: FlashMode, orientation: CameraOrientation) async throws -> [Photo.Image]
}

protocol CaptureServiceDelegate: AnyObject {
  func captureServiceDidStopRecording(_ captureSource: any CaptureSource)
}
