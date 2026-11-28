import CoreMedia
@_spi(Internal) import IMGLYCore
import IMGLYEngine
import SwiftUI

enum ClipType {
  case invalid
  case audio
  case caption
  case image
  case shape
  case sticker
  case text
  case video
  case voiceOver
  case group
}

extension ClipType {
  /// True for types the background track accepts — everything except audio,
  /// voiceover, and caption. Matches the `moveAsClip` inspector rule.
  var allowedInBackgroundTrack: Bool {
    self != .audio && self != .voiceOver && self != .caption
  }
}

extension ClipType: CustomStringConvertible {
  var description: String {
    switch self {
    case .invalid: ""
    case .audio: "Audio Clip"
    case .caption: "Caption"
    case .image: "Image"
    case .shape: "Shape"
    case .sticker: "Sticker"
    case .text: "Text"
    case .video: "Video Clip"
    case .voiceOver: "Voiceover"
    case .group: "Group"
    }
  }
}

/// A clip in the timeline.
final class Clip: Identifiable, Hashable, ObservableObject {
  static func == (lhs: Clip, rhs: Clip) -> Bool {
    lhs.id == rhs.id
  }

  func hash(into hasher: inout Hasher) {
    hasher.combine(id)
  }

  // MARK: -

  let id: DesignBlockID

  var fillID: DesignBlockID?
  var shapeID: DesignBlockID?
  var effectIDs = [DesignBlockID]()
  var blurID: DesignBlockID?

  @Published var clipType: ClipType = .invalid
  @Published var configuration = ClipConfiguration.default

  @Published var title: String = ""

  /// The total length of the clip’s footage as `CMTime` without any trims applied. It’s not a constant because we don’t
  /// always know the duration of an asset before it has been loaded.
  @Published var footageDuration: CMTime?

  /// The playback speed multiplier for this clip.
  @Published var playbackSpeed: Float = 1

  /// The footage URI is used to detect changes when replacing the asset.
  @Published var footageURLString: String?

  /// Whether the clip is a voiceover that is still recording. A recording plays from a `buffer://` resource until it
  /// is written to a file, so its duration follows the buffer and it cannot be trimmed. Audio separated from a video
  /// also plays from a `buffer://` resource, but it is complete and can be trimmed.
  var isRecordingVoiceOver: Bool {
    clipType == .voiceOver && footageURLString?.hasPrefix("buffer://") == true
  }

  /// Whether the clip can be trimmed
  @Published var allowsTrimming: Bool = true

  /// Whether the clip can be selected
  @Published var allowsSelecting: Bool = true

  /// Whether a drag can move the clip to another time or track, from its `layer/move` scope.
  @Published var allowsMoving: Bool = true

  /// Whether the clip's position is locked — i.e. it stays put when sibling drags or
  /// trims would otherwise cascade through it. The cascade and trim-cap code paths
  /// gate on this property; everything else (lock icon, gesture gates, opacity) keys
  /// off ``allowsSelecting``, and the move drag also off ``allowsMoving``.
  ///
  /// Always `false` for now — there's no engine scope that means "position locked"
  /// today. Web doesn't model this either: an unselectable clip can still be moved
  /// by the cascade. The companion code (locked-successor wall, locked-predecessor
  /// pull, trim-to-fit) stays in the codebase but is inert until product nails down
  /// the semantic and we wire this property to a real engine signal.
  @Published var isLocked: Bool = false

  /// Whether the clip has an audio track
  let hasAudio: Bool = false

  // This is the fill ID for videos, but the block ID for other types.
  @Published var trimmableID: DesignBlockID

  /// A positive time offset in seconds that is inserted *before* the start of clip.
  @Published var timeOffset: CMTime = .init(seconds: 0)

  /// Engine-authored timing before transition overlap is rendered in the timeline.
  @Published var rawTimeOffset: CMTime = .init(seconds: 0)

  /// Drag-preview shadow of `timeOffset`. Non-nil while a sibling's drag is pushing this
  /// clip; `nil` otherwise. Views render from `displayTimeOffset` to keep the authoritative
  /// `timeOffset` untouched until commit.
  @Published var previewTimeOffset: CMTime?

  /// The transition trim that a move drag shows at full length: the lead and the tail this clip shares with the
  /// dragged clip. Zero outside a move drag.
  @Published var releasedTransitionTrim = TransitionTrim()

  /// Value the view should render — preview during drag, otherwise `timeOffset` with a released lead shown.
  var displayTimeOffset: CMTime {
    previewTimeOffset ?? timeOffset - releasedTransitionTrim.lead
  }

  /// Length the view should render: `duration` with the transition trim of a move drag shown at full length.
  var displayDuration: CMTime? {
    duration.map { $0 + releasedTransitionTrim.lead + releasedTransitionTrim.tail }
  }

  /// Diameter of the seam immediately before this clip. The label uses half of
  /// this space plus its normal inset so its type icon does not sit beneath it.
  @Published var leadingTransitionSeamSize: CGFloat?

  func applyPreview(timeOffset newOffset: CMTime) {
    previewTimeOffset = newOffset
  }

