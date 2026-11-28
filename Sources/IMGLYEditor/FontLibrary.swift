import SwiftUI
@_spi(Internal) import IMGLYCoreUI
import IMGLYEngine

class FontLibrary {
  private(set) var assets: [AssetLoader.Asset] = []
  /// The typefaces of the fonts the user uploaded, shown in their own section of the font picker.
  private(set) var uploadedAssets: [AssetLoader.Asset] = []

  /// The sections of the font picker: the uploaded fonts first, when there are any.
  var sections: [[AssetLoader.Asset]] {
    uploadedAssets.isEmpty ? [assets] : [uploadedAssets, assets]
  }

  func assetFor(typefaceName: String) -> AssetLoader.Asset? {
    (uploadedAssets + assets).first { $0.result.payload?.typeface?.name == typefaceName }
  }

  private func assetFor(id: String) -> AssetLoader.Asset? {
    (uploadedAssets + assets).first { $0.id == id }
  }

  func typefaceFor(id: String) -> Typeface? {
    assetFor(id: id)?.result.payload?.typeface
  }

  @MainActor
  func loadFromAssetSource(engine: Engine, sourceID: String) async throws {
    assets = try await Self.findAssets(engine: engine, sourceID: sourceID)
  }

  @MainActor
  func loadUploads(engine: Engine) async throws {
    uploadedAssets = try await Self.findAssets(engine: engine, sourceID: TypefaceUpload.sourceID)
  }

  @MainActor
  private static func findAssets(engine: Engine, sourceID: String) async throws -> [AssetLoader.Asset] {
    try await engine.asset.findAssets(
      sourceID: sourceID,
      query: .init(query: nil, page: 0, locale: Locale.currentLanguageCode, perPage: 1000),
    ).assets.map {
      .init(sourceID: sourceID, result: $0)
    }
  }
}
