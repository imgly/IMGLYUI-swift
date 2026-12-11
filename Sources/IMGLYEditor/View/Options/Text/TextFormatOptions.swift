@_spi(Internal) import IMGLYCore
@_spi(Internal) import IMGLYCoreUI
@_spi(Internal) import enum IMGLYCoreUI.HorizontalAlignment
@_spi(Internal) import IMGLYEngine
import SwiftUI

struct TextFormatOptions: View {
  /// Observed, so that a change of a selected block refreshes this view.
  @EnvironmentObject private var selectedBlockState: SelectedBlockState
  @EnvironmentObject private var interactor: Interactor
  @Environment(\.imglySelection) private var id

  private var fontLibrary: FontLibrary {
    interactor.fontLibrary
  }

  private var isTextOnPath: Bool {
    !interactor.hasTextArtwork(id) && interactor.isTextOnPath(id)
  }

  private var hasPathLayout: Bool {
    isTextOnPath || interactor.hasTextArtwork(id)
  }

  /// Captions reuse the text formatting UI but their properties live under `caption/*` instead of `text/*`.
  /// The direct property bindings below are namespaced via ``namespacedProperty(_:)``; bold/italic, letter
  /// case, and decorations write the whole block so the engine fans them out across the track (list style is
  /// hidden — the engine can't sync it).
  private var isCaption: Bool {
    interactor.sheetContent(id) == .caption
  }

  private var namespace: String {
    isCaption ? "caption" : "text"
  }

  /// The engine refuses automatic font size on every frame of a text chain.
  private var isInTextChain: Bool {
    guard let id else { return false }
    return interactor.get(id) { engine, block in try engine.block.isInTextChain(block) } ?? false
  }

  /// The engine refuses Auto height, and clipping off, while the text continues in a next frame.
  private var hasNextTextBlock: Bool {
    guard let id else { return false }
    return interactor.get(id) { engine, block in try engine.block.hasNextTextBlock(block) } ?? false
  }

  /// A property in the block's text namespace (`text/*` or `caption/*`), e.g. `namespacedProperty("fontSize")`.
  private func namespacedProperty(_ suffix: String) -> Property {
    Property(rawValue: "\(namespace)/\(suffix)")
  }

  var body: some View {
    let content = interactor.sheetContent(id)
    List {
      // Several texts keep the controls that set one value on every block. The style toggles flip each block on
      // its own, and the letter and frame options read the cursor range or the frame of one block.
      let editsSeveralBlocks = interactor.editsSeveralBlocks(id)
      if content == .text || content == .caption {
        fontSelection
        if !editsSeveralBlocks {
          fontWeightSelection
        }
        fontSizeSelection
        alignmentSelection
        if !editsSeveralBlocks {
          letterOptions
        }
        // Caption tracks and Text Designs control the size of their text frames.
        if !isCaption, !editsSeveralBlocks, !interactor.hasTextDesign(id), interactor.isAllowed(
          id,
          scope: .layerResize,
        ) {
          frameBehavior
            .disabled(isTextOnPath)
          overflow
            .disabled(hasPathLayout)
        }
      }
    }
  }

  // MARK: - @ViewBuilder

  @ViewBuilder var fontSelection: some View {
    let fontAssetID = interactor.bindFontAssetID(id, fontFileURIProperty: namespacedProperty("fontFileUri"))
    let isFontMixed = interactor.isMixed(id, property: namespacedProperty("fontFileUri"))
    let allowedTypefaces = Self.allowedTypefaces(interactor, id)
    let sections = { [fontLibrary] in
      fontLibrary.sections.map {
        FontLimits.filter($0, allowedTypefaces: allowedTypefaces) { $0.result.payload?.typeface?.name }
      }
    }

    NavigationLinkPicker(
      title: .imgly.localized("ly_img_editor_sheet_format_text_label_font"),
      data: sections,
      selection: fontAssetID,
      sectionTitle: FontLibrary.sectionTitle,
      topRow: interactor.isFontUploadEnabled ? AnyView(FontUploadButton()) : nil,
    ) { asset, isSelected in
      FontLoader(fontURL: asset.result.payload?.typeface?.previewFont?.uri) { fontName in
        Label(asset.labelOrTypefaceName ?? "Unnamed Typeface", systemImage: "checkmark")
          .labelStyle(.icon(hidden: !isSelected, titleFont: .custom(fontName, size: 17)))
      } placeholder: {
        Label(asset.labelOrTypefaceName ?? "Unnamed Typeface", systemImage: "checkmark")
          .labelStyle(.icon(hidden: !isSelected, titleFont: .custom("", size: 17)))
      }
    } linkLabel: { selection in
      isFontMixed ? Text(.imgly.localized("ly_img_editor_sheet_layer_label_mixed"))
        : Text(selection?.labelOrTypefaceName ?? "Default")
    }
  }

