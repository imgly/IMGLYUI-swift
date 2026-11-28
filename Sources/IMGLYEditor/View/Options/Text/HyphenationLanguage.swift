import Foundation
@_spi(Internal) import IMGLYCoreUI

/// A language with a hyphenation dictionary, named in the user's language.
struct HyphenationLanguage: Labelable {
  /// The BCP 47 tag as the engine lists it, e.g. `"en-us"`.
  let tag: String
  let name: String

  /// The name has no key in a string table, so the lookup falls back to the name itself.
  var localizationValue: String.LocalizationValue {
    .init(name)
  }

  var imageName: String? {
    nil
  }

  /// The languages for `tags`, sorted by name. A name that two tags share gets its tag added, e.g. for `"de"` and
  /// `"de-1901"` when the system names both "German".
  static func all(tags: [String], locale: Locale = .current) -> [HyphenationLanguage] {
    let names = tags.map { locale.localizedString(forIdentifier: $0) ?? $0 }
    let repeated = Set(names.filter { name in names.count(where: { $0 == name }) > 1 })
    return zip(tags, names)
      .map { tag, name in HyphenationLanguage(tag: tag, name: repeated.contains(name) ? "\(name) (\(tag))" : name) }
      .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
  }

  /// The language whose dictionary the engine uses for `tag`: the full tag, else the tag without its trailing subtags,
  /// e.g. `"de"` for `"de-DE"`.
  static func matching(_ tag: String, in languages: [HyphenationLanguage]) -> HyphenationLanguage? {
    var candidate = tag.replacingOccurrences(of: "_", with: "-")
    while !candidate.isEmpty {
      if let match = languages.first(where: { $0.tag.caseInsensitiveCompare(candidate) == .orderedSame }) {
        return match
      }
      guard let dash = candidate.lastIndex(of: "-") else { break }
      candidate = String(candidate[..<dash])
    }
    return nil
  }

  /// The tag that turning hyphenation on writes to a block without one: the locale's language and region, else its
  /// language, else `"en-US"`.
  static func defaultTag(in languages: [HyphenationLanguage], locale: Locale = .current) -> String {
    let candidates = [locale.identifier(.bcp47), locale.language.languageCode?.identifier].compactMap(\.self)
    for candidate in candidates {
      if let match = languages.first(where: { $0.tag.caseInsensitiveCompare(candidate) == .orderedSame }) {
        return match.tag
      }
    }
    return "en-US"
  }
}
