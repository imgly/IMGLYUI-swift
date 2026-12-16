@_spi(Internal) import IMGLYCore
@_spi(Internal) import IMGLYCoreUI
import IMGLYEngine
import SwiftUI

extension InspectorBar.Context {
  @MainActor
  @usableFromInline
  var textDesignPresets: AssetLibraryContent {
    DefaultAssetLibrary.textDesignPresets
  }

  @usableFromInline
  func hasTextDesigns(in sources: [String]) -> Bool {
    !AssetLibrarySection.textDesignSourceIDs.isDisjoint(with: sources)
  }
}

public extension InspectorBar {
  /// A namespace for inspector bar buttons.
  enum Buttons {}
}

public extension InspectorBar.Buttons {
  /// A namespace for inspector bar button IDs.
  enum ID {}
}

public extension InspectorBar.Buttons.ID {
  /// The id of the ``InspectorBar/Buttons/addVoiceoverRecording(action:title:icon:isEnabled:isVisible:)`` button.
  static var addVoiceoverRecording: EditorComponentID {
    "ly.img.component.inspectorBar.button.addVoiceoverRecording"
  }

  /// The id of the ``InspectorBar/Buttons/reorder(action:title:icon:isEnabled:isVisible:)`` button.
  static var reorder: EditorComponentID {
    "ly.img.component.inspectorBar.button.reorder"
  }

  /// The id of the ``InspectorBar/Buttons/adjustments(action:title:icon:isEnabled:isVisible:)`` button.
  static var adjustments: EditorComponentID {
    "ly.img.component.inspectorBar.button.adjustments"
  }

  /// The id of the ``InspectorBar/Buttons/filter(action:title:icon:isEnabled:isVisible:)`` button.
  static var filter: EditorComponentID {
    "ly.img.component.inspectorBar.button.filter"
  }

  /// The id of the ``InspectorBar/Buttons/effect(action:title:icon:isEnabled:isVisible:)`` button.
  static var effect: EditorComponentID {
    "ly.img.component.inspectorBar.button.effect"
  }

  /// The id of the ``InspectorBar/Buttons/blur(action:title:icon:isEnabled:isVisible:)`` button.
  static var blur: EditorComponentID {
    "ly.img.component.inspectorBar.button.blur"
  }

  /// The id of the ``InspectorBar/Buttons/volume(action:title:icon:isEnabled:isVisible:)`` button.
  static var volume: EditorComponentID {
    "ly.img.component.inspectorBar.button.volume"
  }

  /// The id of the ``InspectorBar/Buttons/separateAudio(action:title:icon:isEnabled:isVisible:)`` button.
  static var separateAudio: EditorComponentID {
    "ly.img.component.inspectorBar.button.separateAudio"
  }

  /// The id of the ``InspectorBar/Buttons/clipSpeed(action:title:icon:isEnabled:isVisible:)`` button.
  static var clipSpeed: EditorComponentID {
    "ly.img.component.inspectorBar.button.clipSpeed"
  }

  /// The id of the ``InspectorBar/Buttons/crop(action:title:icon:isEnabled:isVisible:)`` button.
  static var crop: EditorComponentID {
    "ly.img.component.inspectorBar.button.crop"
  }

  /// The id of the ``InspectorBar/Buttons/duplicate(action:title:icon:isEnabled:isVisible:)`` button.
  static var duplicate: EditorComponentID {
    "ly.img.component.inspectorBar.button.duplicate"
  }

  /// The id of the ``InspectorBar/Buttons/layer(action:title:icon:isEnabled:isVisible:)`` button.
  static var layer: EditorComponentID {
    "ly.img.component.inspectorBar.button.layer"
  }

  /// The id of the ``InspectorBar/Buttons/split(action:title:icon:isEnabled:isVisible:)`` button.
  static var split: EditorComponentID {
    "ly.img.component.inspectorBar.button.split"
  }

  /// The id of the ``InspectorBar/Buttons/fillStroke(action:title:icon:isEnabled:isVisible:)`` button.
  static var fillStroke: EditorComponentID {
    "ly.img.component.inspectorBar.button.fillStroke"
  }

  /// The id of the ``InspectorBar/Buttons/moveAsClip(action:title:icon:isEnabled:isVisible:)`` button.
  static var moveAsClip: EditorComponentID {
    "ly.img.component.inspectorBar.button.moveAsClip"
  }

  /// The id of the ``InspectorBar/Buttons/moveAsOverlay(action:title:icon:isEnabled:isVisible:)`` button.
  static var moveAsOverlay: EditorComponentID {
    "ly.img.component.inspectorBar.button.moveAsOverlay"
  }

  /// The id of the ``InspectorBar/Buttons/replace(action:title:icon:isEnabled:isVisible:)`` button
  static var replace: EditorComponentID {
    "ly.img.component.inspectorBar.button.replace"
  }

  /// The id of the ``InspectorBar/Buttons/enterGroup(action:title:icon:isEnabled:isVisible:)`` button.
  static var enterGroup: EditorComponentID {
    "ly.img.component.inspectorBar.button.enterGroup"
  }

  /// The id of the ``InspectorBar/Buttons/selectGroup(action:title:icon:isEnabled:isVisible:)`` button.
  static var selectGroup: EditorComponentID {
    "ly.img.component.inspectorBar.button.selectGroup"
  }

  /// The id of the ``InspectorBar/Buttons/delete(action:title:icon:isEnabled:isVisible:)`` button.
  static var delete: EditorComponentID {
    "ly.img.component.inspectorBar.button.delete"
  }

  /// The id of the ``InspectorBar/Buttons/editText(action:title:icon:isEnabled:isVisible:)`` button.
  static var editText: EditorComponentID {
    "ly.img.component.inspectorBar.button.editText"
  }

  /// The id of the ``InspectorBar/Buttons/formatText(action:title:icon:isEnabled:isVisible:)`` button.
  static var formatText: EditorComponentID {
    "ly.img.component.inspectorBar.button.formatText"
  }

  /// The id of the ``InspectorBar/Buttons/shape(action:title:icon:isEnabled:isVisible:)`` button.
  static var shape: EditorComponentID {
    "ly.img.component.inspectorBar.button.shape"
  }

  /// The id of the ``InspectorBar/Buttons/textBackground(action:title:icon:isEnabled:isVisible:)`` button.
  static var textBackground: EditorComponentID {
    "ly.img.component.inspectorBar.button.textBackground"
  }

  /// The id of the ``InspectorBar/Buttons/textHighlight(action:title:icon:isEnabled:isVisible:)`` button.
  static var textHighlight: EditorComponentID {
    "ly.img.component.inspectorBar.button.textHighlight"
  }

  /// The id of the ``InspectorBar/Buttons/animation(action:title:icon:isEnabled:isVisible:)`` button.
  static var animation: EditorComponentID {
    "ly.img.component.inspectorBar.button.animation"
  }

  /// The id of the transition button.
  static var transition: EditorComponentID {
    "ly.img.component.inspectorBar.button.transition"
  }

  /// The id of the ``InspectorBar/Buttons/textPresets(action:title:icon:isEnabled:isVisible:)`` button.
  static var textPresets: EditorComponentID {
    "ly.img.component.inspectorBar.button.textPresets"
  }

  /// The id of the ``InspectorBar/Buttons/newTextVariation()`` button.
  static var newTextVariation: EditorComponentID {
    "ly.img.component.inspectorBar.button.newTextVariation"
  }

  /// The id of the ``InspectorBar/Buttons/textOnPath(action:title:icon:isEnabled:isVisible:)`` button.
  static var textOnPath: EditorComponentID {
    "ly.img.component.inspectorBar.button.textOnPath"
  }

  /// The id of the ``InspectorBar/Buttons/editCaptions(action:title:icon:isEnabled:isVisible:)`` button.
  static var editCaptions: EditorComponentID {
    "ly.img.component.inspectorBar.button.editCaptions"
  }

  /// The id of the ``InspectorBar/Buttons/captionStyle(action:title:icon:isEnabled:isVisible:)`` button.
  static var captionStyle: EditorComponentID {
    "ly.img.component.inspectorBar.button.captionStyle"
  }
}

