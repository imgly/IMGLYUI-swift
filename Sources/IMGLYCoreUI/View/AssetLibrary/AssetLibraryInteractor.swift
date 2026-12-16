import AVFoundation
@_spi(Internal) import IMGLYCore
import IMGLYEngine
import UIKit

@_spi(Internal) public struct AssetUploadResult {
  let url: URL
  let blockType: DesignBlockType
  let blockKind: BlockKind
  let fillType: FillType?

  init(url: URL, blockType: DesignBlockType, blockKind: BlockKind, fillType: FillType? = nil) {
    self.url = url
    self.blockType = blockType
    self.blockKind = blockKind
    self.fillType = fillType
  }
}

@MainActor
@_spi(Internal) public protocol AssetLibraryInteractor: ObservableObject {
  var isAddingAsset: Bool { get }
  func findAssets(sourceID: String, query: AssetQueryData) async throws -> AssetQueryResult
  func getGroups(sourceID: String) async throws -> [String]
  func getCredits(sourceID: String) -> AssetCredits?
  func getLicense(sourceID: String) -> AssetLicense?
  func addAsset(to sourceID: String, asset: AssetDefinition) async throws -> AssetDefinition

  func uploadAsset(to sourceID: String, asset: AssetUpload) async throws -> AssetResult
  /// The image codecs registered in the engine, read now.
  func registeredImageCodecs() -> [ImageCodecDescriptor]
  func assetTapped(sourceID: String, asset: AssetResult)

  typealias AssetUpload = () throws -> AssetUploadResult
}

@_spi(Internal) public extension AssetLibraryInteractor {
  func registeredImageCodecs() -> [ImageCodecDescriptor] {
    []
  }

  func uploadImage(to sourceID: String, url: () throws -> URL) async throws -> AssetResult {
    try await uploadAsset(to: sourceID) {
      try .init(url: url(), blockType: .graphic, blockKind: .key(.image), fillType: .image)
    }
  }

  func uploadVideo(to sourceID: String, url: () throws -> URL) async throws -> AssetResult {
    try await uploadAsset(to: sourceID) {
      try .init(url: url(), blockType: .graphic, blockKind: .key(.video), fillType: .video)
    }
  }

  func uploadAudio(to sourceID: String, url: () throws -> URL) async throws -> AssetResult {
    try await uploadAsset(to: sourceID) {
      try .init(url: url(), blockType: .audio, blockKind: .key(.audio))
    }
  }

  func uploadAsset(to sourceID: String, asset: AssetUpload) async throws -> AssetResult {
    try await Self.uploadAsset(interactor: self, to: sourceID, asset: asset)
  }

  /// - Parameter engine: Reads the size of an image in a registered codec's format, such as QOI, and draws the
  /// thumbnail of it or of an SVG image, which the library tiles cannot decode. Without it, the SVG file is the
  /// thumbnail and a codec format's upload fails.
  static func uploadAsset(interactor: any AssetLibraryInteractor, engine: Engine? = nil,
                          to sourceID: String, asset: AssetUpload) async throws -> AssetResult {
    let assetResult = try asset()
    let meta = try await getMeta(
      url: assetResult.url, blockKind: assetResult.blockKind, fillType: assetResult.fillType, engine: engine,
    )

    // Use `assetID` from return value because the id could have been changed in `addAsset`/`onUpload`.
    let assetID = try await interactor.addAsset(
      to: sourceID,
      asset: .init(id: assetResult.url.absoluteString, meta: meta),
    ).id

    let result = try await interactor.findAssets(
      sourceID: sourceID,
      query: .init(query: assetID, page: 0, perPage: 10),
    )
    guard result.assets.count == 1, let asset = result.assets.first else {
      throw Error(errorDescription: "Could not retrieve uploaded asset.")
    }
    // `addAsset` above fires `engine.asset.onAssetSourceUpdated`, which the
    // editor's Interactor bridges to `.AssetSourceDidChange`, so the open
    // library re-queries this source without a manual post here.

    return asset
  }
}

private struct SendableAVMetadataItem: @unchecked Sendable {
  let value: AVMetadataItem?

  init(_ value: AVMetadataItem?) {
    self.value = value
  }
}

private func getMeta(url: URL, thumbURL: URL? = nil, blockKind: BlockKind,
                     fillType: FillType? = nil, engine: Engine?) async throws -> AssetMeta {
  switch blockKind {
  case .key(.image), .key(.video):
    guard let fillType else {
      throw Error(errorDescription: "Could not retrieve `fillType` of uploaded asset.")
    }
    let media = try await getMedia(url: url, thumbURL: thumbURL, fillType: fillType, engine: engine)
    var meta: AssetMeta = [
      .uri: url.absoluteString,
      .thumbUri: media.thumbURL.absoluteString,
      .kind: blockKind.rawValue,
      .width: String(Int(media.size.width)),
      .height: String(Int(media.size.height)),
      .blockType: DesignBlockType.graphic.rawValue,
      .fillType: fillType.rawValue,
    ]
    // An asset without a duration is added with a fixed fallback length, so an uploaded video would be truncated.
    if let duration = media.duration {
      meta[.duration] = String(duration)
    }
    return meta

  case .key(.audio):
    let asset = AVURLAsset(url: url)
    let (duration, metadata) = try await asset.load(.duration, .commonMetadata)

    var meta: AssetMeta = [
      .uri: url.absoluteString,
      .blockType: DesignBlockType.audio.rawValue,
      .kind: blockKind.rawValue,
      .duration: String(duration.seconds),
    ]

    func parse(key: AVMetadataKey) -> SendableAVMetadataItem {
      .init(AVMetadataItem.metadataItems(from: metadata, withKey: key, keySpace: AVMetadataKeySpace.common).first)
    }

    let titleItem = parse(key: .commonKeyTitle)
    let artistItem = parse(key: .commonKeyArtist)
    let artworkItem = parse(key: .commonKeyArtwork)

    async let loadTitle = titleItem.value?.load(.stringValue)
    async let loadArtist = artistItem.value?.load(.stringValue)
    async let loadArtwork = artworkItem.value?.load(.dataValue)

    let (title, artist, artwork) = try await (loadTitle, loadArtist, loadArtwork)

    if let title {
      meta[.title] = title
    }
    if let artist {
      meta[.artist] = artist
    }
    if let artwork, let image = UIImage(data: artwork) {
      let data = image.jpegData(compressionQuality: 1)
      guard let data else {
        throw Error(errorDescription: "Could not save artwork thumbnail to data.")
      }
      let thumbURL = try data.writeToUniqueCacheURL(for: .jpeg)
      meta[.thumbUri] = thumbURL.absoluteString
    }
    return meta

  default:
    throw Error(errorDescription: "Unsupported block type for upload.")
  }
}

