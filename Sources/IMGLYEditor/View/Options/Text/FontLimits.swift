import Foundation

/// The decisions that the `text/minFontSize` and `text/maxFontSize` settings and a block's allowed typefaces make for
/// the text inspector.
enum FontLimits {
  /// The range of the font size control, in the scene's font unit.
  /// - Parameters:
  ///   - isPixel: Whether the scene's font unit is pixels.
  ///   - minFontSize: The `text/minFontSize` setting in points. 0 means no limit, so the default minimum stays.
  ///   - maxFontSize: The `text/maxFontSize` setting in points. 0 means no limit, so the range stays open.
  ///   - dpi: The scene's DPI, which converts points to pixels.
  /// - Returns: The range. When the maximum is smaller than the minimum, the maximum wins, as in the engine.
  static func fontSizeRange(isPixel: Bool, minFontSize: Float, maxFontSize: Float, dpi: Float) -> ClosedRange<Float> {
    // The engine has no default maximum font size, so the range is open and a typed size is not cut.
    let toUnit: Float = isPixel ? dpi / 72 : 1
    let upper: Float = maxFontSize > 0 ? maxFontSize * toUnit : .infinity
    let lower: Float = minFontSize > 0 ? minFontSize * toUnit : (isPixel ? 8 : 6)
    return min(lower, upper) ... upper
  }

  /// Keeps the presets whose size lies in `range`, the range of
  /// ``fontSizeRange(isPixel:minFontSize:maxFontSize:dpi:)``.
  static func filterPresets<T>(_ presets: [T], in range: ClosedRange<Float>, size: (T) -> Float) -> [T] {
    presets.filter { range.contains(size($0)) }
  }

  /// Keeps the items whose typeface name is in `allowedTypefaces`. An empty list allows every typeface.
  static func filter<T>(_ items: [T], allowedTypefaces: [String], typefaceName: (T) -> String?) -> [T] {
    guard !allowedTypefaces.isEmpty else { return items }
    return items.filter { item in typefaceName(item).map(allowedTypefaces.contains) ?? false }
  }
}
