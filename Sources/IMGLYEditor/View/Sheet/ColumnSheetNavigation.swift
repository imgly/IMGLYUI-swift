@_spi(Internal) import IMGLYCoreUI
import SwiftUI

/// A page that a titled sheet in the trailing column shows in place of its content, such as the font list of Format.
///
/// The column draws the sheet inline, so a `NavigationLink` in it pushes onto the host app's navigation stack and
/// covers the editor.
struct ColumnPage {
  let title: LocalizedStringResource
  let content: AnyView
}

/// The page that a ``TitledSheet`` in the trailing column shows. `nil` shows the sheet's content.
@MainActor final class ColumnSheetNavigation: ObservableObject {
  @Published var page: ColumnPage?
}

extension EnvironmentValues {
  @Entry var imglyIsColumnSheet = false
  /// The page switch of the titled sheet in the trailing column, or `nil` outside of it.
  @Entry var imglyColumnSheetNavigation: ColumnSheetNavigation?
}

struct ColumnPageView: View {
  let page: ColumnPage
  let onBack: () -> Void

  var body: some View {
    page.content
      .navigationBarTitleDisplayMode(.inline)
      .navigationTitle(Text(page.title))
      .toolbar {
        ToolbarItem(placement: .navigationBarLeading) {
          Button(action: onBack) {
            Label {
              Text(.imgly.localized("ly_img_editor_sheet_button_back"))
            } icon: {
              if #available(iOS 26.0, *), !usesLegacyDesign {
                Image(systemName: "chevron.backward")
                  .foregroundColor(.primary)
              } else {
                Image(systemName: "chevron.backward.circle.fill")
                  .font(.title2)
                  .foregroundColor(.secondary)
              }
            }
            .symbolRenderingMode(.hierarchical)
          }
          .sheetDismissButtonStyle()
        }
      }
  }
}
