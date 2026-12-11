@_spi(Internal) import IMGLYCore
@_spi(Internal) import IMGLYCoreUI
@_spi(Internal) import enum IMGLYCoreUI.HorizontalAlignment
import IMGLYEngine
import SwiftUI

/// Options sheet that lets a text block follow an SVG baseline path.
struct TextOnPathOptions: View {
  /// Observed, so that a change of a selected block refreshes this view.
  @EnvironmentObject private var selectedBlockState: SelectedBlockState
  @EnvironmentObject private var interactor: Interactor
  @Environment(\.imglySelection) private var id

  @State private var sheetState: EffectSheetState = .selection

  private static let sourceID = "ly.img.text.curves"

  // MARK: - Bindings

  /// Identifier is `nil` only when the block has no path (so None highlights); a manually edited path
  /// clears the external-ref hint, so it reads back empty — non-`nil`, matching neither None nor a tile.
  private static let selectionGetter: Interactor.RawGetter<AssetSelection> = { engine, block in
    guard try engine.block.getTextOnPath(block) != nil else {
      return AssetSelection()
    }
    let externalRef = try engine.block.getString(block, property: Property.key(.textPathExternalRef).rawValue)
    return AssetSelection(identifier: externalRef)
  }

  /// Only clears the path (None tile) — curve tiles apply their style preset via the asset API.
  private static let selectionSetter: Interactor.RawSetter<AssetSelection> = { engine, blocks, value, completion in
    guard value.identifier == nil else { return false }
    try blocks.forEach { try engine.block.setTextOnPath($0, svgPath: nil) }
    return try (completion?(engine, blocks, true) ?? true)
  }

  /// Ignores `nil` (a second tap on the selected button) so direction stays exclusive.
  private var directionBinding: Binding<Direction?> {
    let flipped = interactor.bind(id, default: false, getter: { engine, block in
      try engine.block.getTextOnPathFlipped(block)
    }, setter: { engine, blocks, value, completion in
      try blocks.forEach { try engine.block.setTextOnPathFlipped($0, flipped: value) }
      return try (completion?(engine, blocks, true) ?? true)
    })
    return Binding(
      get: { flipped.wrappedValue ? .reversed : .forward },
      set: { newValue in
        guard let newValue else { return }
        flipped.wrappedValue = (newValue == .reversed)
      },
    )
  }

  // MARK: - Body

  var body: some View {
    if interactor.hasTextArtwork(id) {
      pathPropertiesList
    } else {
      curvePicker
    }
  }

  private var curvePicker: some View {
    let selection = interactor.bind(id, getter: Self.selectionGetter, setter: Self.selectionSetter)

    return EffectOptions(
      selection: selection,
      item: { asset, sheetBinding in
        TextOnPathItem(
          asset: asset,
          selection: selection,
          sheetState: sheetBinding,
        )
      },
      identifier: { $0.result.id },
      sources: [.init(id: Self.sourceID)],
      sheetState: $sheetState,
      properties: { asset in
        pathProperties(for: asset)
      },
    )
    .onChange(of: selection.wrappedValue?.identifier) { (_: String?) in
      if case let .properties(asset) = sheetState {
        sheetState = .selection
        interactor.sheet.commit { model in
          model.style = asset.previousStyle
        }
      }
    }
  }

  private func pathProperties(for asset: AssetProperties) -> some View {
    pathPropertiesList
      .navigationTitle(asset.title)
      .toolbar {
        ToolbarItem(placement: .navigationBarLeading) {
          Button {
            Task {
              sheetState = .selection
              interactor.sheet.commit { model in
                model.style = asset.previousStyle
              }
            }
          } label: {
            NavigationLabel(asset.backTitle, direction: .backward)
          }
        }
      }
  }

  private var pathPropertiesList: some View {
    List {
      if !interactor.hasTextDesign(id) {
        alignmentRow
      }
      pathPositionRow
      directionRow
      offsetSection
    }
  }

  /// The `auto` icon reflects the direction the engine resolves for the block's script.
  private var alignmentRow: some View {
    HStack {
      Text(.imgly.localized("ly_img_editor_sheet_text_on_path_label_alignment"))
      Spacer()
      let alignment: Binding<HorizontalAlignment?> = interactor.bind(id, property: .key(.textHorizontalAlignment))
      let effectiveAlignment: HorizontalAlignment? = id.flatMap { blockID in
        interactor.get(blockID) { engine, block in
          HorizontalAlignment(try engine.block.getTextEffectiveHorizontalAlignment(block))
        }
      }
      HStack(spacing: 16) {
        PropertyButton(property: .left, selection: alignment)
        PropertyButton(property: .center, selection: alignment)
        PropertyButton(property: .right, selection: alignment)
        // A path holds one line, so Justify draws like Auto; the button stays to match the Format sheet row.
        PropertyButton(property: .justify, selection: alignment)
          .disabled(true)
        GenericPropertyButton(property: HorizontalAlignment.auto, selection: alignment) {
          Label {
            Text(HorizontalAlignment.auto.localizedStringResource)
          } icon: {
            Image(
              HorizontalAlignment.auto.autoImageName(
                forEffectiveAlignment: alignment.wrappedValue == .auto ? effectiveAlignment : nil,
              ),
              bundle: .module,
            )
          }
          .symbolRenderingMode(.monochrome)
        }
      }
      .labelStyle(.iconOnly)
      .buttonStyle(.borderless)
    }
  }

  private var pathPositionRow: some View {
    HStack {
      Text(.imgly.localized("ly_img_editor_sheet_text_on_path_label_path_position"))
      Spacer()
      HStack(spacing: 16) {
        let position: Binding<VerticalAlignment?> = interactor.bind(id, property: .key(.textVerticalAlignment))
        PropertyButton(property: .top, selection: position)
        PropertyButton(property: .center, selection: position)
        PropertyButton(property: .bottom, selection: position)
      }
      .labelStyle(.iconOnly)
      .buttonStyle(.borderless)
    }
  }

  private var directionRow: some View {
    HStack {
      Text(.imgly.localized("ly_img_editor_sheet_text_on_path_label_direction"))
      Spacer()
      HStack(spacing: 16) {
        PropertyButton(property: Direction.forward, selection: directionBinding)
        PropertyButton(property: Direction.reversed, selection: directionBinding)
      }
      .labelStyle(.iconOnly)
      .buttonStyle(.borderless)
    }
  }

  private var offsetSection: some View {
    Section {
      // The offset is a proportion of the path length.
      PropertySlider<Float>(
        .imgly.localized("ly_img_editor_sheet_text_on_path_label_offset"),
        in: -1 ... 1,
        property: .key(.textPathOffset),
        detents: [0],
      )
    } header: {
      Text(.imgly.localized("ly_img_editor_sheet_text_on_path_label_offset"))
    }
  }
}

// MARK: - Direction

private enum Direction: String, Labelable {
  case forward
  case reversed

  var localizationValue: String.LocalizationValue {
    switch self {
    case .forward: "ly_img_editor_sheet_text_on_path_direction_option_forward"
    case .reversed: "ly_img_editor_sheet_text_on_path_direction_option_reversed"
    }
  }

  var imageName: String? {
    switch self {
    case .forward: "arrow.clockwise"
    case .reversed: "arrow.counterclockwise"
    }
  }
}
