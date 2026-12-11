@_spi(Internal) import IMGLYCore
@_spi(Internal) import IMGLYCoreUI
import SwiftUI

struct TextHighlightOptionsSheet: View {
  @EnvironmentObject private var interactor: Interactor
  @Environment(\.imglySelection) private var id

  var body: some View {
    DismissableTitledSheet(.imgly.localized("ly_img_editor_sheet_text_highlight_title")) {
      List {
        ColorOptions(title: .imgly.localized("ly_img_editor_sheet_text_highlight_color_picker_title"),
                     isEnabled: interactor.bindTextHighlightEnabled(id),
                     isPartlyEnabled: interactor.isTextHighlightPartlyEnabled(id),
                     colors: interactor.bindTextHighlightColors(id),
                     addUndoStep: interactor.addUndoStep)
          .labelStyle(.iconOnly)
          .buttonStyle(.borderless)
          .accessibilityElement(children: .contain)
          .accessibilityLabel(Text(.imgly.localized("ly_img_editor_sheet_text_highlight_color_picker_title")))
      }
    }
  }
}
