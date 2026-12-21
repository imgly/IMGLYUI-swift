@_spi(Internal) import IMGLYCore
@_spi(Internal) import IMGLYCoreUI
@_spi(Internal) @testable import IMGLYEditor
import IMGLYEngine
import XCTest

final class GradientCanvasHandlesTests: XCTestCase {
  @MainActor
  func testATextGradientFillShowsNoCanvasHandles() async throws {
    let (engine, page) = try await makeScene()
    let text = try engine.block.create(.text)
    try engine.block.appendChild(to: page, child: text)
    try engine.block.replaceText(text, text: "Headline")
    try engine.block.setFill(text, fill: engine.block.createFill(.linearGradient))
    try engine.block.select(text)
    let interactor = makeInteractor(engine)

    XCTAssertNil(interactor.gradientEditTarget(text, .fill))
    interactor.editGradientOnCanvas(text, .fill)

    XCTAssertNotEqual(engine.editor.getEditMode(), .handles)
  }

  @MainActor
  func testAShapeGradientFillShowsCanvasHandles() async throws {
    let (engine, page) = try await makeScene()
    let shape = try engine.block.create(.graphic)
    try engine.block.setShape(shape, shape: engine.block.createShape(.rect))
    try engine.block.appendChild(to: page, child: shape)
    let fill = try engine.block.createFill(.linearGradient)
    try engine.block.setFill(shape, fill: fill)
    try engine.block.select(shape)
    let interactor = makeInteractor(engine)

    XCTAssertEqual(interactor.gradientEditTarget(shape, .fill), fill)
    interactor.editGradientOnCanvas(shape, .fill)

    XCTAssertEqual(engine.editor.getEditMode(), .handles)
    XCTAssertEqual(engine.editor.getEditHandleTarget(), fill)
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
private func makeScene() async throws -> (Engine, DesignBlockID) {
  let engine = try await Engine(context: .offscreen(size: CGSize(width: 100, height: 100)), audioContext: .none)
  let scene = try engine.scene.create()
  let page = try engine.block.create(.page)
  try engine.block.setWidth(page, value: 100)
  try engine.block.setHeight(page, value: 100)
  try engine.block.appendChild(to: scene, child: page)
  return (engine, page)
}