  func clearPreviewTimeOffset() {
    previewTimeOffset = nil
  }

  /// A positive time offset as `CMTime` that is trimmed from the *start* of the clip.
  @Published var trimOffset: CMTime = .init(seconds: 0)

  /// The length of the media that the trim plays, in timeline time, or `nil` while it is unknown.
  var trimLength: CMTime?

  /// The trimmed or looped duration in the timeline as `CMTime`
  @Published var duration: CMTime?

  /// Engine-authored duration before transition overlap is rendered in the timeline.
  @Published var rawDuration: CMTime?

  /// Half of the leading transition's overlap: how far the rendered start edge is
  /// inset from `rawTimeOffset`.
  @Published var joinedPredecessor: DesignBlockID?
  @Published var transitionTrimLead: CMTime = .zero

  /// Half of the trailing transition's overlap: how far the rendered end edge is
  /// inset from the raw end (`rawTimeOffset` + `rawDuration`).
  @Published var transitionTrimTail: CMTime = .zero

  /// A value between 0 and 1 that represents the volume of this `Clip`.
  @Published var audioVolume: Double = 1

  /// This can be set independently from the `audioVolume` so that a `Clip`’s volume can be restored after it has been
  /// temporarily muted.
  @Published var isMuted: Bool = false

  @Published var isInBackgroundTrack: Bool = false

  @Published var isLoading: Bool = false
  /// Whether the block of the clip is pending, for example while a plugin processes its audio. ``isLoading`` shows it,
  /// together with the footage that loads.
  var isPending = false

  /// Whether the clip has looping enabled.
  @Published var isLooping: Bool = false

  /// Whether the clip plays its trimmed range from the end to the start. Its left edge then shows the trim end, and
  /// its right edge the trim start.
  @Published var isReversed: Bool = false

  /// Whether the clip has any animation applied (in, loop, or out).
  @Published var hasAnimation: Bool = false

  // MARK: -

  var effectiveFootageDuration: CMTime? {
    guard let footageDuration else { return nil }
    guard playbackSpeed > 0 else { return footageDuration }
    return CMTime(seconds: footageDuration.seconds / Double(playbackSpeed))
  }

  /// The footage that the trim hides beyond the left and the right edge of the clip, in timeline seconds. A clip
  /// without loaded footage hides none after its trim end.
  /// - Parameter trimLength: The length of the trimmed range in timeline seconds.
  func footageBeyondEdges(trimLength: CMTime) -> (left: CMTime, right: CMTime) {
    let beforeTrimStart = trimOffset
    let afterTrimEnd = (effectiveFootageDuration ?? .zero) - trimOffset - trimLength
    return isReversed ? (afterTrimEnd, beforeTrimStart) : (beforeTrimStart, afterTrimEnd)
  }

  /// The trim offset after the trim handles move the left edge by `leftDelta` and the right edge by `rightDelta`, in
  /// timeline seconds. The duration sets the trim length. A reversed clip shows its trim start at the right edge, so
  /// only that edge moves its trim offset.
  func trimOffset(movingLeftEdgeBy leftDelta: CMTime, rightEdgeBy rightDelta: CMTime) -> CMTime {
    isReversed ? trimOffset - rightDelta : trimOffset + leftDelta
  }

  /// The furthest the leading trim handle moves left, as a negative time. Outside the background track, the start of
  /// the timeline stops every clip. A clip that shows its footage once also stops at its first frame.
  var maxLeadingTrimDelta: CMTime {
    let timelineStart = isInBackgroundTrack ? CMTime.negativeInfinity : timeOffset.imgly.makeNegative()
    guard effectiveFootageDuration != nil, !isLooping else { return timelineStart }
    return max(footageBeforeLeftEdge.imgly.makeNegative(), timelineStart)
  }

  /// The length of one pass of a looping clip that repeats its trim, or `nil` when the clip plays its media once. A
  /// pass is the trim length, up to the media end after the trim offset.
  var loopPassDuration: CMTime? {
    guard isLooping, let trimLength, let footage = effectiveFootageDuration, let duration else { return nil }
    let pass = min(trimLength, footage - trimOffset)
    return pass > .zero && pass < duration ? pass : nil
  }

  /// The time that the trim preview seeks for an edge at `edge` after the rendered start of the clip, when the leading
  /// handle moved the start by `startDelta`. The rendered start lies `transitionTrimLead` after the clip's time 0. A
  /// looping clip keeps its trim, so its preview seeks the time of the clip. Another clip previews its whole footage,
  /// so it seeks the footage time after the moved trim offset.
  func trimPreviewTime(startDelta: CMTime, edge: CMTime) -> CMTime {
    let time = transitionTrimLead + edge
    return isLooping ? time : footageBeforeLeftEdge + startDelta + time
  }

  /// The footage that the trim hides beyond the left edge: the trim offset, or the footage after the trim end of a
  /// reversed clip, whose preview copy plays the whole footage in the clip's direction.
  private var footageBeforeLeftEdge: CMTime {
    footageBeyondEdges(trimLength: trimLength ?? .zero).left
  }

  init(id: DesignBlockID) {
    self.id = id
    trimmableID = id
  }
}