  var fontWeightSelection: some View {
    HStack(spacing: 32) {
      PropertyButton(property: .bold, selection: interactor.bindBoldToggle(id))
      PropertyButton(property: .italic, selection: interactor.bindItalicToggle(id))
      PropertyButton(property: .underline, selection: interactor.bindUnderlineToggle(id))
      PropertyButton(property: .strikethrough, selection: interactor.bindStrikethroughToggle(id))
      Spacer()
      let selection: Binding<String?> = interactor.bind(
        id, default: nil as String?,
      ) { engine, block -> String? in
        try engine.block.resolveTextFontID(block)
      } setter: { engine, blocks, value, completion in
        guard let value else { return false }
        let changed = try blocks.filter {
          let typeface = try engine.block.getTypeface($0)
          let styles = try engine.block.getTextFontStyles($0).first
          let weights = try engine.block.getTextFontWeights($0).first
          let currentFont = typeface.fonts.first { $0.style == styles && $0.weight == weights }
          return currentFont != nil
        }
        try changed.forEach {
          let typeface = try engine.block.getTypeface($0)
          let font = typeface.fonts.first { $0.id == value }
          if let uri = font?.uri {
            try engine.block.setFont($0, fontFileURL: uri, typeface: typeface)
          }
        }

        let didChange = !changed.isEmpty
        return try (completion?(engine, blocks, didChange) ?? false) || didChange
      }

      if let id, Self.fontWeightSections(interactor, id).contains(where: { !$0.isEmpty }) {
        let sections = { [interactor] in Self.fontWeightSections(interactor, id) }
        NavigationLinkPicker(
          title: .imgly.localized("ly_img_editor_sheet_format_text_label_font_weight"),
          data: sections,
          inlineTitle: false,
          selection: selection,
        ) { asset, isSelected in
          FontLabel(fontURL: asset.uri, isSelected: isSelected, title: asset.localizedSubFamiliy)
        } linkLabel: { selection in
          if let selection {
            Text(selection.localizedSubFamiliy)
          } else {
            Text(.imgly.localized("ly_img_editor_sheet_format_text_font_subfamily_mixed"))
          }
        }
      }
    }
    .labelStyle(.iconOnly)
    .buttonStyle(.borderless) // or .plain will do the job
  }

  /// The fonts of the block's typeface in the order of their weight: the upright ones, then the italic ones.
  private static func fontWeightSections(_ interactor: Interactor, _ id: Interactor.BlockID) -> [[Interactor.Font]] {
    let fonts: [Interactor.Font] = interactor.get(id) { engine, block in
      (try? engine.block.getTypeface(block))?.fonts ?? []
    } ?? []
    let sortedFonts = fonts.sorted { $0.weight.rawValue < $1.weight.rawValue }
    return [sortedFonts.filter { $0.style != .italic }, sortedFonts.filter { $0.style == .italic }]
  }

  /// The typeface names the block accepts. Empty allows every typeface.
  static func allowedTypefaces(_ interactor: Interactor, _ id: Interactor.BlockID?) -> [String] {
    guard let engine = interactor.engine, let id else { return [] }
    return (try? engine.block.getTextAllowedTypefaces(id)) ?? []
  }

  static func fontSizeRange(_ interactor: Interactor, isPixel: Bool) -> ClosedRange<Float> {
    guard let engine = interactor.engine else {
      return FontLimits.fontSizeRange(isPixel: isPixel, minFontSize: 0, maxFontSize: 0, dpi: 72)
    }
    var dpi: Float = 72
    if let scene = try? engine.scene.get(), let sceneDPI = try? engine.block.getFloat(scene, property: "scene/dpi") {
      dpi = sceneDPI
    }
    return FontLimits.fontSizeRange(
      isPixel: isPixel,
      minFontSize: (try? engine.editor.getSettingFloat("text/minFontSize")) ?? 0,
      maxFontSize: (try? engine.editor.getSettingFloat("text/maxFontSize")) ?? 0,
      dpi: dpi,
    )
  }

