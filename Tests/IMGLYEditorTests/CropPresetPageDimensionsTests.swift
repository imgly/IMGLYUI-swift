@_spi(Internal) import IMGLYCore
@_spi(Internal) import IMGLYCoreUI
@_spi(Internal) @testable import IMGLYEditor
import IMGLYEngine
import XCTest

final class CropPresetPageDimensionsTests: XCTestCase {
  // @requirement(page-spreads/resize/template-page-dimensions)
  /// A template gives the value to each page of a spread, so a ratio preset sets the size of one page.
  @MainActor
  func testARatioPresetOnASpreadSetsTheSizeOfOnePage() async throws {
    let engine = try await Engine(context: .offscreen(size: CGSize(width: 100, height: 100)), audioContext: .none)
    let scene = try engine.scene.create()
    let spread = try engine.block.create(.page)
    try engine.block.appendChild(to: scene, child: spread)
    let pageSlices = try (0 ..< 2).map { _ in
      let pageSlice = try engine.block.create(.pageSlice)
      try engine.block.setWidth(pageSlice, value: 100)
      try engine.block.setHeight(pageSlice, value: 150)
      try engine.block.appendChild(to: spread, child: pageSlice)
      return pageSlice
    }
    // The engine lays out the spread in its update loop, so wait until the spread holds both pages.
    for _ in 0 ..< 200 where try engine.block.getWidth(spread) != 200 {
      try await Task.sleep(for: .milliseconds(10))
    }
    XCTAssertEqual(try engine.block.getWidth(spread), 200, accuracy: 0.01)
    try engine.asset.addLocalSource(sourceID: "test.crop.presets")
    try engine.asset.addAsset(to: "test.crop.presets", asset: AssetDefinition(
      id: "square",
      payload: .init(transformPreset: .fixedAspectRatio(width: 1, height: 1)),
    ))
    let query = AssetQueryData(query: nil, page: 0, perPage: 1)
    let result = try await engine.asset.findAssets(sourceID: "test.crop.presets", query: query)
    let preset = try XCTUnwrap(result.assets.first)

    try Interactor(
      config: .init(settings: .init(), callbacks: .init()),
      assetLibrary: DefaultAssetLibrary(),
      sheet: nil,
      engine: engine,
    ).applyTransformPresetSceneProperties(engine: engine, scene: scene, asset: preset, blockID: spread)

    XCTAssertEqual(try engine.block.getFloat(scene, property: "scene/pageDimensions/width"),
                   try engine.block.getWidth(pageSlices[0]), accuracy: 0.01)
    XCTAssertEqual(try engine.block.getFloat(scene, property: "scene/pageDimensions/height"),
                   try engine.block.getHeight(pageSlices[0]), accuracy: 0.01)
  }
}
