@_spi(Internal) import IMGLYCore
@testable import IMGLYEditor
import IMGLYEngine
import XCTest

final class TransitionCustomShaderPropertiesTests: XCTestCase {
  private let transition: DesignBlockID = 7
  private let colorKey = "transition/custom-shader/parameter/float/color"
  private let directionKey = "transition/custom-shader/parameter/enum/direction"

  private var payload: [AssetProperty] {
    [
      .float(property: "playback/duration", value: 1, defaultValue: 1, min: 0.1, max: 5, step: 0.1),
      .float(property: colorKey, value: 0.5, defaultValue: 0.5, min: 0, max: 1, step: 0.01),
      .enum(property: directionKey, value: "Up", defaultValue: "Up", options: ["Up", "Spin"]),
    ]
  }

  private var asset: AssetResult {
    AssetResult(id: "shader.wipe", meta: ["type": "custom-shader"], context: .init(sourceID: "ly.img.transitions"))
  }

  private var program: CustomShaderProgramDefinition {
    CustomShaderProgramDefinition(parameters: [
      .float(name: "color", label: ["en": "Strength", "de": "Stärke"], defaultValue: 0.5, minimum: 0, maximum: 1),
      .enumeration(
        name: "direction",
        options: [.init(value: "Up", label: ["en": "Rise"]), .init(value: "Spin")],
        defaultValue: "Up",
      ),
    ])
  }

  private func rows(program: CustomShaderProgramDefinition?, locale: Foundation.Locale) -> [EffectProperty] {
    TransitionPropertyDefinitions.properties(
      from: payload,
      sourceID: "ly.img.transitions",
      assetResult: asset,
      transitionBlockID: transition,
      program: program,
      locale: locale,
    )
  }

  private func row(_ key: String, in rows: [EffectProperty]) throws -> EffectProperty {
    try XCTUnwrap(rows.first { $0.property.rawValue == key })
  }

  private func optionLabels(_ row: EffectProperty) -> [String] {
    guard case let .enum(options, _) = row.value else { return [] }
    return options.map { String(localized: $0.label) }
  }

  func testParameterTakesTheProgramLabelInTheCurrentLanguage() throws {
    let color = try row(colorKey, in: rows(program: program, locale: Foundation.Locale(identifier: "de")))
    XCTAssertEqual(String(localized: color.label), "Stärke")
  }

  func testParameterFallsBackToEnglishThenToTheName() throws {
    let rows = rows(program: program, locale: Foundation.Locale(identifier: "fr"))
    XCTAssertEqual(String(localized: try row(colorKey, in: rows).label), "Strength")
    let direction = try row(directionKey, in: rows)
    XCTAssertEqual(String(localized: direction.label), "direction")
    XCTAssertEqual(optionLabels(direction), ["Rise", "Spin"])
  }

  func testParameterKeepsTheAssetContextOfThePayload() throws {
    let rows = rows(program: program, locale: Foundation.Locale(identifier: "en"))
    XCTAssertEqual(rows.map(\.property.rawValue), ["playback/duration", colorKey, directionKey])
    let color = try row(colorKey, in: rows)
    XCTAssertEqual(color.assetContext?.assetResult.id, "shader.wipe")
    XCTAssertEqual(color.id, transition)
  }

  func testParameterWithoutProgramTakesNoSuffixLabel() throws {
    let rows = rows(program: nil, locale: Foundation.Locale(identifier: "en"))
    XCTAssertEqual(String(localized: try row(colorKey, in: rows).label), "color")
    let direction = try row(directionKey, in: rows)
    XCTAssertEqual(String(localized: direction.label), "direction")
    XCTAssertEqual(optionLabels(direction), ["Up", "Spin"])
  }
}