  @ViewBuilder var fontSizeSelection: some View {
    // Read the scene's font-size unit so the stepper range and unit match what the engine
    // returns from the unit-aware text/fontSize property.
    let fontUnit: Interactor.FontUnit = (try? interactor.engine?.scene.getFontSizeUnit()) ?? .pt
    let fontSizeRange = Self.fontSizeRange(interactor, isPixel: fontUnit == .px)
    // Auto resizes the frame, so it needs the resize scope, and captions keep a preset frame.
    let showsAutomaticFontSize = !isCaption && interactor.isAllowed(id, scope: .layerResize) && !isInTextChain
    let automaticFontSize = bindAutomaticFontSize()
    Section {
      PropertyStepper<Float>(
        .imgly.localized("ly_img_editor_sheet_format_text_label_font_size"),
        in: fontSizeRange,
        step: 1,
        property: namespacedProperty("fontSize"),
        unit: fontUnit == .px ? "px" : "pt",
        decimals: 1,
        setter: textFontSizeEndingAutomaticFontSize(),
        // A loaded scene keeps sizes outside the limits, so the stepper shows the clamped size.
        getter: { engine, block, propertyBlock, property in
          let size = try Interactor.Getter.textFontSize()(engine, block, propertyBlock, property)
          return min(max(size, fontSizeRange.lowerBound), fontSizeRange.upperBound)
        },
        valueLabel: showsAutomaticFontSize && automaticFontSize.wrappedValue
          ? String(localized: .imgly.localized("ly_img_editor_sheet_format_text_label_font_size_auto"))
          : nil,
      )
      if showsAutomaticFontSize {
        Toggle(isOn: automaticFontSize) {
          Text(.imgly.localized("ly_img_editor_sheet_format_text_label_font_size_auto"))
        }
        .tint(.blue)
      }
    }
  }

  /// Turning Auto on fixes the frame at its current size, so the fit is visible, and lets the size shrink to half
  /// of the current size. The sizes are in the scene's font unit, the unit of `getTextFontSizes`.
  private func bindAutomaticFontSize() -> Binding<Bool> {
    let enabled = namespacedProperty("automaticFontSizeEnabled")
    let minSize = namespacedProperty("minAutomaticFontSize")
    let maxSize = namespacedProperty("maxAutomaticFontSize")
    return interactor.bind(id, default: false) { engine, block in
      try engine.block.getBool(block, property: enabled.rawValue)
    } setter: { engine, blocks, value, completion in
      let changed = try blocks.filter { try engine.block.getBool($0, property: enabled.rawValue) != value }
      // The engine refuses Auto on a frame of a text chain, so check every block before a frame changes.
      if value, try changed.contains(where: { try engine.block.isInTextChain($0) }) {
        return false
      }
      for block in changed {
        if value {
          let fontSize = try engine.block.getTextFontSizes(block).first
            ?? engine.block.getFloat(block, property: namespacedProperty("fontSize").rawValue)
          try engine.block.setWidth(block, value: engine.block.getFrameWidth(block))
          try engine.block.setHeight(block, value: engine.block.getFrameHeight(block))
          try engine.block.setWidthMode(block, mode: .absolute)
          try engine.block.setHeightMode(block, mode: .absolute)
          try engine.block.setFloat(block, property: minSize.rawValue, value: (fontSize * 0.5).rounded())
          try engine.block.setFloat(block, property: maxSize.rawValue, value: fontSize)
        } else {
          try engine.block.setHeightMode(block, mode: .auto)
        }
        try engine.block.setBool(block, property: enabled.rawValue, value: value)
      }
      let didChange = !changed.isEmpty
      return try (completion?(engine, blocks, didChange) ?? false) || didChange
    }
  }