private struct UploadedMedia {
  let size: CGSize
  let thumbURL: URL
  let duration: TimeInterval?
}

private func getMedia(url: URL, thumbURL: URL?, fillType: FillType, engine: Engine?) async throws -> UploadedMedia {
  switch fillType {
  case .image:
    let (data, _) = try await URLSession.shared.data(from: url)
    if let size = UIImage(data: data)?.size {
      return .init(size: size, thumbURL: thumbURL ?? url, duration: nil)
    }
    // `UIImage` reads neither SVG nor the formats of registered codecs, such as QOI. The size comes from the SVG
    // document or the engine, and the engine draws the thumbnail.
    var size = svgImageSize(data)
    if size == nil, let engine {
      size = try? await imageSize(of: url, engine: engine)
    }
    guard let size else {
      throw Error(errorDescription: "Unsupported image data.")
    }
    // Without a drawn thumbnail the tile shows an error, but the upload still adds the image.
    var drawn: URL?
    if thumbURL == nil, let engine {
      drawn = try? await thumbnail(of: url, size: size, engine: engine)
    }
    return .init(size: size, thumbURL: thumbURL ?? drawn ?? url, duration: nil)

  case .video:
    let asset = AVURLAsset(url: url)
    let time = try? await asset.load(.duration)
    let duration: TimeInterval? = if let time, time.isNumeric, time.seconds > 0 {
      time.seconds
    } else {
      nil
    }
    let imageGenerator = AVAssetImageGenerator(asset: asset)
    imageGenerator.appliesPreferredTrackTransform = true
    let result = try await imageGenerator.image(at: .zero)
    let image = UIImage(cgImage: result.image)
    if let thumbURL {
      return .init(size: image.size, thumbURL: thumbURL, duration: duration)
    } else {
      let data = image.jpegData(compressionQuality: 1)
      guard let data else {
        throw Error(errorDescription: "Could not save video thumbnail to data.")
      }
      let thumbURL = try data.writeToUniqueCacheURL(for: .jpeg)
      return .init(size: image.size, thumbURL: thumbURL, duration: duration)
    }

  default:
    throw Error(errorDescription: "Unsupported block type for upload.")
  }
}

/// The size of the image at `url`, read by `engine`, which also reads the formats of the registered codecs.
@MainActor
private func imageSize(of url: URL, engine: Engine) async throws -> CGSize {
  let info = try await engine.editor.unstable_getImageInfo(url: url)
  return CGSize(width: info.width, height: info.height)
}

/// A WebP preview of the image at `url`, drawn by `engine` on a hidden block of the scene, because the engine draws
/// only blocks in the scene. The block is no child of a page, so the pages keep their children. It joins the scene only
/// after its image loaded, so that an undo step taken meanwhile is unlikely to contain it.
@MainActor
private func thumbnail(of url: URL, size: CGSize, engine: Engine) async throws -> URL {
  guard let scene = try engine.scene.get() else {
    throw Error(errorDescription: "No scene to draw the thumbnail in.")
  }
  let block = try engine.block.create(.graphic)
  defer { try? engine.block.destroy(block) }
  // A block that the scope forbids to destroy would stay in the scene.
  guard try engine.block.isAllowedByScope(block, key: "lifecycle/destroy") else {
    throw Error(errorDescription: "The scene does not allow to destroy the thumbnail block.")
  }
  try engine.block.setVisible(block, visible: false)
  try engine.block.setShape(block, shape: engine.block.createShape(.rect))
  let fill = try engine.block.createFill(.image)
  try engine.block.setFill(block, fill: fill)
  try engine.block.setString(fill, property: "fill/image/imageFileURI", value: url.absoluteString)
  try engine.block.setWidth(block, value: Float(size.width))
  try engine.block.setHeight(block, value: Float(size.height))
  try await engine.block.forceLoadResources([block])
  try engine.block.appendChild(to: scene, child: block)
  return try await engine.block.exportPreview(block).writeToUniqueCacheURL(for: .webP)
}

// MARK: - PhotoRoll

@_spi(Internal) public extension AssetLibraryInteractor {
  var isPhotoRollFullLibraryAccessEnabled: Bool {
    getCredits(sourceID: PhotoRollAssetSource.id)?.photoRollAssetSourceMode == .fullLibraryAccess
  }
}
