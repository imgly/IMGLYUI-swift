@_spi(Internal) import IMGLYCore
@testable import IMGLYEditor
import IMGLYEngine
import UIKit
import XCTest

final class PageThumbnailProviderTests: XCTestCase {
  @MainActor
  func testRendersTheNewestRequestFirst() async throws {
    let (engine, pages) = try await makeScene(pageCount: 3)
    let provider = PageThumbnailProvider()
    let delivered = Delivered()
    // All three requests queue before the consumer runs, because each task suspends right after it queues.
    let tasks = pages.map { page in
      Task { @MainActor in
        _ = try await provider.thumbnail(page, height: 50, scale: 1, engine: engine)
        delivered.pages.append(page)
      }
    }
    for task in tasks {
      try await task.value
    }
    XCTAssertEqual(delivered.pages, pages.reversed())
  }

  @MainActor
  func testServesARenderedPageFromTheCacheUntilInvalidated() async throws {
    let (engine, pages) = try await makeScene(pageCount: 1)
    let provider = PageThumbnailProvider()
    let page = pages[0]

    let rendered = try await provider.thumbnail(page, height: 50, scale: 1, engine: engine)
    XCTAssertTrue(provider.cachedThumbnail(page, height: 50, scale: 1, engine: engine) === rendered)
    let again = try await provider.thumbnail(page, height: 50, scale: 1, engine: engine)
    XCTAssertTrue(again === rendered)
    XCTAssertNil(
      provider.cachedThumbnail(page, height: 100, scale: 1, engine: engine),
      "A smaller image is not upscaled.",
    )

    provider.invalidate()
    XCTAssertNil(provider.cachedThumbnail(page, height: 50, scale: 1, engine: engine))
  }

  @MainActor
  func testDoesNotServeARenderAtALowerScaleFromTheCache() async throws {
    let (engine, pages) = try await makeScene(pageCount: 1)
    let provider = PageThumbnailProvider()
    let page = pages[0]

    let rendered = try await provider.thumbnail(page, height: 50, scale: 1, engine: engine)
    XCTAssertNil(provider.cachedThumbnail(page, height: 50, scale: 2, engine: engine),
                 "A 1x render is too coarse for a 2x display.")
    XCTAssertTrue(provider.cachedThumbnail(page, height: 50, scale: 1, engine: engine) === rendered)
  }

  @MainActor
  func testCancellingTheOnlyCallerThrowsCancellationError() async throws {
    let (engine, pages) = try await makeScene(pageCount: 1)
    let provider = PageThumbnailProvider()
    let task = Task { @MainActor in
      try await provider.thumbnail(pages[0], height: 50, scale: 1, engine: engine)
    }
    task.cancel()
    do {
      _ = try await task.value
      XCTFail("A cancelled request must not deliver a thumbnail.")
    } catch {
      XCTAssertTrue(error is CancellationError, "\(error)")
    }
  }

  @MainActor
  func testCancellingTheLastWaiterOfAStuckPageFreesTheOtherPages() async throws {
    let (engine, pages) = try await makeScene(pageCount: 3)
    try addImageOnEmptyBuffer(to: pages[2], engine: engine)
    let provider = PageThumbnailProvider()
    let tasks = pages.map { page in
      Task { @MainActor in
        try await provider.thumbnail(page, height: 50, scale: 1, engine: engine)
      }
    }
    // Page 2 is the newest request, so it renders first; 0.5 s is enough for its render to be in flight.
    try await Task.sleep(for: .seconds(0.5))

    let cancelled = ContinuousClock.now
    tasks[2].cancel()
    do {
      _ = try await tasks[2].value
      XCTFail("A cancelled request must not deliver a thumbnail.")
    } catch {
      XCTAssertTrue(error is CancellationError, "\(error)")
    }
    _ = try await awaitWithin(seconds: 5, Array(tasks[0 ..< 2]))
    // Without the cancelled engine render, the stuck page would hold the queue for good.
    XCTAssertLessThan(ContinuousClock.now - cancelled, .seconds(1))
  }