  /// A picked size ends Auto, and the frame grows with the text again. The stepper adds the undo step at the end
  /// of the edit, so Auto, the frame and the size undo together.
  private func textFontSizeEndingAutomaticFontSize() -> Interactor.PropertySetter<Float> {
    let setFontSize = Interactor.Setter.textFontSize()
    let enabled = namespacedProperty("automaticFontSizeEnabled")
    return { engine, blocks, propertyBlock, property, value, completion in
      var endedAutomaticFontSize = false
      for block in blocks where try engine.block.getBool(block, property: enabled.rawValue) {
        try engine.block.setHeightMode(block, mode: .auto)
        try engine.block.setBool(block, property: enabled.rawValue, value: false)
        endedAutomaticFontSize = true
      }
      let didSetFontSize = try setFontSize(engine, blocks, propertyBlock, property, value, completion)
      return didSetFontSize || endedAutomaticFontSize
    }
  }

  var alignmentSelection: some View {
    Section {
      HStack {
        let alignmentX: Binding<HorizontalAlignment?> = interactor.bind(
          id, property: namespacedProperty("horizontalAlignment"),
        )
        let effectiveAlignmentX: HorizontalAlignment? = id.flatMap { blockID in
          interactor.get(blockID) { engine, block in
            HorizontalAlignment(try engine.block.getTextEffectiveHorizontalAlignment(block))
          }
        }
        HStack(spacing: 16) {
          PropertyButton(property: .left, selection: alignmentX)
          PropertyButton(property: .center, selection: alignmentX)
          PropertyButton(property: .right, selection: alignmentX)
          PropertyButton(property: .justify, selection: alignmentX)
            .disabled(hasPathLayout)
          GenericPropertyButton(property: HorizontalAlignment.auto, selection: alignmentX) {
            Label {
              Text(HorizontalAlignment.auto.localizedStringResource)
            } icon: {
              // Only use effectiveAlignment when stored alignment is Auto, because that's
              // when getTextEffectiveHorizontalAlignment resolves based on actual text direction.
              Image(
                HorizontalAlignment.auto.autoImageName(
                  forEffectiveAlignment: alignmentX.wrappedValue == .auto ? effectiveAlignmentX : nil,
                ),
                bundle: .module,
              )
            }
            .symbolRenderingMode(.monochrome)
          }
        }
        Spacer()
        HStack(spacing: 16) {
          let alignmentY: Binding<VerticalAlignment?> = interactor.bind(
            id, property: namespacedProperty("verticalAlignment"),
          )
          PropertyButton(property: .top, selection: alignmentY)
          PropertyButton(property: .center, selection: alignmentY)
          PropertyButton(property: .bottom, selection: alignmentY)
        }
      }
      .padding([.leading, .trailing], 16)
      .labelStyle(.iconOnly)
      .buttonStyle(.borderless)
      // Captions have no writing mode, text on a path follows its path, and a text chain flows horizontal lines.
      // Several blocks hide it, as on web and Android.
      if !isCaption, !hasPathLayout, !isInTextChain, !interactor.editsSeveralBlocks(id) {
        HStack(spacing: 16) {
          let writingMode: Binding<WritingMode?> = interactor.bind(id, property: .key(.textWritingMode))
          PropertyButton(property: .horizontal, selection: writingMode, allowsDeselection: false)
          PropertyButton(property: .verticalRightToLeft, selection: writingMode, allowsDeselection: false)
          PropertyButton(property: .verticalLeftToRight, selection: writingMode, allowsDeselection: false)
          Spacer()
        }
        .padding([.leading, .trailing], 16)
        .labelStyle(.iconOnly)
        .buttonStyle(.borderless)
      }
    } header: {
      Text(.imgly.localized("ly_img_editor_sheet_format_text_label_alignment"))
    }
  }