@MainActor
public extension InspectorBar.Buttons {
  /// Creates a ``InspectorBar/Button`` that starts a new voiceover recording from a selected voiceover clip.
  /// - Parameters:
  ///   - action: The action to perform when the user triggers the button. By default, the voiceover record flow is
  /// opened for an additional recording on a fresh draft track.
  ///   - title: The title view which is used to label the button. By default, the `Text` with localization key
  /// `ly_img_editor_sheet_voiceover_button_add_recording` is used.
  ///   - icon: The icon view which is used to label the button. By default, the `Image`
  /// ``IMGLYCore/IMGLY/addVoiceover`` is
  /// used.
  ///   - isEnabled: Whether the button is enabled. By default, it is always `true`.
  ///   - isVisible: Whether the button is visible. By default, it is only `true` if the selected design block type is
  /// `DesignBlockType.audio` and its kind is `"voiceover"`.
  /// - Returns: The created button.
  static func addVoiceoverRecording(
    action: @escaping InspectorBar.Context.To<Void> = { $0.eventHandler.send(.openSheet(type: .voiceover())) },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = { _ in
      Text(.imgly.localized("ly_img_editor_sheet_voiceover_button_add_recording"))
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { _ in Image.imgly.addVoiceover },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { _ in true },
    isVisible: @escaping InspectorBar.Context.To<Bool> = {
      $0.selection.type == .audio &&
        $0.selection.kind == "voiceover"
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.addVoiceoverRecording, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }

  /// Creates a ``InspectorBar/Button`` that opens the reorder sheet.
  /// - Parameters:
  ///   - action: The action to perform when the user triggers the button. By default, ``EditorEvent/openSheet(type:)``
  /// event is invoked with sheet type ``SheetType/reorder(style:)``.
  ///   - title: The title view which is used to label the button. By default, the `Text` with localization key
  /// `ly_img_editor_inspector_bar_button_reorder` is used.
  ///   - icon: The icon view which is used to label the button. By default, the `Image` ``IMGLYCore/IMGLY/reorder``  is
  /// used.
  ///   - isEnabled: Whether the button is enabled. By default, it is always `true`.
  ///   - isVisible: Whether the button is visible. By default, it is only `true` if the selected design block is the
  /// background track with more than one child.
  /// - Returns: The created button.
  static func reorder(
    action: @escaping InspectorBar.Context.To<Void> = { $0.eventHandler.send(.openSheet(type: .reorder())) },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = { _ in
      Text(.imgly.localized("ly_img_editor_inspector_bar_button_reorder"))
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { _ in Image.imgly.reorder },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { _ in true },
    isVisible: @escaping InspectorBar.Context.To<Bool> = { context in
      @MainActor func isBackgroundTrack(_ id: DesignBlockID?) throws -> Bool {
        if let id {
          try context.engine.block.getType(id) == DesignBlockType.track.rawValue &&
            context.engine.block.isPageDurationSource(id)
        } else {
          false
        }
      }
      return if let backgroundTrack = context.selection.parentBlock,
                context.engine.block.isValid(backgroundTrack),
                try context.engine.block.getChildren(backgroundTrack).count > 1,
                try isBackgroundTrack(backgroundTrack) {
        true
      } else {
        false
      }
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.reorder, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }

  /// Creates a ``InspectorBar/Button`` that opens the adjustments sheet.
  /// - Parameters:
  ///   - action: The action to perform when the user triggers the button. By default, ``EditorEvent/openSheet(type:)``
  /// event is invoked with sheet type ``SheetType/adjustments(style:id:)`` for the selected design block.
  ///   - title: The title view which is used to label the button. By default, the `Text` with localization key
  /// `ly_img_editor_inspector_bar_button_adjustments` is used.
  ///   - icon: The icon view which is used to label the button. By default, the `Image` ``IMGLYCore/IMGLY/adjustments``
  ///  is used.
  ///   - isEnabled: Whether the button is enabled. By default, it is always `true`.
  ///   - isVisible: Whether the button is visible. By default, it is only `true` if the selected design block has a
  /// type `.text` or a fill type `FillType.video` or `.image`, its kind is not `"sticker"` or
  /// `"animatedSticker"`, and its engine scope `"appearance/adjustments"` is allowed.
  /// - Returns: The created button.
  static func adjustments(
    action: @escaping InspectorBar.Context.To<Void> = {
      $0.eventHandler.send(.openSheet(type: .adjustments(id: $0.selection.block)))
    },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = { _ in
      Text(.imgly.localized("ly_img_editor_inspector_bar_button_adjustments"))
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { _ in Image.imgly.adjustments },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { _ in true },
    isVisible: @escaping InspectorBar.Context.To<Bool> = {
      try ($0.selection.type == .text || [.video, .image].contains($0.selection.fillType)) &&
        $0.selection.kind != "sticker" &&
        $0.selection.kind != "animatedSticker" &&
        $0.engine.block.isAllowedByScope($0.selection.block, key: "appearance/adjustments")
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.adjustments, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }

  /// Creates a ``InspectorBar/Button`` that opens the filter sheet.
  /// - Parameters:
  ///   - action: The action to perform when the user triggers the button. By default, ``EditorEvent/openSheet(type:)``
  /// event is invoked with sheet type ``SheetType/filter(style:id:)`` for the selected design block.
  ///   - title: The title view which is used to label the button. By default, the `Text` with localization key
  /// `ly_img_editor_inspector_bar_button_filter` is used.
  ///   - icon: The icon view which is used to label the button. By default, the `Image` ``IMGLYCore/IMGLY/filter``  is
  /// used.
  ///   - isEnabled: Whether the button is enabled. By default, it is always `true`.
  ///   - isVisible: Whether the button is visible. By default, it is only `true` if the selected design block has a
  /// type `.text` or a fill type `FillType.video` or `.image`, its kind is not `"sticker"` or
  /// `"animatedSticker"`, and its engine scope `"appearance/filter"` is allowed.
  /// - Returns: The created button.
  static func filter(
    action: @escaping InspectorBar.Context.To<Void> = {
      $0.eventHandler.send(.openSheet(type: .filter(id: $0.selection.block)))
    },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = { _ in
      Text(.imgly.localized("ly_img_editor_inspector_bar_button_filter"))
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { _ in Image.imgly.filter },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { _ in true },
    isVisible: @escaping InspectorBar.Context.To<Bool> = {
      try ($0.selection.type == .text || [.video, .image].contains($0.selection.fillType)) &&
        $0.selection.kind != "sticker" &&
        $0.selection.kind != "animatedSticker" &&
        $0.engine.block.isAllowedByScope($0.selection.block, key: "appearance/filter")
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.filter, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }

  /// Creates a ``InspectorBar/Button`` that opens the effect sheet.
  /// - Parameters:
  ///   - action: The action to perform when the user triggers the button. By default, ``EditorEvent/openSheet(type:)``
  /// event is invoked with sheet type ``SheetType/effect(style:id:)`` for the selected design block.
  ///   - title: The title view which is used to label the button. By default, the `Text` with localization key
  /// `ly_img_editor_inspector_bar_button_effect` is used.
  ///   - icon: The icon view which is used to label the button. By default, the `Image` ``IMGLYCore/IMGLY/effect``  is
  /// used.
  ///   - isEnabled: Whether the button is enabled. By default, it is always `true`.
  ///   - isVisible: Whether the button is visible. By default, it is only `true` if the selected design block has a
  /// type `.text` or a fill type `FillType.video` or `.image`, its kind is not `"sticker"` or
  /// `"animatedSticker"`, and its engine scope `"appearance/effect"` is allowed.
  /// - Returns: The created button.
  static func effect(
    action: @escaping InspectorBar.Context.To<Void> = {
      $0.eventHandler.send(.openSheet(type: .effect(id: $0.selection.block)))
    },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = { _ in
      Text(.imgly.localized("ly_img_editor_inspector_bar_button_effect"))
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { _ in Image.imgly.effect },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { _ in true },
    isVisible: @escaping InspectorBar.Context.To<Bool> = {
      try ($0.selection.type == .text || [.video, .image].contains($0.selection.fillType)) &&
        $0.selection.kind != "sticker" &&
        $0.selection.kind != "animatedSticker" &&
        $0.engine.block.isAllowedByScope($0.selection.block, key: "appearance/effect")
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.effect, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }

  /// Creates a ``InspectorBar/Button`` that opens the blur sheet.
  /// - Parameters:
  ///   - action: The action to perform when the user triggers the button. By default, ``EditorEvent/openSheet(type:)``
  /// event is invoked with sheet type ``SheetType/blur(style:id:)`` for the selected design block.
  ///   - title: The title view which is used to label the button. By default, the `Text` with localization key
  /// `ly_img_editor_inspector_bar_button_blur` is used.
  ///   - icon: The icon view which is used to label the button. By default, the `Image` ``IMGLYCore/IMGLY/blur``  is
  /// used.
  ///   - isEnabled: Whether the button is enabled. By default, it is always `true`.
  ///   - isVisible: Whether the button is visible. By default, it is only `true` if the selected design block has a
  /// type `.text` or a fill type `FillType.video` or `.image`, its kind is not `"sticker"` or
  /// `"animatedSticker"`, and its engine scope `"appearance/blur"` is allowed.
  /// - Returns: The created button.
  static func blur(
    action: @escaping InspectorBar.Context.To<Void> = {
      $0.eventHandler.send(.openSheet(type: .blur(id: $0.selection.block)))
    },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = { _ in
      Text(.imgly.localized("ly_img_editor_inspector_bar_button_blur"))
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { _ in Image.imgly.blur },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { _ in true },
    isVisible: @escaping InspectorBar.Context.To<Bool> = {
      try ($0.selection.type == .text || [.video, .image].contains($0.selection.fillType)) &&
        $0.selection.kind != "sticker" &&
        $0.selection.kind != "animatedSticker" &&
        $0.engine.block.isAllowedByScope($0.selection.block, key: "appearance/blur")
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.blur, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }

  /// Creates a ``InspectorBar/Button`` that opens the volume sheet.
  /// - Parameters:
  ///   - action: The action to perform when the user triggers the button. By default, ``EditorEvent/openSheet(type:)``
  /// event is invoked with sheet type ``SheetType/volume(style:)``.
  ///   - title: The title view which is used to label the button. By default, the `Text` with localization key
  /// `ly_img_editor_inspector_bar_button_volume` is used.
  ///   - icon: The icon view which is used to label the button. By default, the `Image` ``IMGLYCore/IMGLY/volume``  is
  /// used.
  ///   - isEnabled: Whether the button is enabled. By default, it is enabled if the selected block has no video fill,
  ///   neither the block nor its fill supports playback control, or the playback speed is not more than 3.
  ///   - isVisible: Whether the button is visible. By default, it is only `true` if the selected design block type is
  /// `DesignBlockType.audio` or its fill type is `FillType.video`, and its engine scope `"fill/change"` is allowed.
  /// - Returns: The created button.
  static func volume(
    action: @escaping InspectorBar.Context.To<Void> = { $0.eventHandler.send(.openSheet(type: .volume())) },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = { _ in
      Text(.imgly.localized("ly_img_editor_inspector_bar_button_volume"))
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { _ in Image.imgly.volume },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { context in
      guard context.selection.fillType == .video else { return true }
      let playbackBlock: DesignBlockID
      if try context.engine.block.supportsPlaybackControl(context.selection.block) {
        playbackBlock = context.selection.block
      } else if try context.engine.block.supportsFill(context.selection.block) {
        guard let fill = try context.engine.block.getFill(context.selection.block),
              try context.engine.block.supportsPlaybackControl(fill) else { return true }
        playbackBlock = fill
      } else {
        return true
      }
      return try context.engine.block.getPlaybackSpeed(playbackBlock) <= 3
    },
    isVisible: @escaping InspectorBar.Context.To<Bool> = {
      try ($0.selection.type == .audio || $0.selection.fillType == .video) &&
        $0.engine.block.isAllowedByScope($0.selection.block, key: "fill/change")
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.volume, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }

  /// Creates a ``InspectorBar/Button`` that moves the audio of the selected video clip into new audio clips, one per
  /// audio track, and mutes the video clip.
  /// - Parameters:
  ///   - action: The action to perform when the user triggers the button. By default,
  /// ``EditorEvent/separateAudioForSelection`` event is invoked.
  ///   - title: The title view which is used to label the button. By default, the `Text` with localization key
  /// `ly_img_editor_inspector_bar_button_separate_audio` is used.
  ///   - icon: The icon view which is used to label the button. By default, the `Image`
  /// ``IMGLYCore/IMGLY/separateAudio`` is used.
  ///   - isEnabled: Whether the button is enabled. By default, it is always `true`.
  ///   - isVisible: Whether the button is visible. By default, it is only `true` if the selected design block type is
  /// `DesignBlockType.graphic`, its fill type is `FillType.video`, its kind is not `"animatedSticker"`, its engine
  /// scope `"fill/change"` is allowed, and the video has audio, muted or not, and plays at 10x or slower. A video that
  /// has not loaded yet counts as a video with audio, because its audio tracks are known only after it loads.
  /// - Returns: The created button.
  static func separateAudio(
    action: @escaping InspectorBar.Context.To<Void> = { $0.eventHandler.send(.separateAudioForSelection) },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = { _ in
      Text(.imgly.localized("ly_img_editor_inspector_bar_button_separate_audio"))
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { _ in Image.imgly.separateAudio },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { _ in true },
    isVisible: @escaping InspectorBar.Context.To<Bool> = { context in
      guard context.selection.type == .graphic, context.selection.fillType == .video,
            context.selection.kind != "animatedSticker",
            try context.engine.block.isAllowedByScope(context.selection.block, key: "fill/change") else {
        return false
      }
      guard let fill = try context.engine.block.getFill(context.selection.block) else { return false }
      // Above 10x the video plays no audio, so it has no audio to separate.
      guard try !context.engine.block.isForceMuted(fill) else { return false }
      guard try context.engine.block.unstable_isAVResourceLoaded(fill) else { return true }
      return try context.engine.block.getAudioTrackCountFromVideo(fill) > 0
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.separateAudio, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }

  /// Creates a ``InspectorBar/Button`` that opens the clip speed sheet.
  /// - Parameters:
  ///   - action: The action to perform when the user triggers the button. By default, ``EditorEvent/openSheet(type:)``
  /// event is invoked with sheet type ``SheetType/clipSpeed(style:)``.
  ///   - title: The title view which is used to label the button. By default, the `Text` with localization key
  /// `ly_img_editor_inspector_bar_button_clip_speed` is used.
  ///   - icon: The icon view which is used to label the button. By default, the `Image` ``IMGLYCore/IMGLY/clipSpeed``
  /// is used.
  ///   - isEnabled: Whether the button is enabled. By default, it is always `true`.
  ///   - isVisible: Whether the button is visible. By default, it is only `true` if the selected design block or its
  /// fill supports playback control and its engine scope `"fill/change"` is allowed.
  /// - Returns: The created button.
  static func clipSpeed(
    action: @escaping InspectorBar.Context.To<Void> = { $0.eventHandler.send(.openSheet(type: .clipSpeed())) },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = { _ in
      Text(.imgly.localized("ly_img_editor_inspector_bar_button_clip_speed"))
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { _ in Image.imgly.clipSpeed },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { _ in true },
    isVisible: @escaping InspectorBar.Context.To<Bool> = { context in
      let playbackBlock: DesignBlockID
      if try context.engine.block.supportsPlaybackControl(context.selection.block) {
        playbackBlock = context.selection.block
      } else if try context.engine.block.supportsFill(context.selection.block) {
        guard let fill = try context.engine.block.getFill(context.selection.block),
              try context.engine.block.supportsPlaybackControl(fill) else { return false }
        playbackBlock = fill
      } else {
        return false
      }
      let playbackFillType = try? FillType(rawValue: context.engine.block.getType(playbackBlock))
      let selectionFillType = context.selection.fillType
      let isAudio = context.selection.type == .audio
      return try (isAudio || selectionFillType == .video || playbackFillType == .video) &&
        context.engine.block.isAllowedByScope(context.selection.block, key: "fill/change")
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.clipSpeed, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }

  /// Creates a ``InspectorBar/Button`` that opens the crop sheet.
  /// - Parameters:
  ///   - action: The action to perform when the user triggers the button. By default, ``EditorEvent/openSheet(type:)``
  /// event is invoked with sheet type ``SheetType/crop(style:id:assetSourceIDs:)`` for the selected design block.
  ///   - title: The title view which is used to label the button. By default, the `Text` with localization key
  /// `ly_img_editor_inspector_bar_button_crop` is used.
  ///   - icon: The icon view which is used to label the button. By default, the `Image` ``IMGLYCore/IMGLY/crop``  is
  /// used.
  ///   - isEnabled: Whether the button is enabled. By default, it is always `true`.
  ///   - isVisible: Whether the button is visible. By default, it is only `true` if the selected design block has a
  /// fill type `FillType.video` or `.image`, its kind is not `"sticker"` or `"animatedSticker"`, and its engine
  /// scope `"layer/crop"` is allowed.
  /// - Returns: The created button.
  static func crop(
    action: @escaping InspectorBar.Context.To<Void> = {
      $0.eventHandler.send(.openSheet(type: .crop(
        id: $0.selection.block,
        assetSourceIDs: ["ly.img.crop.presets"],
      )))
    },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = { _ in
      Text(.imgly.localized("ly_img_editor_inspector_bar_button_crop"))
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { _ in Image.imgly.crop },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { _ in true },
    isVisible: @escaping InspectorBar.Context.To<Bool> = {
      try [.video, .image].contains($0.selection.fillType) &&
        $0.selection.kind != "sticker" &&
        $0.selection.kind != "animatedSticker" &&
        $0.engine.block.supportsCrop($0.selection.block) &&
        $0.engine.block.isAllowedByScope($0.selection.block, key: "layer/crop")
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.crop, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }

  /// Creates a ``InspectorBar/Button`` that duplicates the selected design block.
  /// - Parameters:
  ///   - action: The action to perform when the user triggers the button. By default,
  /// ``EditorEvent/duplicateSelection`` event is invoked.
  ///   - title: The title view which is used to label the button. By default, the `Text` with localization key
  /// `ly_img_editor_inspector_bar_button_duplicate` is used.
  ///   - icon: The icon view which is used to label the button. By default, the `Image` ``IMGLYCore/IMGLY/duplicate``
  /// is used.
  ///   - isEnabled: Whether the button is enabled. By default, it is always `true`.
  ///   - isVisible: Whether the button is visible. By default, it is only `true` if the selected design block type is
  /// neither `DesignBlockType.page` nor `.caption`, and its engine scope `"lifecycle/duplicate"` is allowed.
  /// - Returns: The created button.
  static func duplicate(
    action: @escaping InspectorBar.Context.To<Void> = { $0.eventHandler.send(.duplicateSelection) },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = { _ in
      Text(.imgly.localized("ly_img_editor_inspector_bar_button_duplicate"))
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { _ in Image.imgly.duplicate },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { _ in true },
    isVisible: @escaping InspectorBar.Context.To<Bool> = { context in
      // Captions omit Duplicate: a duplicated caption would fall outside the caption track.
      try context.selection.type != .page &&
        context.selection.type != .caption &&
        context.engine.block.isAllowedByScope(context.selection.block, key: "lifecycle/duplicate")
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.duplicate, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }

  /// Creates a ``InspectorBar/Button`` that opens the layer sheet.
  /// - Parameters:
  ///   - action: The action to perform when the user triggers the button. By default, ``EditorEvent/openSheet(type:)``
  /// event is invoked with sheet type ``SheetType/layer(style:)``.
  ///   - title: The title view which is used to label the button. By default, the `Text` with localization key
  /// `ly_img_editor_inspector_bar_button_layer` is used.
  ///   - icon: The icon view which is used to label the button. By default, the `Image` ``IMGLYCore/IMGLY/layer``  is
  /// used.
  ///   - isEnabled: Whether the button is enabled. By default, it is always `true`.
  ///   - isVisible: Whether the button is visible. By default, it is only `true` if the selected design block type is
  /// not `DesignBlockType.page`, its kind is not `"voiceover"`, and its engine scope `"layer/blendMode"`,
  /// `"layer/opacity"`, `"layer/move"`, `"lifecycle/duplicate"`, or `"lifecycle/destroy"` is allowed.
  /// - Returns: The created button.
  static func layer(
    action: @escaping InspectorBar.Context.To<Void> = { $0.eventHandler.send(.openSheet(type: .layer())) },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = { _ in
      Text(.imgly.localized("ly_img_editor_inspector_bar_button_layer"))
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { _ in Image.imgly.layer },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { _ in true },
    isVisible: @escaping InspectorBar.Context.To<Bool> = { context in
      @MainActor func isBackgroundTrack(_ id: DesignBlockID?) throws -> Bool {
        if let id {
          try context.engine.block.getType(id) == DesignBlockType.track.rawValue &&
            context.engine.block.isPageDurationSource(id)
        } else {
          false
        }
      }
      @MainActor func isMoveAllowed() throws -> Bool {
        try context.engine.block.isAllowedByScope(context.selection.block, key: "layer/move") &&
          !isBackgroundTrack(context.selection.parentBlock)
      }
      return try ![.page, .audio, .caption].contains(context.selection.type) &&
        context.selection.kind != "voiceover" && (
          context.engine.block.isAllowedByScope(context.selection.block, key: "layer/blendMode") ||
            context.engine.block.isAllowedByScope(context.selection.block, key: "layer/opacity") ||
            isMoveAllowed() ||
            context.engine.block.isAllowedByScope(context.selection.block, key: "lifecycle/destroy") ||
            context.engine.block.isAllowedByScope(context.selection.block, key: "lifecycle/duplicate")
        )
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.layer, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }

  /// Creates a ``InspectorBar/Button`` that splits the selected design block.
  /// - Parameters:
  ///   - action: The action to perform when the user triggers the button. By default, ``EditorEvent/splitSelection``
  /// event is invoked.
  ///   - title: The title view which is used to label the button. By default, the `Text` with localization key
  /// `ly_img_editor_inspector_bar_button_split` is used.
  ///   - icon: The icon view which is used to label the button. By default, the `Image` ``IMGLYCore/IMGLY/split``  is
  /// used.
  ///   - isEnabled: Whether the button is enabled. By default, it is always `true`.
  ///   - isVisible: Whether the button is visible. By default, it is only `true` if the selected design block's
  /// engine scope `"lifecycle/duplicate"` is allowed.
  /// - Returns: The created button.
  static func split(
    action: @escaping InspectorBar.Context.To<Void> = { $0.eventHandler.send(.splitSelection) },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = { _ in
      Text(.imgly.localized("ly_img_editor_inspector_bar_button_split"))
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { _ in Image.imgly.split },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { context in
      // A caption divides only where the playhead sits inside it, and creating one parks the playhead on
      // its start — so left always-enabled the button invites a tap that can only do nothing. Web greys
      // it out on this same rule, with this same margin. The margin is far below the timeline's own
      // `minClipDuration`, which captions routinely fall under.
      guard context.selection.type == .caption else { return true }
      let margin = 0.1
      guard let page = try context.engine.scene.getCurrentPage() else { return false }
      let playhead = try context.engine.block.getPlaybackTime(page)
      let start = try context.engine.block.getTimeOffset(context.selection.block)
      let duration = try context.engine.block.getDuration(context.selection.block)
      return playhead > start + margin && playhead < start + duration - margin
    },
    isVisible: @escaping InspectorBar.Context.To<Bool> = {
      try $0.engine.block.isAllowedByScope($0.selection.block, key: "lifecycle/duplicate")
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.split, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }

  /// Creates a ``InspectorBar/Button`` that opens the fill and stroke sheet.
  /// - Parameters:
  ///   - action: The action to perform when the user triggers the button. By default, ``EditorEvent/openSheet(type:)``
  /// event is invoked with sheet type ``SheetType/fillStroke(style:fillOnly:)``.
  ///   - title: The title view which is used to label the button. By default, the `Text` with localization key
  /// `ly_img_editor_inspector_bar_button_fill_and_stroke`,  `ly_img_editor_inspector_bar_button_fill`, or
  /// `ly_img_editor_inspector_bar_button_stroke` is used depending on the fill type and allowed engine scopes for the
  /// selected design block.
  ///   - icon: The icon view which is used to label the button. By default, the ``FillStrokeIcon`` is used.
  ///   - isEnabled: Whether the button is enabled. By default, it is always `true`.
  ///   - isVisible: Whether the button is visible. By default, it is only `true` if the selected design block kind is
  /// not `"sticker"` or `"animatedSticker"`, its fill type is `FillType.color`, `.linearGradient`,
  /// or `.none`, and its engine scope `"fill/change"` or `"stroke/change"` is allowed.
  /// - Returns: The created button.
  static func fillStroke(
    action: @escaping InspectorBar.Context.To<Void> = { $0.eventHandler.send(.openSheet(type: .fillStroke())) },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = {
      let showStroke = try $0.engine.block.supportsStroke($0.selection.block) &&
        $0.engine.block.isAllowedByScope($0.selection.block, key: "stroke/change")
      // Line-origin graphics surface their colour through the stroke section, so the fill is
      // hidden when a stroke section is available — matching the sheet this button opens.
      let hideFillForLine = try $0.engine.block.isLineOrigin($0.selection.block) && showStroke
      let showFill = try [.none, .color, .linearGradient, .radialGradient, .conicalGradient]
        .contains($0.selection.fillType) &&
        $0.engine.block.supportsFill($0.selection.block) &&
        !hideFillForLine &&
        $0.engine.block.isAllowedByScope($0.selection.block, key: "fill/change")
      if showFill, showStroke {
        return Text(.imgly.localized("ly_img_editor_inspector_bar_button_fill_and_stroke"))
      } else if showFill {
        return Text(.imgly.localized("ly_img_editor_inspector_bar_button_fill"))
      } else {
        return Text(.imgly.localized("ly_img_editor_inspector_bar_button_stroke"))
      }
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { FillStrokeIcon(id: $0.selection.block) },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { _ in true },
    isVisible: @escaping InspectorBar.Context.To<Bool> = {
      let showStroke = try $0.engine.block.supportsStroke($0.selection.block) &&
        $0.engine.block.isAllowedByScope($0.selection.block, key: "stroke/change")
      // Line-origin graphics surface their colour through the stroke section, so the fill is
      // hidden when a stroke section is available — matching the sheet this button opens.
      let hideFillForLine = try $0.engine.block.isLineOrigin($0.selection.block) && showStroke
      let showFill = try [.none, .color, .linearGradient, .radialGradient, .conicalGradient]
        .contains($0.selection.fillType) &&
        $0.engine.block.supportsFill($0.selection.block) &&
        !hideFillForLine &&
        $0.engine.block.isAllowedByScope($0.selection.block, key: "fill/change")
      return $0.selection.kind != "sticker" && $0.selection.kind != "animatedSticker" &&
        (showFill || showStroke)
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.fillStroke, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }

  /// Creates a ``InspectorBar/Button`` that moves the selected design block into the background track as clip.
  /// - Parameters:
  ///   - action: The action to perform when the user triggers the button. By default,
  /// ``EditorEvent/moveSelectionAsClip`` event is invoked.
  ///   - title: The title view which is used to label the button. By default, the `Text` with localization key
  /// `ly_img_editor_inspector_bar_button_move_as_clip` is used.
  ///   - icon: The icon view which is used to label the button. By default, the `Image` ``IMGLYCore/IMGLY/moveAsClip``
  /// is used.
  ///   - isEnabled: Whether the button is enabled. By default, it is always `true`.
  ///   - isVisible: Whether the button is visible. By default, it is only `true` if the selected design block type is
  /// neither `DesignBlockType.audio` nor `.caption`, its parent is not the background track, and its engine scope
  /// `"layer/move"` is allowed.
  /// - Returns: The created button.
  static func moveAsClip(
    action: @escaping InspectorBar.Context.To<Void> = { $0.eventHandler.send(.moveSelectionAsClip) },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = { _ in
      Text(.imgly.localized("ly_img_editor_inspector_bar_button_move_as_clip"))
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { _ in Image.imgly.moveAsClip },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { _ in true },
    isVisible: @escaping InspectorBar.Context.To<Bool> = { context in
      @MainActor func isBackgroundTrack(_ id: DesignBlockID?) throws -> Bool {
        if let id {
          try context.engine.block.getType(id) == DesignBlockType.track.rawValue &&
            context.engine.block.isPageDurationSource(id)
        } else {
          false
        }
      }
      // Captions omit Move-as-clip: they live only on the caption track.
      return try context.selection.type != .audio &&
        context.selection.type != .caption &&
        !isBackgroundTrack(context.selection.parentBlock) &&
        context.engine.block.isAllowedByScope(context.selection.block, key: "layer/move")
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.moveAsClip, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }

  /// Creates a ``InspectorBar/Button`` that moves the selected design block from the background track to an overlay.
  /// - Parameters:
  ///   - action: The action to perform when the user triggers the button. By default,
  /// ``EditorEvent/moveSelectionAsOverlay`` event is invoked.
  ///   - title: The title view which is used to label the button. By default, the `Text` with localization key
  /// `ly_img_editor_inspector_bar_button_move_as_overlay` is used.
  ///   - icon: The icon view which is used to label the button. By default, the `Image`
  /// ``IMGLYCore/IMGLY/moveAsOverlay``  is
  /// used.
  ///   - isEnabled: Whether the button is enabled. By default, it is always `true`.
  ///   - isVisible: Whether the button is visible. By default, it is only `true` if the selected design block type is
  /// not `DesignBlockType.audio`, its parent is the background track, and its engine scope `"layer/move"` is allowed.
  /// - Returns: The created button.
  static func moveAsOverlay(
    action: @escaping InspectorBar.Context.To<Void> = { $0.eventHandler.send(.moveSelectionAsOverlay) },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = { _ in
      Text(.imgly.localized("ly_img_editor_inspector_bar_button_move_as_overlay"))
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { _ in Image.imgly.moveAsOverlay },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { _ in true },
    isVisible: @escaping InspectorBar.Context.To<Bool> = { context in
      @MainActor func isBackgroundTrack(_ id: DesignBlockID?) throws -> Bool {
        if let id {
          try context.engine.block.getType(id) == DesignBlockType.track.rawValue &&
            context.engine.block.isPageDurationSource(id)
        } else {
          false
        }
      }
      return try context.selection.type != .audio &&
        isBackgroundTrack(context.selection.parentBlock) &&
        context.engine.block.isAllowedByScope(context.selection.block, key: "layer/move")
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.moveAsOverlay, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }

  /// Creates a ``InspectorBar/Button`` that opens the replace sheet.
  /// - Parameters:
  ///   - action: The action to perform when the user triggers the button. By default, ``EditorEvent/openSheet(type:)``
  /// event is invoked with sheet type ``SheetType/libraryReplace(style:content:)`` where the library content is picked
  /// from the ``IMGLYCoreUI/AssetLibrary`` based on the `DesignBlockType`, `FillType`, and kind of the selected design
  /// block.
  ///   - title: The title view which is used to label the button. By default, the `Text` with localization key
  /// `ly_img_editor_inspector_bar_button_replace` is used.
  ///   - icon: The icon view which is used to label the button. By default, the `Image` ``IMGLYCore/IMGLY/replace``  is
  /// used.
  ///   - isEnabled: Whether the button is enabled. By default, it is always `true`.
  ///   - isVisible: Whether the button is visible. By default, it is only `true` if the selected design block type is
  /// `DesignBlockType.audio`, `.graphic`, or `.page`, its fill type is `FillType.video` or `.image`, its engine scope
  /// `"fill/change"` is allowed and its kind is not `"voiceover"`, `"sticker"` or `"animatedSticker"`.
  /// - Returns: The created button.
  static func replace(
    action: @escaping InspectorBar.Context.To<Void> = { context in
      let libraryTab = try {
        switch context.selection.type {
        case .audio: context.assetLibrary.audioTab
        case .graphic:
          switch context.selection.fillType {
          case .video:
            context.assetLibrary.videosTab
          case .image:
            if context.selection.kind == "sticker" {
              context.assetLibrary.stickersTab
            } else {
              context.assetLibrary.imagesTab
            }
          default:
            throw EditorError(
              "Unsupported fillType \(context.selection.fillType?.rawValue ?? "") for replace inspector bar button.",
            )
          }
        case .page:
          switch context.selection.fillType {
          case .video:
            context.assetLibrary.videosTab
          case .image:
            context.assetLibrary.imagesTab
          default:
            throw EditorError(
              "Unsupported fillType \(context.selection.fillType?.rawValue ?? "") for replace inspector bar button.",
            )
          }
        default:
          throw EditorError(
            "Unsupported type \(context.selection.type?.rawValue ?? "") for replace inspector bar button.",
          )
        }
      }()
      context.eventHandler.send(.openSheet(type: .libraryReplace { libraryTab }))
    },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = { _ in
      Text(.imgly.localized("ly_img_editor_inspector_bar_button_replace"))
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { _ in Image.imgly.replace },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { _ in true },
    isVisible: @escaping InspectorBar.Context.To<Bool> = {
      try (
        ($0.selection.type == .audio && $0.selection.kind != "voiceover") ||
          (
            ($0.selection.type == .graphic || $0.selection.type == .page) &&
              [.image, .video].contains($0.selection.fillType)
          ),
      ) && $0.engine.block.isAllowedByScope($0.selection.block, key: "fill/change") &&
        $0.selection.kind != "sticker" && $0.selection.kind != "animatedSticker"
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.replace, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }

  /// Creates a ``InspectorBar/Button`` that changes selection from the selected group design block to a design block
  /// within that group.
  /// - Parameters:
  ///   - action: The action to perform when the user triggers the button. By default,
  /// ``EditorEvent/enterGroupForSelection`` event is invoked.
  ///   - title: The title view which is used to label the button. By default, the `Text` with localization key
  /// `ly_img_editor_inspector_bar_button_enter_group` is used.
  ///   - icon: The icon view which is used to label the button. By default, the `Image` ``IMGLYCore/IMGLY/enterGroup``
  /// is used.
  ///   - isEnabled: Whether the button is enabled. By default, it is always `true`.
  ///   - isVisible: Whether the button is visible. By default, it is only `true` if the selected design block type is
  /// `DesignBlockType.group`.
  /// - Returns: The created button.
  static func enterGroup(
    action: @escaping InspectorBar.Context.To<Void> = { $0.eventHandler.send(.enterGroupForSelection) },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = { _ in
      Text(.imgly.localized("ly_img_editor_inspector_bar_button_enter_group"))
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { _ in Image.imgly.enterGroup },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { _ in true },
    isVisible: @escaping InspectorBar.Context.To<Bool> = {
      $0.selection.type == .group
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.enterGroup, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }

  /// Creates a ``InspectorBar/Button`` that selects the group design block containing the selected design block.
  /// - Parameters:
  ///   - action: The action to perform when the user triggers the button. By default,
  /// ``EditorEvent/selectGroupForSelection`` event is invoked.
  ///   - title: The title view which is used to label the button. By default, the `Text` with localization key
  /// `ly_img_editor_inspector_bar_button_select_group` is used.
  ///   - icon: The icon view which is used to label the button. By default, the `Image` ``IMGLYCore/IMGLY/selectGroup``
  ///  is used.
  ///   - isEnabled: Whether the button is enabled. By default, it is always `true`.
  ///   - isVisible: Whether the button is visible. By default, it is only `true` if the selected design block is part
  /// of a group.
  /// - Returns: The created button.
  static func selectGroup(
    action: @escaping InspectorBar.Context.To<Void> = { $0.eventHandler.send(.selectGroupForSelection) },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = { _ in
      Text(.imgly.localized("ly_img_editor_inspector_bar_button_select_group"))
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { _ in Image.imgly.selectGroup },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { _ in true },
    isVisible: @escaping InspectorBar.Context.To<Bool> = { context in
      @MainActor func isGrouped(_ id: DesignBlockID?) throws -> Bool {
        if let id {
          try context.engine.block.getType(id) == DesignBlockType.group.rawValue
        } else {
          false
        }
      }
      return try isGrouped(context.selection.parentBlock)
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.selectGroup, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }

  /// Creates a ``InspectorBar/Button`` that deletes the selected design block.
  /// - Parameters:
  ///   - action: The action to perform when the user triggers the button. By default, ``EditorEvent/deleteSelection``
  /// event is invoked.
  ///   - title: The title view which is used to label the button. By default, the `Text` with localization key
  /// `ly_img_editor_inspector_bar_button_delete` is used.
  ///   - icon: The icon view which is used to label the button. By default, the `Image` ``IMGLYCore/IMGLY/delete``  is
  /// used.
  ///   - isEnabled: Whether the button is enabled. By default, it is always `true`.
  ///   - isVisible: Whether the button is visible. By default, it is only `true` if the selected design block type is
  /// not `DesignBlockType.page`, and its engine scope `"lifecycle/destroy"` is allowed.
  /// - Returns: The created button.
  static func delete(
    action: @escaping InspectorBar.Context.To<Void> = { $0.eventHandler.send(.deleteSelection) },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = { _ in
      Text(.imgly.localized("ly_img_editor_inspector_bar_button_delete")).foregroundColor(.red)
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { _ in Image.imgly.delete.foregroundColor(.red) },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { _ in true },
    isVisible: @escaping InspectorBar.Context.To<Bool> = {
      try $0.selection.type != .page &&
        $0.engine.block.isAllowedByScope($0.selection.block, key: "lifecycle/destroy")
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.delete, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }

  /// Creates a ``InspectorBar/Button`` that enters the text edit mode for the selected design block.
  /// - Parameters:
  ///   - action: The action to perform when the user triggers the button. By default,
  /// ``EditorEvent/enterTextEditModeForSelection`` event is invoked.
  ///   - title: The title view which is used to label the button. By default, the `Text` with localization key
  /// `ly_img_editor_inspector_bar_button_edit_text` is used.
  ///   - icon: The icon view which is used to label the button. By default, the `Image` ``IMGLYCore/IMGLY/editText``
  /// is used.
  ///   - isEnabled: Whether the button is enabled. By default, it is always `true`.
  ///   - isVisible: Whether the button is visible. By default, it is only `true` if the selected design block type is
  /// `DesignBlockType.text` and its engine scope `"text/edit"` is allowed.
  /// - Returns: The created button.
  static func editText(
    action: @escaping InspectorBar.Context.To<Void> = { $0.eventHandler.send(.enterTextEditModeForSelection) },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = { _ in
      Text(.imgly.localized("ly_img_editor_inspector_bar_button_edit_text"))
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { _ in Image.imgly.editText },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { _ in true },
    isVisible: @escaping InspectorBar.Context.To<Bool> = {
      try $0.selection.type == .text &&
        $0.engine.block.isAllowedByScope($0.selection.block, key: "text/edit")
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.editText, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }

  /// Creates a ``InspectorBar/Button`` that opens the format text sheet.
  /// - Parameters:
  ///   - action: The action to perform when the user triggers the button. By default, ``EditorEvent/openSheet(type:)``
  /// event is invoked with sheet type ``SheetType/formatText(style:)``.
  ///   - title: The title view which is used to label the button. By default, the `Text` with localization key
  /// `ly_img_editor_inspector_bar_button_format_text` is used.
  ///   - icon: The icon view which is used to label the button. By default, the `Image` ``IMGLYCore/IMGLY/formatText``
  /// is used.
  ///   - isEnabled: Whether the button is enabled. By default, it is always `true`.
  ///   - isVisible: Whether the button is visible. By default, it is only `true` if the selected design block type is
  /// `DesignBlockType.text` or `.caption` and its engine scope `"text/character"` is allowed.
  /// - Returns: The created button.
  static func formatText(
    action: @escaping InspectorBar.Context.To<Void> = { $0.eventHandler.send(.openSheet(type: .formatText())) },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = { _ in
      Text(.imgly.localized("ly_img_editor_inspector_bar_button_format_text"))
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { _ in Image.imgly.formatText },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { _ in true },
    isVisible: @escaping InspectorBar.Context.To<Bool> = {
      try ($0.selection.type == .text || $0.selection.type == .caption) &&
        $0.engine.block.isAllowedByScope($0.selection.block, key: "text/character")
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.formatText, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }

  /// Creates an ``InspectorBar/Button`` that opens the text style presets sheet.
  /// - Parameters:
  ///   - action: The action to perform when the user triggers the button. By default,
  /// ``EditorEvent/openSheet(type:)`` event is invoked with sheet type ``SheetType/libraryReplace(style:content:)``
  /// using the default text presets and registered Text Designs.
  /// Linked text blocks omit curved text and Text Designs.
  ///   - title: The title view which is used to label the button. By default, the `Text` with localization key
  /// `ly_img_editor_inspector_bar_button_text_styles` is used.
  ///   - icon: The icon view which is used to label the button. By default, the `Image`
  /// ``IMGLYCore/IMGLY/textStyles`` is used.
  ///   - isEnabled: Whether the button is enabled. By default, it is always `true`.
  ///   - isVisible: Whether the button is visible. By default, it is only `true` if the selected design block type is
  /// `DesignBlockType.text`, its engine scope `"text/character"` is allowed, and a source of styles or eligible
  /// Text Designs is available.
  /// - Returns: The created button.
  static func textPresets(
    action: @escaping InspectorBar.Context.To<Void> = { context in
      let sources = context.engine.asset.findAllSources()
      // The engine refuses paths on a text chain frame, including those used by Text Designs.
      let isInTextChain = try context.engine.block.getLinkedTextBlocks(context.selection.block).count > 1
      // Keep both optional sections in the open sheet. They follow source registration while it is visible.
      let designs = context.textDesignPresets
      context.eventHandler.send(.openSheet(type: .libraryReplace(
        .imgly.localized("ly_img_editor_inspector_bar_button_text_styles"),
        style: .only(detent: .imgly.medium),
      ) {
        // Text Combinations are excluded — they are a group (a different block type).
        if sources.contains("ly.img.text") {
          AssetLibraryGroup(.imgly.localized("ly_img_editor_asset_library_section_plain_text")) {
            AssetLibrarySource.textPreset(
              .titleForGroup { TextPresetsGrid.sectionTitle(for: $0) },
              source: .init(id: "ly.img.text"),
            )
          }
        }
        if sources.contains("ly.img.text.styles") {
          DefaultAssetLibrary.textStylePresetGroups
        }
        if !isInTextChain {
          designs
          if sources.contains("ly.img.text.curves") {
            AssetLibrarySource.textPreset(
              .title(.imgly.localized("ly_img_editor_asset_library_section_curve_text")),
              source: .init(id: "ly.img.text.curves"),
            )
          }
        }
      }))
    },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = { _ in
      Text(.imgly.localized("ly_img_editor_inspector_bar_button_text_styles"))
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { _ in Image.imgly.textStyles },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { _ in true },
    isVisible: @escaping InspectorBar.Context.To<Bool> = {
      let sources = $0.engine.asset.findAllSources()
      return try $0.selection.type == .text &&
        $0.engine.block.isAllowedByScope($0.selection.block, key: "text/character") &&
        (sources.contains("ly.img.text.styles") ||
          ($0.hasTextDesigns(in: sources) &&
            $0.engine.block.getLinkedTextBlocks($0.selection.block).count <= 1))
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.textPresets, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }

  /// Creates a button that advances the variation of the selected text design.
  ///
  /// The button appears when the selected text design allows changes to its text and size.
  static func newTextVariation() -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.newTextVariation, action: { context in
      let engine = context.engine
      let block = context.selection.block
      guard engine.block.findAllSelected() == [block], try canGenerateTextVariation(context) else {
        return
      }
      let seed = try engine.block.getInt(block, property: "text/designSeed")
      try engine.block.setInt(block, property: "text/designSeed", value: seed == Int(Int32.max) ? 1 : seed + 1)
      try engine.editor.addUndoStep()
    }, label: { _ in
      Label {
        Text(.imgly.localized("ly_img_editor_inspector_bar_button_new_text_variation"))
      } icon: {
        Image(systemName: "repeat")
      }
    }, isVisible: canGenerateTextVariation)
  }

  private static func canGenerateTextVariation(_ context: InspectorBar.Context) throws -> Bool {
    let block = context.selection.block
    let blockAPI = context.engine.block
    return try context.selection.type == .text &&
      blockAPI.isAllowedByScope(block, key: "text/character") &&
      blockAPI.isAllowedByScope(block, key: "text/edit") &&
      blockAPI.isAllowedByScope(block, key: "layer/resize") &&
      !blockAPI.isTransformLocked(block) &&
      blockAPI.unstable_findLockingVariableBinding(block, edit: .resizeHeight) == nil &&
      blockAPI.getBool(block, property: "text/designHasVariations") &&
      !blockAPI.referencesAnyVariables(block) &&
      blockAPI.getVariableBinding(block, property: "text/fontSize") == nil &&
      blockAPI.getVariableBinding(block, property: "text/typeface") == nil &&
      blockAPI.getVariableBinding(block, property: "text/designSeed") == nil
  }

  /// Creates a ``InspectorBar/Button`` that opens the Text on Path sheet.
  /// - Parameters:
  ///   - action: The action to perform when the user triggers the button. By default, ``EditorEvent/openSheet(type:)``
  /// event is invoked with sheet type ``SheetType/textOnPath(style:)``.
  ///   - title: The title view which is used to label the button. By default, the `Text` with localization key
  /// `ly_img_editor_inspector_bar_button_text_on_path` is used.
  ///   - icon: The icon view which is used to label the button. By default, the `Image` ``IMGLYCore/IMGLY/textOnPath``
  /// is used.
  ///   - isEnabled: Whether the button is enabled. By default, it is always `true`.
  ///   - isVisible: Whether the button is visible. By default, it is only `true` if the selected design block type is
  /// `DesignBlockType.text`, its engine scope `"text/character"` is allowed, and it is not a linked text block.
  /// - Returns: The created button.
  static func textOnPath(
    action: @escaping InspectorBar.Context.To<Void> = { context in
      let hasArtwork = try context.engine.block.getTextArtwork(context.selection.block) != nil
      let sheet: SheetType = hasArtwork ? .textOnPath(style: .only(detent: .imgly.medium)) : .textOnPath()
      context.eventHandler.send(.openSheet(type: sheet))
    },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = { _ in
      Text(.imgly.localized("ly_img_editor_inspector_bar_button_text_on_path"))
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { _ in Image.imgly.textOnPath },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { _ in true },
    isVisible: @escaping InspectorBar.Context.To<Bool> = {
      try $0.selection.type == .text &&
        $0.engine.block.isAllowedByScope($0.selection.block, key: "text/character") &&
        $0.engine.block.getLinkedTextBlocks($0.selection.block).count <= 1
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.textOnPath, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }

  /// Creates a ``InspectorBar/Button`` that opens the shape sheet.
  /// - Parameters:
  ///   - action: The action to perform when the user triggers the button. By default, ``EditorEvent/openSheet(type:)``
  /// event is invoked with sheet type ``SheetType/shape(style:)``.
  ///   - title: The title view which is used to label the button. By default, the `Text` with localization key
  /// `ly_img_editor_inspector_bar_button_shape` is used.
  ///   - icon: The icon view which is used to label the button. By default, the `Image` ``IMGLYCore/IMGLY/shape``  is
  /// used.
  ///   - isEnabled: Whether the button is enabled. By default, it is always `true`.
  ///   - isVisible: Whether the button is visible. By default, it is only `true` if the selected design block fill type
  /// is not `FillType.image` or its kind is not `"sticker"` and its kind is not `"animatedSticker"`, its engine
  /// scope `"shape/change"` is allowed, and its shape type is `ShapeType.star`, `.polygon`, or `.rect`. Lines are
  /// excluded because their thickness is configured via the stroke section, not shape options.
  /// - Returns: The created button.
  static func shape(
    action: @escaping InspectorBar.Context.To<Void> = { $0.eventHandler.send(.openSheet(type: .shape())) },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = { _ in
      Text(.imgly.localized("ly_img_editor_inspector_bar_button_shape"))
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { _ in Image.imgly.shape },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { _ in true },
    isVisible: @escaping InspectorBar.Context.To<Bool> = { context in
      try (context.selection.fillType != .image || context.selection.kind != "sticker") &&
        context.selection.kind != "animatedSticker" &&
        context.engine.block.isAllowedByScope(context.selection.block, key: "shape/change") &&
        context.engine.block.supportsShape(context.selection.block) &&
        [.star, .polygon, .rect].contains(
          context.engine.block.getShape(context.selection.block)
            .flatMap { try ShapeType(rawValue: context.engine.block.getType($0)) },
        )
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.shape, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }

  /// Creates an ``InspectorBar/Button`` that opens the text background sheet.
  /// - Parameters:
  ///   - action: The action to perform when the user triggers the button. By default, ``EditorEvent/openSheet(type:)``
  /// event is invoked with sheet type ``SheetType/textBackground(style:)``.
  ///   - title: The title view which is used to label the button. By default, the `Text` with localization key
  /// `ly_img_editor_inspector_bar_button_text_background` is used.
  ///   - icon: The icon view which is used to label the button. By default, the ``BackgroundColorIcon`` is used.
  ///   - isEnabled: Whether the button is enabled. By default, it is always `true`.
  ///   - isVisible: Whether the button is visible. By default, it is only `true` if the selected design block type is
  /// `DesignBlockType.text` or `.caption` and its engine scope `"text/character"` is allowed.
  /// - Returns: The created button.
  static func textBackground(
    action: @escaping InspectorBar.Context.To<Void> = { $0.eventHandler.send(.openSheet(type: .textBackground())) },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = { _ in
      Text(.imgly.localized("ly_img_editor_inspector_bar_button_text_background"))
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { BackgroundColorIcon(id: $0.selection.block) },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { _ in true },
    isVisible: @escaping InspectorBar.Context.To<Bool> = { context in
      try (context.selection.type == .text || context.selection.type == .caption) &&
        context.engine.block.isAllowedByScope(context.selection.block, key: "text/character")
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.textBackground, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }

  /// Creates an ``InspectorBar/Button`` that opens the text highlight sheet.
  /// - Parameters:
  ///   - action: The action to perform when the user triggers the button. By default, ``EditorEvent/openSheet(type:)``
  /// event is invoked with sheet type ``SheetType/textHighlight(style:)``.
  ///   - title: The title view which is used to label the button. By default, the `Text` with localization key
  /// `ly_img_editor_inspector_bar_button_text_highlight` is used.
  ///   - icon: The icon view which is used to label the button. By default, the ``TextHighlightIcon`` is used.
  ///   - isEnabled: Whether the button is enabled. By default, it is always `true`.
  ///   - isVisible: Whether the button is visible. By default, it is only `true` if the selected design block type is
  /// `DesignBlockType.text` or `.caption` and its engine scope `"fill/change"` is allowed.
  /// - Returns: The created button.
  static func textHighlight(
    action: @escaping InspectorBar.Context.To<Void> = { $0.eventHandler.send(.openSheet(type: .textHighlight())) },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = { _ in
      Text(.imgly.localized("ly_img_editor_inspector_bar_button_text_highlight"))
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { TextHighlightIcon(id: $0.selection.block) },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { _ in true },
    isVisible: @escaping InspectorBar.Context.To<Bool> = { context in
      try (context.selection.type == .text || context.selection.type == .caption) &&
        context.engine.block.isAllowedByScope(context.selection.block, key: "fill/change")
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.textHighlight, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }

  /// Creates a ``InspectorBar/Button`` that opens the animation sheet.
  /// - Parameters:
  ///   - action: The action to perform when the user triggers the button. By default, ``EditorEvent/openSheet(type:)``
  /// event is invoked with sheet type ``SheetType/animation(style:)``.
  ///   - title: The title view which is used to label the button. By default, the `Text` with localization key
  /// `ly_img_editor_inspector_bar_button_animations` is used.
  ///   - icon: The icon view which is used to label the button. By default, the `Image` ``IMGLYCore/IMGLY/animation``
  /// is used.
  ///   - isEnabled: Whether the button is enabled. By default, it is always `true`.
  ///   - isVisible: Whether the button is visible. By default, it is only `true` if the selected design block type
  /// is neither `DesignBlockType.page` nor `.audio`, the block supports animation, and the `appearance/animation` scope
  /// allows editing it.
  /// - Returns: The created button.
  static func animation(
    action: @escaping InspectorBar.Context.To<Void> = {
      $0.eventHandler.send(.openSheet(type: .animation()))
    },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = { _ in
      Text(.imgly.localized("ly_img_editor_inspector_bar_button_animations"))
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { _ in Image.imgly.animation },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { _ in true },
    isVisible: @escaping InspectorBar.Context.To<Bool> = { context in
      try context.selection.type != .page &&
        context.selection.type != .audio &&
        context.engine.block.supportsAnimation(context.selection.block) &&
        context.engine.block.isAllowedByScope(context.selection.block, key: "appearance/animation")
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.animation, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }

  /// Creates an inspector-bar button that opens the transition sheet for an eligible outgoing clip.
  static func transition(
    action: @escaping InspectorBar.Context.To<Void> = {
      $0.eventHandler.send(.openSheet(type: .transition(id: $0.selection.block)))
    },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = { _ in
      Text(.imgly.localized("ly_img_editor_inspector_bar_button_transition"))
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { _ in Image.imgly.transition },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { _ in true },
    isVisible: @escaping InspectorBar.Context.To<Bool> = { context in
      transitionIncomingClip(engine: context.engine, outgoing: context.selection.block) != nil
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.transition, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }

  /// Creates a ``InspectorBar/Button`` that opens the captions sheet to edit the caption list.
  /// - Parameters:
  ///   - action: The action to perform when the user triggers the button. By default, ``EditorEvent/openSheet(type:)``
  /// event is invoked with sheet type ``SheetType/captions(style:)``.
  ///   - title: The title view which is used to label the button. By default, the `Text` with localization key
  /// `ly_img_editor_inspector_bar_button_edit_captions` is used.
  ///   - icon: The icon view which is used to label the button. By default, the `Image` ``IMGLYCore/IMGLY/captions``
  /// is used.
  ///   - isEnabled: Whether the button is enabled. By default, it is always `true`.
  ///   - isVisible: Whether the button is visible. By default, it is only `true` if the selected design block type is
  /// `DesignBlockType.caption` and the `text/edit` scope allows editing it.
  /// - Returns: The created button.
  static func editCaptions(
    action: @escaping InspectorBar.Context.To<Void> = { $0.eventHandler.send(.openSheet(type: .captions())) },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = { _ in
      Text(.imgly.localized("ly_img_editor_inspector_bar_button_edit_captions"))
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { _ in Image.imgly.captions },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { _ in true },
    isVisible: @escaping InspectorBar.Context.To<Bool> = {
      // A caption *is* a text block, so editing its text is governed by `text/edit` — there is no caption
      // scope. Gated from the outset: once captions ship ungated, adding this would take the feature away
      // from integrators who had denied the scope and kept caption editing regardless.
      try $0.selection.type == .caption
        && $0.engine.block.isAllowedByScope($0.selection.block, key: "text/edit")
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.editCaptions, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }

  /// Creates a ``InspectorBar/Button`` that opens the caption style preset grid.
  /// - Parameters:
  ///   - action: The action to perform when the user triggers the button. By default, ``EditorEvent/openSheet(type:)``
  /// event is invoked with sheet type ``SheetType/captionStyle(style:id:)`` for the selected caption.
  ///   - title: The title view which is used to label the button. By default, the `Text` with localization key
  /// `ly_img_editor_inspector_bar_button_caption_style` is used.
  ///   - icon: The icon view which is used to label the button. By default, the `Image`
  /// ``IMGLYCore/IMGLY/textStyles`` is used.
  ///   - isEnabled: Whether the button is enabled. By default, it is always `true`.
  ///   - isVisible: Whether the button is visible. By default, it is only `true` if the selected design block type is
  /// `DesignBlockType.caption` and the caption presets asset source is registered.
  /// - Returns: The created button.
  static func captionStyle(
    action: @escaping InspectorBar.Context.To<Void> = {
      $0.eventHandler.send(.openSheet(type: .captionStyle(id: $0.selection.block)))
    },
    @ViewBuilder title: @escaping InspectorBar.Context.To<some View> = { _ in
      Text(.imgly.localized("ly_img_editor_inspector_bar_button_caption_style"))
    },
    @ViewBuilder icon: @escaping InspectorBar.Context.To<some View> = { _ in Image.imgly.textStyles },
    isEnabled: @escaping InspectorBar.Context.To<Bool> = { _ in true },
    isVisible: @escaping InspectorBar.Context.To<Bool> = {
      try $0.selection.type == .caption &&
        $0.engine.asset.findAllSources().contains("ly.img.caption.presets")
    },
  ) -> some InspectorBar.Item {
    InspectorBar.Button(id: ID.captionStyle, action: action, label: { context in
      let title = try title(context)
      let icon = try icon(context)
      Label { title } icon: { icon }
    }, isEnabled: isEnabled, isVisible: isVisible)
  }
}
