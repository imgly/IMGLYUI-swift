import Foundation
@_spi(Internal) import IMGLYCore
import IMGLYEngine

extension Interactor {
  /// Whether the font picker offers to upload a font file.
  var isFontUploadEnabled: Bool {
    engine?.asset.findAllSources().contains(TypefaceUpload.sourceID) ?? false
  }

  /// Adds the upload source when the editor lists typefaces and the host has not added it.
  func setUpFontUploads(_ engine: Engine) async throws {
    let sources = engine.asset.findAllSources()
    guard sources.contains("ly.img.typeface") else { return }
    if !sources.contains(TypefaceUpload.sourceID) {
      try engine.asset.addLocalSource(sourceID: TypefaceUpload.sourceID, supportedMimeTypes: TypefaceUpload.mimeTypes)
    }
    try await fontLibrary.loadUploads(engine: engine)
  }

  /// Uploads the font file the user picked and adds it as a face of its family.
  func uploadFont(_ result: Result<URL, Swift.Error>) {
    do {
      try addUploadedFont(copyOfPickedFile(result.get()))
    } catch {
      handleError(error)
    }
  }

  /// Adds the font file after the uploads before it have finished.
  @discardableResult
  func addUploadedFont(_ fileURL: URL) -> Task<Void, Never> {
    let previous = fontUploadTask
    let task = Task {
      await previous?.value
      do {
        try await registerFont(fileURL)
      } catch {
        handleError(error)
      }
    }
    fontUploadTask = task
    return task
  }

  private func copyOfPickedFile(_ securityScopedURL: URL) throws -> URL {
    guard securityScopedURL.startAccessingSecurityScopedResource() else {
      throw Error(errorDescription: "Could not access security scoped resource.")
    }
    defer { securityScopedURL.stopAccessingSecurityScopedResource() }
    let url = try FileManager.default.getUniqueCacheURL().appendingPathExtension(securityScopedURL.pathExtension)
    try FileManager.default.copyItem(at: securityScopedURL, to: url)
    return url
  }

  private func registerFont(_ fileURL: URL) async throws {
    guard let engine else {
      throw Error(errorDescription: "Engine unavailable.")
    }
    let sourceID = TypefaceUpload.sourceID
    // The host's upload hook decides where the file stays, so the asset keeps the URI the hook returns.
    let uploaded = try await config.callbacks.onUpload(
      engine,
      sourceID,
      .init(id: fileURL.absoluteString, meta: ["uri": fileURL.absoluteString]),
    )
    guard let uri = uploaded.meta?["uri"] ?? uploaded.payload?.sourceSet?.first?.uri.absoluteString,
          let url = URL(string: uri) else {
      throw Error(errorDescription: "The uploaded font has no URI.")
    }
    let info = try await engine.editor.getFontInfo(fontFileURI: uri)
    let font = Font(uri: url, subFamily: info.subFamily, weight: info.fontWeight, style: info.style)
    let id = TypefaceUpload.assetID(family: info.family)
    let existing = try await engine.asset.fetchAsset(sourceID: sourceID, assetID: id)
    let fonts = TypefaceUpload.merge(font, into: existing?.payload?.typeface?.fonts ?? [])
    let asset = TypefaceUpload.asset(family: info.family, fonts: fonts, uploaded: uploaded)
    // A source keeps one asset per id, so the family asset is replaced with the merged one.
    if existing != nil {
      try engine.asset.removeAsset(from: sourceID, assetID: id)
    }
    try engine.asset.addAsset(to: sourceID, asset: asset)
    try await fontLibrary.loadUploads(engine: engine)
    objectWillChange.send()
  }
}