  @ViewBuilder var frameBehavior: some View {
    let selection: Binding<TextFrameBehavior?> = interactor.bind(id) { engine, block in
      let heightMode = try engine.block.getHeightMode(block)
      switch heightMode {
      case .auto:
        let widthMode = try engine.block.getWidthMode(block)
        if widthMode == .auto {
          return .auto
        }
        return .autoHeight
      case .absolute:
        return .fixed
      default:
        return .auto
      }
    } setter: { engine, blocks, value, completion in
      let changed = try blocks.filter {
        let height = try engine.block.getHeightMode($0)
        let width = try engine.block.getWidthMode($0)
        switch value {
        case .fixed:
          return height != .absolute
        case .autoHeight:
          return height != .auto || width != .absolute
        case .auto:
          return height != .auto || width != .auto
        }
      }
      // The engine refuses Auto height while the text continues in a next frame, so check every block first.
      if value != .fixed, try changed.contains(where: { try engine.block.hasNextTextBlock($0) }) {
        return false
      }

      try changed.forEach {
        switch value {
        case .autoHeight:
          let width = try engine.block.getFrameWidth($0)
          try engine.block.setWidth($0, value: width)
          try engine.block.setHeightMode($0, mode: .auto)
          try engine.block.setWidthMode($0, mode: .absolute)
        case .fixed:
          let width = try engine.block.getFrameWidth($0)
          let height = try engine.block.getFrameHeight($0)
          try engine.block.setWidth($0, value: width)
          try engine.block.setHeight($0, value: height)
          try engine.block.setHeightMode($0, mode: .absolute)
          try engine.block.setWidthMode($0, mode: .absolute)
        case .auto:
          try engine.block.setHeightMode($0, mode: .auto)
          try engine.block.setWidthMode($0, mode: .auto)
        }
        // The engine fits the font size only in a fixed frame, so a frame that grows with its text ends Auto.
        if value != .fixed {
          try engine.block.setBool($0, property: namespacedProperty("automaticFontSizeEnabled").rawValue, value: false)
        }
      }

      let didChange = !changed.isEmpty
      return try (completion?(engine, blocks, didChange) ?? false) || didChange
    }

    MenuPicker(
      title: .imgly.localized("ly_img_editor_sheet_format_text_label_frame_behaviour"),
      data: hasNextTextBlock ? [TextFrameBehavior.fixed] : TextFrameBehavior.allCases,
      selection: selection,
    )
  }

  @ViewBuilder var overflow: some View {
    let showOverflowBinding: Binding<Bool> = interactor.bind(id, default: false) { engine, block in
      try engine.block.getHeightMode(block) == .absolute
    } setter: { _, _, _, _ in
      false
    }
    if showOverflowBinding.wrappedValue {
      let clipProperty = namespacedProperty("clipLinesOutsideOfFrame").rawValue
      let ellipsizeProperty = namespacedProperty("ellipsizeOverflow").rawValue
      let selection: Binding<TextOverflowBehavior?> = interactor.bind(id) { engine, block in
        guard try engine.block.getBool(block, property: clipProperty) else {
          return .show
        }
        return try engine.block.getBool(block, property: ellipsizeProperty) ? .ellipsis : .clip
      } setter: { engine, blocks, value, completion in
        if value == .show, try blocks.contains(where: { try engine.block.hasNextTextBlock($0) }) {
          return false
        }
        // Both properties change before the one undo step that the completion adds.
        try blocks.forEach {
          try engine.block.setBool($0, property: clipProperty, value: value != .show)
          try engine.block.setBool($0, property: ellipsizeProperty, value: value == .ellipsis)
        }
        let didChange = !blocks.isEmpty
        return try (completion?(engine, blocks, didChange) ?? false) || didChange
      }
      MenuPicker(
        title: .imgly.localized("ly_img_editor_sheet_format_text_label_frame_clipping"),
        data: hasNextTextBlock ? [TextOverflowBehavior.clip, .ellipsis] : TextOverflowBehavior.allCases,
        selection: selection,
      )
    }
  }

