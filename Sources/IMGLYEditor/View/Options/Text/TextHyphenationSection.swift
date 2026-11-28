@_spi(Internal) import IMGLYCore
@_spi(Internal) import IMGLYCoreUI
@_spi(Internal) import IMGLYEngine
import SwiftUI

/// The Hyphenation toggle of the Format sheet and, while it is on, the Language picker.
struct TextHyphenationSection: View {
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
    Section {
      Toggle(isOn: isOn) {
        Text(.imgly.localized("ly_img_editor_sheet_format_text_label_hyphenation"))
      }
      .tint(.blue)
      if isOn.wrappedValue, !languages.isEmpty {
        MenuPicker(
          title: .imgly.localized("ly_img_editor_sheet_format_text_label_language"),
          data: languages,
          selection: language,
        )
      }
    }
  }
}