  @MainActor
  func testCancellingOneOfTwoWaitersKeepsTheirSharedRender() async throws {
    let (engine, pages) = try await makeScene(pageCount: 1)
    let stuckImage = try addImageOnEmptyBuffer(to: pages[0], engine: engine)
    let provider = PageThumbnailProvider()
    let first = Task { @MainActor in
      try await provider.thumbnail(pages[0], height: 50, scale: 1, engine: engine)
    }
    let second = Task { @MainActor in
      try await provider.thumbnail(pages[0], height: 50, scale: 1, engine: engine)
    }
    // 0.5 s is enough for the shared render to be in flight.
    try await Task.sleep(for: .seconds(0.5))

    first.cancel()
    do {
      _ = try await first.value
      XCTFail("A cancelled request must not deliver a thumbnail.")
    } catch {
      XCTAssertTrue(error is CancellationError, "\(error)")
    }
    // Once the content settles, the render still in flight serves the waiter that stayed.
    try engine.block.destroy(stuckImage)
    _ = try await awaitWithin(seconds: 5, [second])
  }

  @MainActor
  func testActivatingASavedHistoryWithoutUndoStepsDropsTheCache() async throws {
    let (engine, pages) = try await makeScene(pageCount: 1)
    let first = try engine.editor.getActiveHistory()
    try await commitUndoStep(engine)
    let second = engine.editor.createHistory()
    try engine.editor.setActiveHistory(second)
    try engine.block.setWidth(pages[0], value: 140)
    try await commitUndoStep(engine)
    let provider = PageThumbnailProvider()
    let observer = startObservingHistory(provider, engine)
    defer { observer.cancel() }
    let wide = try await provider.thumbnail(pages[0], height: 50, scale: 1, engine: engine)
    XCTAssertNotNil(provider.cachedThumbnail(pages[0], height: 50, scale: 1, engine: engine))

    try await runAndWait({ try engine.editor.setActiveHistory(first) }, thenWaitFor: .activated, engine)

    XCTAssertEqual(try engine.block.getWidth(pages[0]), 100, "the activation restores the saved scene")
    XCTAssertFalse(try engine.editor.canUndo() || engine.editor.canRedo(), "the saved history has no step")
    try await waitUntilUncached(pages[0], provider, engine)
    let narrow = try await provider.thumbnail(pages[0], height: 50, scale: 1, engine: engine)
    XCTAssertLessThan(narrow.size.width, wide.size.width)
  }

  @MainActor
  func testResettingTheHistoryAfterAnEditWithoutAStepDropsTheCache() async throws {
    let (engine, pages) = try await makeScene(pageCount: 1)
    let provider = PageThumbnailProvider()
    let observer = startObservingHistory(provider, engine)
    defer { observer.cancel() }
    let narrow = try await provider.thumbnail(pages[0], height: 50, scale: 1, engine: engine)
    XCTAssertNotNil(provider.cachedThumbnail(pages[0], height: 50, scale: 1, engine: engine))

    try engine.block.setWidth(pages[0], value: 140)
    try await runAndWait({ try engine.editor.resetHistory() }, thenWaitFor: .updated, engine)

    XCTAssertFalse(try engine.editor.canUndo() || engine.editor.canRedo(), "the reset leaves no step")
    try await waitUntilUncached(pages[0], provider, engine)
    let wide = try await provider.thumbnail(pages[0], height: 50, scale: 1, engine: engine)
    XCTAssertGreaterThan(wide.size.width, narrow.size.width)
  }
}

final class PageOverviewStateTests: XCTestCase {
  @MainActor
  func testUpdateRefreshesEveryPageAfterAReorderAndAnEdit() async throws {
    let (engine, pages) = try await makeScene(pageCount: 3)
    var state = try PageOverviewState(from: engine)
    let refreshBefore = Dictionary(uniqueKeysWithValues: state.pages.map { ($0.block, $0.refresh) })

    // One undo step moves the last page to the front and adds a graphic to the first page.
    let scene = try XCTUnwrap(engine.block.getParent(pages[0]))
    try engine.block.insertChild(into: scene, child: pages[2], at: 0)
    let graphic = try engine.block.create(.graphic)
    try engine.block.setShape(graphic, shape: engine.block.createShape(.rect))
    try engine.block.appendChild(to: pages[0], child: graphic)
    try engine.editor.addUndoStep()
    try state.update(from: engine)

    XCTAssertEqual(state.pages.map(\.block), [pages[2], pages[0], pages[1]])
    for page in state.pages {
      XCTAssertNotEqual(page.refresh, refreshBefore[page.block], "page \(page.block) must render again")
    }
  }
}

