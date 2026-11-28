import Foundation
import IMGLYEngine
import UniformTypeIdentifiers

/// Turns uploaded font files into typeface assets. Faces of one family share one asset, so the font picker
/// shows the family once.
enum TypefaceUpload {
  static let sourceID = "ly.img.typeface.upload"
  static let mimeTypes = ["font/ttf", "font/otf", "font/woff", "font/woff2"]
  static let contentTypes: [UTType] = ["ttf", "otf", "woff", "woff2"].compactMap {
    UTType(filenameExtension: $0)
  }

  static func assetID(family: String) -> String {
    "typeface-upload/\(family)"
  }

  /// Adds `font` to the faces of its family. A face with the same subfamily is replaced.
  static func merge(_ font: Font, into fonts: [Font]) -> [Font] {
    fonts.filter { $0.subFamily != font.subFamily } + [font]
  }

  /// The typeface asset of `family` with the given faces.
  static func asset(family: String, fonts: [Font], uploaded: AssetDefinition) -> AssetDefinition {
    var meta = uploaded.meta ?? [:]
    meta["thumbUri"] = nil
    meta["previewUri"] = nil
    return AssetDefinition(
      id: assetID(family: family),
      groups: uploaded.groups,
      meta: meta,
      payload: .init(typeface: .init(name: family, fonts: fonts)),
      label: ["en": family],
    )
  }
}