  @ViewBuilder var letterOptions: some View {
    Section {
      HStack {
        let letterCase = interactor.bindLetterCase(id)
        PropertyButton(property: .normal, selection: letterCase, allowsDeselection: false)
        Spacer()
        PropertyButton(property: .uppercase, selection: letterCase, allowsDeselection: false)
        Spacer()
        PropertyButton(property: .lowercase, selection: letterCase, allowsDeselection: false)
        Spacer()
        PropertyButton(property: .titlecase, selection: letterCase, allowsDeselection: false)
      }
      .padding([.leading, .trailing], 16)
      .labelStyle(.iconOnly)
      .buttonStyle(.borderless)
    } header: {
      Text(.imgly.localized("ly_img_editor_sheet_format_text_label_letter_case"))
    }
    Section {
      PropertyStepper<Float>(
        .imgly.localized("ly_img_editor_sheet_format_text_label_letter_spacing"),
        in: -0.15 ... 1.4,
        step: 0.01,
        property: namespacedProperty("letterSpacing"),
      )
    }
    // Hidden for captions: the scale is a text-run attribute and has no caption/* property to sync.
    if !isCaption {
      Section {
        PropertyStepper<Float>(
          .imgly.localized("ly_img_editor_sheet_format_text_label_horizontal_scale"),
          in: 50 ... 200,
          step: 1,
          property: namespacedProperty("horizontalScale"),
          unit: "%",
          decimals: 0,
          setter: Interactor.Setter.textHorizontalScalePercent(),
          getter: Interactor.Getter.textHorizontalScalePercent(),
          valueLabel: interactor.hasMixedTextHorizontalScales(id)
            ? String(localized: .imgly.localized("ly_img_editor_sheet_format_text_font_subfamily_mixed"))
            : nil,
        )
      }
    }
    // List style is hidden for captions: the engine has no cross-caption sync for it, so it would apply to
    // the selected caption only — out of step with the rest of the sheet, which fans out to the whole track.
    if !isCaption {
      listStyleSelection
        .disabled(hasPathLayout)
    }
    scriptStyleSelection
    Section {
      PropertyStepper<Float>(
        .imgly.localized("ly_img_editor_sheet_format_text_label_line_height"),
        in: 0.1 ... 2.5,
        step: 0.05,
        property: namespacedProperty("lineHeight"),
        // The engine syncs the block property to every caption of the track, so a caption keeps it.
        setter: isCaption ? Interactor.Setter.set() : Interactor.Setter.textLineHeight(),
        getter: isCaption ? Interactor.Getter.get() : Interactor.Getter.textLineHeight(),
      )
    }
    .disabled(isTextOnPath)
    Section {
      PropertyStepper<Float>(
        .imgly.localized("ly_img_editor_sheet_format_text_label_paragraph_spacing"),
        in: 0 ... 2.5,
        step: 0.05,
        property: namespacedProperty("paragraphSpacing"),
      )
    }
    .disabled(isTextOnPath)
    Section {
      PropertyPicker<TextWrapStyle>(
        .imgly.localized("ly_img_editor_sheet_format_text_label_wrap_style"),
        property: namespacedProperty("wrapStyle"),
      )
      // Artwork sets the lines of its text, so unlike line height it leaves no wrap to style.
      .disabled(hasPathLayout)
      // Captions show no hyphenation, as the web caption inspector does.
      if !isCaption {
        TextHyphenationRows()
          .disabled(isTextOnPath)
      }
    }
  }

  var listStyleSelection: some View {
    Section {
      HStack {
        let listStyle = interactor.bindListStyle(id)

        // Wrap so that PropertyButton's toggle-off (nil) maps to .none instead of mixed state.
        let mappedListStyle = Binding<IMGLYEngine.ListStyle?>(
          get: { listStyle.wrappedValue },
          set: { listStyle.wrappedValue = $0 ?? .none },
        )

        PropertyButton(property: ListStyle.none, selection: mappedListStyle)
        Spacer()
        PropertyButton(property: ListStyle.unordered, selection: mappedListStyle)
        Spacer()
        PropertyButton(property: ListStyle.ordered, selection: mappedListStyle)
      }
      .padding([.leading, .trailing], 16)
      .labelStyle(.iconOnly)
      .buttonStyle(.borderless)
    } header: {
      Text(.imgly.localized("ly_img_editor_sheet_format_text_label_list_style"))
    }
  }

  var scriptStyleSelection: some View {
    Section {
      HStack {
        let scriptStyle = interactor.bindScriptStyle(id)
        PropertyButton(property: ScriptStyle.normal, selection: scriptStyle, allowsDeselection: false)
        Spacer()
        PropertyButton(property: ScriptStyle.superscript, selection: scriptStyle, allowsDeselection: false)
        Spacer()
        PropertyButton(property: ScriptStyle.subscript, selection: scriptStyle, allowsDeselection: false)
      }
      .padding([.leading, .trailing], 16)
      .labelStyle(.iconOnly)
      .buttonStyle(.borderless)
    } header: {
      Text(.imgly.localized("ly_img_editor_sheet_format_text_label_script_style"))
    }
  }
}

// MARK: - Extensions

@_spi(Internal) extension Interactor.Font: @retroactive Identifiable {
  @_spi(Internal) public var id: String {
    uri.absoluteString
  }
}
