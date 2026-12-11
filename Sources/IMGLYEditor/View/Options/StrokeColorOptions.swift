@_spi(Internal) import IMGLYCore
@_spi(Internal) import IMGLYCoreUI
import SwiftUI

struct StrokeColorOptions: View {
  /// Observed, so that a change of a selected block refreshes this view.
  @EnvironmentObject private var selectedBlockState: SelectedBlockState
  @EnvironmentObject private var interactor: Interactor
  @Environment(\.imglySelection) private var id

  var body: some View {
    if interactor.supportsStroke(id) {
      let strokeType: Binding<ColorFillType?> = interactor.bind(
        id,
        default: nil,
        getter: { engine, id in try engine.block.getStrokeFillType(id) },
        setter: strokeTypeSetter,
      )
      // Captions and lines take no stroke fill, so they keep the solid color row alone.
      // A gradient stroke is a child block of each block, so several blocks keep the solid color row alone.
      let offersStrokeFill = !interactor.editsSeveralBlocks(id) && !interactor.editsSelectedLetters(id)
      if offersStrokeFill, interactor.canPaintStrokeWithFill(id) {
        MenuPicker<[ColorFillType]>(
          title: .imgly.localized("ly_img_editor_sheet_fill_stroke_label_type"),
          data: ColorFillType.offered,
          selection: strokeType,
        )
        .accessibilityLabel("Stroke Type")
      }
      if offersStrokeFill, strokeType.wrappedValue?.isGradient == true {
        GradientOptions(propertyBlock: .strokeFill)
        // The gradient paints the whole text, and a solid color strokes the selected letters over it.
        if interactor.editMode == .text {
          colorRow
        }
      } else {
        colorRow
      }
    }
  }

  private var colorRow: some View {
    ColorOptions(title: .imgly.localized("ly_img_editor_sheet_fill_stroke_color_picker_title_stroke"),
                 isEnabled: interactor.bindStrokeEnabled(id),
                 colors: interactor.bindStrokeColors(id),
                 addUndoStep: interactor.addUndoStep,
                 style: .stroke)
      .accessibilityElement(children: .contain)
      .accessibilityLabel(Text(.imgly.localized("ly_img_editor_sheet_fill_stroke_color_picker_title_stroke")))
  }

  private let strokeTypeSetter: Interactor.RawSetter<ColorFillType?> = { engine, blocks, value, completion in
    guard let value else { return false }
    let changed = try blocks.filter { try engine.block.setStrokeFillType($0, value) }
    let didChange = !changed.isEmpty
    return try (completion?(engine, blocks, didChange) ?? false) || didChange
  }
}
