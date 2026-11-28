import CoreMedia
import Foundation
import QuartzCore

/// Provider for loading audio thumbnails.
@MainActor
class ThumbnailsAudioProvider {
  private enum Loading {
    static let maxAttempts = 3
    static let retryDelayNanoseconds: UInt64 = 150_000_000
    static let liveBufferRefreshInterval: CFTimeInterval = 0.4
  }

  // MARK: - Properties

  @Published var isLoading = false
  @Published var thumbHeight: Double = 44
  @Published var availableWidth: Double = 0

  @Published private(set) var audioWaves = [Float]()

  /// The trimOffset for which the current audioWaves were loaded.
  /// Used to keep waves at their loaded position until new samples arrive after trimming.
  @Published private(set) var loadedTrimOffset: CMTime = .zero

  /// The trim end for which the current audioWaves were loaded. A reversed clip draws its waves from the trim end, so
  /// they keep this position until new samples arrive.
  @Published private(set) var loadedTrimEnd: CMTime = .zero

  weak var interactor: (any TimelineInteractor)?
  var task: Task<Void, Never>?
  var previousFootageURLString: String?
  private var lastLiveBufferRefreshAt: CFTimeInterval = 0

  // MARK: - Initializers

  init(interactor: any TimelineInteractor) {
    self.interactor = interactor
  }

  deinit {
    task?.cancel()
  }
}

// MARK: - ThumbnailsProvider

extension ThumbnailsAudioProvider: ThumbnailsProvider {
  func loadThumbnails(clip: Clip, availableWidth: Double, thumbHeight: Double) {
    guard availableWidth > 0, let duration = clip.duration else { return }

    guard let interactor else {
      assertionFailure("Missing interactor")
      return
    }

    /// cancel any previous request
    cancel()

    let isLiveBufferResource = clip.isRecordingVoiceOver
    let now = CACurrentMediaTime()
    if isLiveBufferResource,
       !audioWaves.isEmpty,
       now - lastLiveBufferRefreshAt < Loading.liveBufferRefreshInterval {
      return
    }

    guard clip.footageURLString != nil else {
      audioWaves = []
      loadedTrimOffset = clip.trimOffset
      loadedTrimEnd = clip.trimOffset + duration
      isLoading = false
      return
    }

    previousFootageURLString = clip.footageURLString
    self.thumbHeight = thumbHeight

    // Calculate sample count to match HStack layout: N bars + (N-1) gaps = 2N - 1 pixels
    let barWidth = 1.0
    let barGap = 1.0
    let numberOfBars = max(1, Int(round((availableWidth + barGap) / (barWidth + barGap))))

    task = Task { [weak self] in
      guard let self else { return }
      isLoading = true
      defer { isLoading = false }

      await performThumbnailLoading(
        clip: clip,
        interactor: interactor,
        duration: duration,
        numberOfBars: numberOfBars,
        availableWidth: availableWidth,
        isLiveBufferResource: isLiveBufferResource,
      )
    }
  }

  private func performThumbnailLoading(
    clip: Clip,
    interactor: any TimelineInteractor,
    duration: CMTime,
    numberOfBars: Int,
    availableWidth: Double,
    isLiveBufferResource: Bool,
  ) async {
    for attempt in 0 ..< Loading.maxAttempts {
      do {
        // A retry runs after the media loads, so it reads the pass of a looping clip again.
        let request = Self.request(clip: clip, duration: duration, numberOfBars: numberOfBars)
        var receivedSamples = false
        for try await thumb in
          try await interactor.generateAudioThumbnails(
            clip: clip,
            timeRange: request.timeRange,
            numberOfSamples: request.numberOfSamples,
          ) {
          guard !Task.isCancelled else { return }
          audioWaves = request.samplesPerBar.map {
            Self.repeatingPass(thumb.samples, count: numberOfBars, samplesPerBar: $0)
          } ?? thumb.samples
          loadedTrimOffset = clip.trimOffset
          loadedTrimEnd = clip.trimOffset + (clip.duration ?? .zero)
          receivedSamples = receivedSamples || !thumb.samples.isEmpty
        }

        if receivedSamples {
          self.availableWidth = availableWidth
          if isLiveBufferResource {
            lastLiveBufferRefreshAt = CACurrentMediaTime()
          }
          return
        }
      } catch {
        debugPrint("Failed to load audio thumbnails:", error)
      }

      guard !isLiveBufferResource else { break }
      guard attempt < Loading.maxAttempts - 1 else { break }

      do {
        try await interactor.forceLoadAudioResource(for: clip)
      } catch {
        debugPrint("Failed to force-load audio resource:", error)
      }

      try? await Task.sleep(nanoseconds: Loading.retryDelayNanoseconds)
    }
  }

  func cancel() {
    task?.cancel()
  }

  /// The samples to load for a clip.
  private struct Request {
    let timeRange: ClosedRange<Double>
    let numberOfSamples: Int
    /// How many samples of one pass each bar advances, or `nil` when the clip plays its media once.
    let samplesPerBar: Double?
  }

  /// The samples to load for `clip`. A looping clip repeats its trim, so it loads one pass.
  private static func request(clip: Clip, duration: CMTime, numberOfBars: Int) -> Request {
    let trimOffsetSeconds = clip.trimOffset.seconds
    guard let pass = clip.loopPassDuration else {
      return Request(
        timeRange: trimOffsetSeconds ... (trimOffsetSeconds + duration.seconds),
        numberOfSamples: numberOfBars,
        samplesPerBar: nil,
      )
    }
    let numberOfSamples = max(1, Int(round(Double(numberOfBars) * pass.seconds / duration.seconds)))
    return Request(
      timeRange: trimOffsetSeconds ... (trimOffsetSeconds + pass.seconds),
      numberOfSamples: numberOfSamples,
      samplesPerBar: Double(numberOfSamples) * duration.seconds / (Double(numberOfBars) * pass.seconds),
    )
  }

  /// Repeats the samples of one pass of a looping clip across `count` bars. The small epsilon keeps a bar that falls
  /// on a sample boundary from rounding down to the sample before it.
  private static func repeatingPass(_ samples: [Float], count: Int, samplesPerBar: Double) -> [Float] {
    guard !samples.isEmpty else { return samples }
    return (0 ..< count).map { samples[Int(floor(Double($0) * samplesPerBar + 1e-6)) % samples.count] }
  }
}
