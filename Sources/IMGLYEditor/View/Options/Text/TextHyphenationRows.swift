@_spi(Internal) import IMGLYCore
@_spi(Internal) import IMGLYCoreUI
@_spi(Internal) import IMGLYEngine
import SwiftUI

/// The Hyphenation toggle of the Format sheet and the Language picker, as rows of the caller's section. The language
/// also picks the smart quotes, so the picker shows while hyphenation is off.
struct TextHyphenationRows: View {
  @EnvironmentObject private var interactor: Interactor
  @Environment(\.imglySelection) private var id

  var body: some View {
    let languages = HyphenationLanguage.all(tags: (try? interactor.engine?.editor.getHyphenationLanguages()) ?? [])
    // On is Auto. Off writes Manual, so soft hyphens in the text still break; a None block shows Off.
    let isOn: Binding<Bool> = interactor.bind(id, default: false) { engine, block in
      try engine.block.getEnum(block, property: Property.key(.textHyphens).rawValue) == "Auto"
    } setter: { engine, blocks, value, completion in
      let mode = value ? "Auto" : "Manual"
      let changed = try blocks.filter {
        try engine.block.getEnum($0, property: Property.key(.textHyphens).rawValue) != mode
      }
      try changed.forEach {
        try engine.block.setEnum($0, property: Property.key(.textHyphens).rawValue, value: mode)
        // Auto needs a language, so an empty tag gets the editor's language.
        if value, try engine.block.getString($0, property: Property.key(.textLanguageTag).rawValue).isEmpty {
          try engine.block.setString(
            $0, property: Property.key(.textLanguageTag).rawValue,
            value: HyphenationLanguage.defaultTag(in: languages),
          )
        }
      }
      let didChange = !changed.isEmpty
      return try (completion?(engine, blocks, didChange) ?? false) || didChange
    }
    let tag: Binding<String?> = interactor.bind(id, property: .key(.textLanguageTag))
    let language = Binding<HyphenationLanguage?>(
      get: { HyphenationLanguage.matching(tag.wrappedValue ?? "", in: languages) },
      set: { tag.wrappedValue = $0?.tag },
    )
    Toggle(isOn: isOn) {
      Text(.imgly.localized("ly_img_editor_sheet_format_text_label_hyphenation"))
    }
    .tint(.blue)
    if !languages.isEmpty {
      MenuPicker(
        title: .imgly.localized("ly_img_editor_sheet_format_text_label_language"),
        data: languages,
        selection: language,
      )
    }
  }
}
