import SwiftUI
@_spi(Internal) import IMGLYCore
@_spi(Internal) import IMGLYCoreUI

struct FontSheet: View {
  /// Observed, so that a change of a selected block refreshes this view.
  @EnvironmentObject private var selectedBlockState: SelectedBlockState
  @EnvironmentObject private var interactor: Interactor
  @Environment(\.imglySelection) private var id
  @Environment(\.imglyFontFamilies) private var fontFamilies
  private var fontLibrary: FontLibrary {
    interactor.fontLibrary
  }

  var sections: [[AssetLoader.Asset]] {
    let sections = if let fontFamilies {
      [fontFamilies.compactMap {
        fontLibrary.assetFor(typefaceName: $0)
      }]
    } else {
      fontLibrary.sections
    }
    let allowedTypefaces = TextFormatOptions.allowedTypefaces(interactor, id)
    return sections.map {
      FontLimits.filter($0, allowedTypefaces: allowedTypefaces) { $0.result.payload?.typeface?.name }
    }
  }

  var body: some View {
    let fontAssetID = interactor.bindFontAssetID(id, overrideScopes: [.key(.textCharacter)])

    DismissableTitledSheet(.imgly.localized("ly_img_editor_postcard_sheet_font_title")) {
      ListPicker(
        data: sections,
        selection: fontAssetID,
        sectionTitle: FontLibrary.sectionTitle,
        topRow: fontFamilies == nil && interactor.isFontUploadEnabled ? AnyView(FontUploadButton()) : nil,
      ) { asset, isSelected in
        FontLoader(fontURL: asset.result.payload?.typeface?.previewFont?.uri) { fontName in
          Label(asset.labelOrTypefaceName ?? "Unnamed Typeface", systemImage: "checkmark")
            .labelStyle(.icon(hidden: !isSelected, titleFont: .custom(fontName, size: 17)))
        } placeholder: {
          Label(asset.labelOrTypefaceName ?? "Unnamed Typeface", systemImage: "checkmark")
            .labelStyle(.icon(hidden: !isSelected, titleFont: .custom("", size: 17)))
        }
      }
    }
  }
}
