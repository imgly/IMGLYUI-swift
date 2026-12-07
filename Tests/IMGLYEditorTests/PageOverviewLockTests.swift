@_spi(Internal) import IMGLYCore
@_spi(Internal) import IMGLYCoreUI
@_spi(Internal) @testable import IMGLYEditor
import IMGLYEngine
import XCTest

final class PageOverviewLockTests: XCTestCase {
  @MainActor
  func testThePageOverviewOffersResizeWhileNoPageIsLocked() async throws {
    let (engine, pages) = try await makeStackedScene()
    let interactor = makeInteractor(engine)

    XCTAssertTrue(interactor.isAllowed(pages[0], SheetMode.resize))
  }

  @MainActor
  func testOneLockedPageRemovesResizeFromThePageOverview() async throws {
    let (engine, pages) = try await makeStackedScene()
    let interactor = makeInteractor(engine)
    // The last page, while the first is asked for: Resize applies to all pages.
    try engine.block.setTransformLocked(pages[2], locked: true)

    XCTAssertFalse(interactor.isAllowed(pages[0], SheetMode.resize),
                   "Resize applies to all pages, and the engine refuses it.")
    XCTAssertThrowsError(try engine.block.resizeContentAware(pages, width: 200, height: 200))

    try engine.block.setTransformLocked(pages[2], locked: false)
    XCTAssertTrue(interactor.isAllowed(pages[0], SheetMode.resize))
  }

  // @requirement(reorder-pages/move-controls-availability/overview-move-blocked-by-locked-page)
  @MainActor
  func testALockedNeighbourBlocksTheMoveTowardsIt() async throws {
    let (engine, pages) = try await makeStackedScene()
    let interactor = makeInteractor(engine)
    XCTAssertTrue(interactor.canMovePage(pages[1], .moveUp))
    XCTAssertTrue(interactor.canMovePage(pages[1], .moveDown))
    XCTAssertFalse(interactor.canMovePage(pages[0], .moveUp), "The first page has no neighbour above.")
    XCTAssertFalse(interactor.canMovePage(pages[2], .moveDown), "The last page has no neighbour below.")

    try engine.block.setTransformLocked(pages[2], locked: true)

    XCTAssertFalse(interactor.canMovePage(pages[1], .moveDown), "The locked last page would be swapped with.")
    XCTAssertTrue(interactor.canMovePage(pages[1], .moveUp))
  }

  // @requirement(reorder-pages/move-controls-availability/overview-move-blocked-by-locked-page)
  @MainActor
  func testALockedPageCannotMoveEitherWay() async throws {
    let (engine, pages) = try await makeStackedScene()
    let interactor = makeInteractor(engine)

    try engine.block.setTransformLocked(pages[1], locked: true)

    XCTAssertFalse(interactor.canMovePage(pages[1], .moveUp))
    XCTAssertFalse(interactor.canMovePage(pages[1], .moveDown))
  }
}

@MainActor
private func makeInteractor(_ engine: Engine) -> Interactor {
  Interactor(
    config: .init(settings: .init(), callbacks: .init()),
    assetLibrary: DefaultAssetLibrary(),
    sheet: nil,
    engine: engine,
  )
}

@MainActor
private func makeStackedScene() async throws -> (Engine, [DesignBlockID]) {
  let engine = try await Engine(context: .offscreen(size: CGSize(width: 100, height: 100)), audioContext: .none)
  let scene = try engine.scene.create(sceneLayout: .verticalStack)
  let stack = try XCTUnwrap(engine.block.find(byType: .stack).first, "\(scene) has no stack")
  let pages = try (0 ..< 3).map { _ in
    let page = try engine.block.create(.page)
    try engine.block.setWidth(page, value: 100)
    try engine.block.setHeight(page, value: 100)
    try engine.block.appendChild(to: stack, child: page)
    return page
  }
  return (engine, pages)
}
