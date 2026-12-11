@_spi(Internal) import IMGLYCore
@_spi(Internal) import IMGLYCoreUI
import SwiftUI

@_spi(Internal) public struct FillColorIcon: View {
  @EnvironmentObject private var interactor: Interactor
  @Environment(\.imglySelection) private var id

  @_spi(Internal) public init() {}

  @_spi(Internal) public var body: some View {
    if interactor.isColorFill(id) {
      let isEnabled: Binding<Bool> = interactor.bind(id, property: .key(.fillEnabled), default: false)
      // Stack a text block's mixed run colours as stripes; gradient fills keep their blend.
      let multiColorStyle: FillColorImage.MultiColorStyle = interactor.isGradientFill(id) ? .gradient : .stripes

      FillColorImage(
        isEnabled: isEnabled.wrappedValue,
        colors: interactor.bind(
          id,
          property: .key(.fillSolidColor),
          default: [.imgly.black],
          getter: backgroundColorGetter,
        ),
        multiColorStyle: multiColorStyle,
      )
    }
  }

  let backgroundColorGetter: Interactor.PropertyGetter<[CGColor]> = { engine, id, _, _ in
    let fillType: ColorFillType = try engine.block.get(id, .fill, property: .key(.type))
    if fillType == .solid {
      let blockType = try engine.block.getType(id)
      // Text and captions colour their glyphs via run colours (not `fill/solid/color`), so read those so
      // the swatch matches what the Fill sheet writes; else the solid fill.
      if blockType == Interactor.BlockType.text.rawValue || blockType == Interactor.BlockType.caption.rawValue {
        let textColors = try engine.block.getTextColors(id).compactMap(\.cgColor)
        if !textColors.isEmpty {
          return textColors
        }
      }
      let color: CGColor = try engine.block.get(id, property: .key(.fillSolidColor))
      return [color]
    } else if fillType.isGradient {
      let colorStops: [Interactor.GradientColorStop] = try engine.block
        .get(id, .fill, property: .key(.fillGradientColors))
      return colorStops.compactMap(\.color.cgColor)
    }
    return [.imgly.black]
  }
}

struct StrokeColorIcon: View {
  /// Observed, so that a change of a selected block refreshes this view.
  @EnvironmentObject private var selectedBlockState: SelectedBlockState
  @EnvironmentObject private var interactor: Interactor
  @Environment(\.imglySelection) private var id

  var body: some View {
    if interactor.supportsStroke(id) {
      let isEnabled: Binding<Bool> = interactor.bind(id, property: .key(.strokeEnabled), default: false,
                                                     getter: Interactor.Getter.strokeDrawn())
      let colors: Binding<[CGColor]> = interactor.bind(id, property: .key(.strokeColor), default: [.imgly.black],
                                                       getter: strokeColorGetter)
      // Stack the mixed stroke colors of a text's letters as stripes; a gradient keeps its blend.
      let multiColorStyle: FillColorImage.MultiColorStyle = interactor.isGradientFill(id, .strokeFill)
        ? .gradient : .stripes

      StrokeColorImage(isEnabled: isEnabled.wrappedValue, colors: colors, multiColorStyle: multiColorStyle)
    }
  }

  /// The stop colors of a gradient that paints the stroke, otherwise the solid colors that the block draws: those of
  /// the letters of a text.
  let strokeColorGetter: Interactor.PropertyGetter<[CGColor]> = { engine, id, _, _ in
    if try engine.block.getStrokeFillType(id).isGradient {
      let colorStops: [Interactor.GradientColorStop] = try engine.block
        .get(id, .strokeFill, property: .key(.fillGradientColors))
      let colors = colorStops.compactMap(\.color.cgColor)
      if !colors.isEmpty {
        return colors
      }
    }
    return try engine.block.strokeColorsDrawn(id).compactMap(\.cgColor)
  }
}