/// Starts the history observer. It subscribes while the test awaits its first render, before the test acts.
@MainActor
private func startObservingHistory(_ provider: PageThumbnailProvider, _ engine: Engine) -> Task<Void, Never> {
  Task { await provider.observeHistory(of: engine) {} }
}

/// Waits up to 2 s for the cache to drop the page's thumbnail.
@MainActor
private func waitUntilUncached(_ page: DesignBlockID, _ provider: PageThumbnailProvider,
                               _ engine: Engine) async throws {
  for _ in 0 ..< 100 where provider.cachedThumbnail(page, height: 50, scale: 1, engine: engine) != nil {
    try await Task.sleep(for: .milliseconds(20))
  }
  XCTAssertNil(provider.cachedThumbnail(page, height: 50, scale: 1, engine: engine), "the cache kept a stale thumbnail")
}

/// `addUndoStep` commits on the next engine update, which reports it as `.updated`.
@MainActor
private func commitUndoStep(_ engine: Engine) async throws {
  try await runAndWait({ try engine.editor.addUndoStep() }, thenWaitFor: .updated, engine)
}

/// Runs `action` and waits for the history event `kind`. It fails instead of waiting forever when the stream ends.
@MainActor
private func runAndWait(_ action: () throws -> Void, thenWaitFor kind: HistoryUpdate, _ engine: Engine) async throws {
  var events = engine.editor.onHistoryUpdatedWithKind.makeAsyncIterator()
  try action()
  while true {
    let next = await events.next()
    if try XCTUnwrap(next, "the history stream ended before \(kind)") == kind {
      return
    }
  }
}

@MainActor
private final class Delivered {
  var pages: [DesignBlockID] = []
}

@MainActor
private func makeScene(pageCount: Int) async throws -> (Engine, [DesignBlockID]) {
  // Offscreen, because the default Metal context updates only while its view draws on screen,
  // so no thumbnail would ever arrive.
  let engine = try await Engine(context: .offscreen(size: CGSize(width: 100, height: 100)), audioContext: .none)
  let scene = try engine.scene.create()
  let pages = try (0 ..< pageCount).map { _ in
    let page = try engine.block.create(.page)
    try engine.block.setWidth(page, value: 100)
    try engine.block.setHeight(page, value: 100)
    try engine.block.appendChild(to: scene, child: page)
    return page
  }
  return (engine, pages)
}

/// Adds an image whose fill reads a buffer that holds no data, so the page content stays pending forever.
@MainActor @discardableResult
private func addImageOnEmptyBuffer(to page: DesignBlockID, engine: Engine) throws -> DesignBlockID {
  let image = try engine.block.create(.graphic)
  try engine.block.setShape(image, shape: engine.block.createShape(.rect))
  let fill = try engine.block.createFill(.image)
  let emptyBuffer = engine.editor.createBuffer()
  try engine.block.setString(fill, property: "fill/image/imageFileURI", value: emptyBuffer.absoluteString)
  try engine.block.setFill(image, fill: fill)
  try engine.block.appendChild(to: page, child: image)
  return image
}

private struct TimedOut: Swift.Error {
  let seconds: Double
}

/// Awaits the tasks, and cancels them once `seconds` pass, so a stuck queue fails fast instead of
/// at the test time allowance.
@MainActor
private func awaitWithin(seconds: Double, _ tasks: [Task<UIImage, any Swift.Error>]) async throws -> [UIImage] {
  let deadline = ContinuousClock.now + .seconds(seconds)
  let timeout = Task { @MainActor in
    try await Task.sleep(until: deadline)
    tasks.forEach { $0.cancel() }
  }
  defer { timeout.cancel() }
  do {
    var images: [UIImage] = []
    for task in tasks {
      try await images.append(task.value)
    }
    return images
  } catch {
    throw ContinuousClock.now >= deadline ? TimedOut(seconds: seconds) : error
  }
}
