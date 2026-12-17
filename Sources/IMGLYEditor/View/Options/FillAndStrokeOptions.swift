@_spi(Internal) import IMGLYCore
@_spi(Internal) import IMGLYCoreUI
import SwiftUI

struct FillAndStrokeOptions: View {
  /// Observed, so that a change of a selected block refreshes this view.
  @EnvironmentObject private var selectedBlockState: SelectedBlockState
  typealias GradientColorStop = Interactor.GradientColorStop
  typealias Color = Interactor.Color

  @EnvironmentObject private var interactor: Interactor
  @Environment(\.imglySelection) private var id

  /// When `true`, the stroke section is never shown.
  var fillOnly = false

  @ViewBuilder var fillAndStrokeOptions: some View {
    // Line-origin graphics surface their colour through the stroke section, but
    // only hide the fill when stroke is actually available — otherwise the user
    // would lose every colour control in configurations without a stroke section.
    let isLineOrigin = interactor.isLineOrigin(id)
    let strokeAvailable = interactor.supportsStroke(id) && interactor.isAllowed(id, scope: .strokeChange)
    let hideFillForLine = isLineOrigin && strokeAvailable
    // The fill is a child block of each block, so it edits one block and hides for several.
    let showFill = !interactor.editsSeveralBlocks(id) && interactor.isColorFill(id) && !hideFillForLine
      && interactor.supportsFill(id)
      && interactor.isAllowed(id, scope: .fillChange)
    // Fill-only hides the stroke section, unless that would leave no colour control at all.
    let includeStroke = !fillOnly
    let showStroke = strokeAvailable && (includeStroke || !showFill)
    if showFill {
      Section {
        let fillType: Binding<ColorFillType?> = interactor
          .bind(id, .fill, property: .key(.type), getter: fillTypeGetter, setter: fillTypeSetter)
        FillColorOptions(fillType: fillType)
      } header: {
        Text(.imgly.localized("ly_img_editor_sheet_fill_stroke_label_fill"))
      }
    }
    if showStroke {
      Section {
        StrokeOptions(isEnabled: interactor.bindStrokeEnabled(id))
      } header: {
        Text(.imgly.localized("ly_img_editor_sheet_fill_stroke_label_stroke"))
      }
    }
  }

  var body: some View {
    List {
      fillAndStrokeOptions
        .labelStyle(.iconOnly)
        .buttonStyle(.borderless) // or .plain will do the job
    }
  }

  // MARK: - Getter/Setter

  // The `PropertyGetter` for retrieving the fill type.
  let fillTypeGetter: Interactor.PropertyGetter<ColorFillType> = { engine, id, propertyBlock, _ in
    let fillEnabled = try engine.block.isFillEnabled(id)
    if !fillEnabled {
      return ColorFillType.none
    }
    return try engine.block.get(id, propertyBlock, property: .key(.type))
  }

  // The `PropertySetter` for setting the fill type.
  let fillTypeSetter: Interactor
    .PropertySetter<ColorFillType> = { engine, blocks, propertyBlock, _, value, completion in
      let isNone = value == ColorFillType.none
      let fallbackValue = ColorFillType.solid

      let changed = try blocks.filter {
        let fillType: ColorFillType = try engine.block.get($0, propertyBlock, property: .key(.type))
        let enabledChanged = try engine.block.isFillEnabled($0) == isNone
        return fillType != (isNone ? fallbackValue : value) || enabledChanged
      }

      try changed.forEach {
        var colorStops: [GradientColorStop]?
        var solidColor: Color?

        let currentFillType: ColorFillType = try engine.block.get($0, propertyBlock, property: .key(.type))
        if currentFillType != (isNone ? fallbackValue : value) {
          if currentFillType.isGradient, value.isGradient {
            // A radial or conical gradient turns linear with its colors.
            colorStops = try engine.block.get($0, propertyBlock, property: .key(.fillGradientColors))
          } else if value == .gradient {
            // A text shows its run colors, not `fill/solid/color`, so the gradient starts from the first run color.
            let isText = try engine.block.getType($0) == Interactor.BlockType.text.rawValue
            let runColor = isText ? try engine.block.getTextColors($0).first?.cgColor?.rgba() : nil
            let solid = try runColor ?? engine.block.getFillSolidColor($0)
            colorStops = try engine.block.gradientStops(from: .rgba(r: solid.r, g: solid.g, b: solid.b, a: solid.a))
          } else if value == .solid, currentFillType.isGradient {
            let currentColorStops: [GradientColorStop] = try engine.block
              .get($0, propertyBlock, property: .key(.fillGradientColors))
            solidColor = currentColorStops.first?.color
          }

          try engine.block.set(
            $0,
            propertyBlock,
            property: .key(.type),
            value: isNone ? value : value,
          )
          if let fill = try engine.block.getFill($0) {
            try engine.block.setGradientFillDefaults(fill, of: $0)
          }

          if let colorStops {
            try engine.block.set($0, propertyBlock, property: .key(.fillGradientColors), value: colorStops)
          } else if let color = try solidColor?.cgColor?.rgba() {
            try engine.block.setFillSolidColor($0, r: color.r, g: color.g, b: color.b, a: color.a)
          }
        }
        try engine.block.setFillEnabled($0, enabled: !isNone)
      }
      let didChange = !changed.isEmpty
      return try (completion?(engine, blocks, didChange) ?? false) || didChange
    }
}
