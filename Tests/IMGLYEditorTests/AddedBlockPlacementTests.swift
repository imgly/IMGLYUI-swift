@_spi(Internal) import IMGLYCore
@_spi(Internal) import IMGLYCoreUI
@_spi(Internal) @testable import IMGLYEditor
import IMGLYEngine
import XCTest

final class AddedBlockPlacementTests: XCTestCase {
  // @requirement(out-of-the-box-asset-libraries/add-shipped-asset-to-design/successive-adds-offset)
  @MainActor
  func testBlocksAddedOneAfterAnotherDoNotStack() async throws {
    let (engine, page) = try await makeScene()
    let interactor = Interactor(
      config: .init(settings: .init(), callbacks: .init()),
      assetLibrary: DefaultAssetLibrary(),
      sheet: nil,
      engine: engine,
    )

    let positions = try (0 ..< 3).map { _ in
      let block = try engine.block.create(.graphic)
      try engine.block.setWidth(block, value: 50)
      try engine.block.setHeight(block, value: 50)
      try engine.block.appendChild(to: page, child: block)
      _ = try interactor.placeAddedBlock(block)
      let x = try engine.block.getPositionX(block)
      let y = try engine.block.getPositionY(block)
      // Centered is (75, 75), and 8 % of the 200-unit page is 16.
      XCTAssertLessThanOrEqual(abs(x - 75), 16, "x \(x) is further from the center than 8 % of the page.")
      XCTAssertLessThanOrEqual(abs(y - 75), 16, "y \(y) is further from the center than 8 % of the page.")
      return SIMD2(x, y)
    }

    for (index, position) in positions.enumerated() {
      for other in positions[(index + 1)...] {
        XCTAssertNotEqual(position, other, "Two added blocks lie on top of each other.")
      }
    }
  }

  // @requirement(out-of-the-box-asset-libraries/add-shipped-asset-to-design/successive-adds-offset)
  @MainActor
  func testBlocksAddedOnAZoomedInPageDoNotStack() async throws {
    let (engine, page) = try await makeScene()
    // The page is 4 times wider than the screen, so the editor scales each added block down to a quarter.
    try engine.scene.setZoom(engine.scene.getZoom() * 4)
    let interactor = Interactor(
      config: .init(settings: .init(), callbacks: .init()),
      assetLibrary: DefaultAssetLibrary(),
      sheet: nil,
      engine: engine,
    )

    let positions = try (0 ..< 3).map { _ in
      // Larger than the shown part of the page before the scale, and smaller after it.
      let block = try engine.block.create(.graphic)
      try engine.block.setWidth(block, value: 100)
      try engine.block.setHeight(block, value: 100)
      try engine.block.appendChild(to: page, child: block)
      _ = try interactor.placeAddedBlock(block)
      return try SIMD2(engine.block.getPositionX(block), engine.block.getPositionY(block))
    }

    for (index, position) in positions.enumerated() {
      for other in positions[(index + 1)...] {
        XCTAssertNotEqual(position, other, "Two added blocks lie on top of each other.")
      }
    }
  }

  @MainActor
  func testABlockLargerThanThePageStaysCentered() async throws {
    let (engine, page) = try await makeScene()
    let interactor = Interactor(
      config: .init(settings: .init(), callbacks: .init()),
      assetLibrary: DefaultAssetLibrary(),
      sheet: nil,
      engine: engine,
    )
    let block = try engine.block.create(.graphic)
    try engine.block.setWidth(block, value: 300)
    try engine.block.setHeight(block, value: 300)
    try engine.block.appendChild(to: page, child: block)

    _ = try interactor.placeAddedBlock(block)

    XCTAssertEqual(try engine.block.getPositionX(block), -50, accuracy: 0.01)
    XCTAssertEqual(try engine.block.getPositionY(block), -50, accuracy: 0.01)
  }
}

@MainActor
private func makeScene() async throws -> (Engine, DesignBlockID) {
  let engine = try await Engine(context: .offscreen(size: CGSize(width: 400, height: 400)), audioContext: .none)
  let scene = try engine.scene.create()
  let page = try engine.block.create(.page)
  try engine.block.setWidth(page, value: 200)
  try engine.block.setHeight(page, value: 200)
  try engine.block.appendChild(to: scene, child: page)
  try await engine.scene.zoom(to: page)
  return (engine, page)
}
