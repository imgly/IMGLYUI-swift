import SwiftUI
@_spi(Internal) import IMGLYCoreUI

/// Opens the file picker for a TTF, OTF, WOFF or WOFF2 file and adds the font to the font picker.
struct FontUploadButton: View {
  @EnvironmentObject private var interactor: Interactor
  @State private var isImporterPresented = false

  var body: some View {
    Button {
      isImporterPresented = true
    } label: {
      Label(.imgly.localized("ly_img_editor_sheet_font_button_upload"), systemImage: "square.and.arrow.up")
    }
    .fileImporter(isPresented: $isImporterPresented, allowedContentTypes: TypefaceUpload.contentTypes) { result in
      interactor.uploadFont(result)
    }
  }
}

extension FontLibrary {
  /// The header of the uploaded fonts section of the font picker.
  static func sectionTitle(_ section: [AssetLoader.Asset]) -> LocalizedStringResource? {
    section.first?.sourceID == TypefaceUpload.sourceID
      ? .imgly.localized("ly_img_editor_sheet_font_section_uploaded")
      : nil
  }
}
