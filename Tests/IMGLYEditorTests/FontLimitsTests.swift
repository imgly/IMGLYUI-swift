@testable import IMGLYEditor
import XCTest

final class FontLimitsTests: XCTestCase {
  func testNoLimitsKeepTheDefaultRanges() {
    XCTAssertEqual(FontLimits.fontSizeRange(isPixel: false, minFontSize: 0, maxFontSize: 0, dpi: 300), 6 ... .infinity)
    XCTAssertEqual(FontLimits.fontSizeRange(isPixel: true, minFontSize: 0, maxFontSize: 0, dpi: 300), 8 ... .infinity)
  }

  func testLimitsInPointsSetTheRange() {
    XCTAssertEqual(FontLimits.fontSizeRange(isPixel: false, minFontSize: 10, maxFontSize: 40, dpi: 300), 10 ... 40)
    XCTAssertEqual(FontLimits.fontSizeRange(isPixel: false, minFontSize: 10, maxFontSize: 0, dpi: 72), 10 ... .infinity)
    XCTAssertEqual(FontLimits.fontSizeRange(isPixel: false, minFontSize: 0, maxFontSize: 40, dpi: 72), 6 ... 40)
  }

  func testPixelUnitConvertsTheLimitsWithTheSceneDPI() {
    XCTAssertEqual(FontLimits.fontSizeRange(isPixel: true, minFontSize: 10, maxFontSize: 40, dpi: 144), 20 ... 80)
  }

  func testMaximumWinsWhenItIsSmallerThanTheMinimum() {
    XCTAssertEqual(FontLimits.fontSizeRange(isPixel: false, minFontSize: 20, maxFontSize: 12, dpi: 72), 12 ... 12)
  }

  func testEmptyAllowedListKeepsEveryItem() {
    XCTAssertEqual(FontLimits.filter(["A", "B"], allowedTypefaces: []) { $0 }, ["A", "B"])
  }

  func testAllowedListKeepsOnlyTheNamedTypefaces() {
    XCTAssertEqual(FontLimits.filter(["A", "B", nil], allowedTypefaces: ["B", "Z"]) { $0 }, ["B"])
  }

  func testNoLimitsKeepEveryPreset() {
    let range = FontLimits.fontSizeRange(isPixel: false, minFontSize: 0, maxFontSize: 0, dpi: 72)
    XCTAssertEqual(FontLimits.filterPresets([14, 18, 22], in: range) { $0 }, [14, 18, 22])
  }

  func testPresetsOutsideTheLimitsAreHidden() {
    let range = FontLimits.fontSizeRange(isPixel: false, minFontSize: 16, maxFontSize: 20, dpi: 72)
    XCTAssertEqual(FontLimits.filterPresets([14, 18, 22], in: range) { $0 }, [18])
  }

  func testPresetFilterUsesTheUnitTheControlShows() {
    // 10pt...20pt is 20px...40px at 144 dpi, so only the 22px preset fits.
    let range = FontLimits.fontSizeRange(isPixel: true, minFontSize: 10, maxFontSize: 20, dpi: 144)
    XCTAssertEqual(FontLimits.filterPresets([14, 18, 22], in: range) { $0 }, [22])
  }
}
