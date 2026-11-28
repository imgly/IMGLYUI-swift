import IMGLYEngine

struct ClipSpeedState {
  let speed: Float
  let isEnabled: Bool
  let durationSeconds: Double?
  let isVideo: Bool
  let isAudio: Bool
  let maxSpeed: Float
  /// The playback block when it can play in reverse, otherwise `nil`.
  let reversePlaybackBlock: DesignBlockID?
}
