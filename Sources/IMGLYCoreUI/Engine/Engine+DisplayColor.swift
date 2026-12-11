import CoreGraphics
import IMGLYEngine

@_spi(Internal) public extension Engine {
  /// The sRGB color that the canvas draws a swatch color with.
  ///
  /// `IMGLYEngine.Color.cgColor` gives a CMYK color in `CGColorSpace.genericCMYK` and a Gray color in
  /// `CGColorSpace.genericGrayGamma2_2`. Neither is the profile the canvas converts with. So a CMYK or a Gray color
  /// converts through the engine, and every other color is returned as it is. While the profile loads, or after it
  /// failed to load, the canvas draws CMYK by a formula and Gray as its sRGB gray, so the swatch does too.
  /// Draw the result only: a binding that writes back must keep the CMYK or Gray color.
  func displayColor(_ color: CGColor) -> CGColor {
    guard let (engineColor, fallback) = Self.profileColor(color) else {
      return color
    }
    let converted: IMGLYEngine.Color
    do {
      converted = try editor.convertColorToColorSpace(color: engineColor, colorSpace: .sRGB)
    } catch let error as EngineError where Self.profileErrorCodes.contains(error.code) {
      converted = fallback
    } catch {
      // A swatch has no way to report an error, so it keeps the color it had before the conversion.
      return color
    }
    return converted.cgColor ?? color
  }

  /// The engine color of a CMYK or Gray `CGColor`, and the sRGB color the canvas draws while its profile loads.
  private static func profileColor(_ color: CGColor) -> (IMGLYEngine.Color, IMGLYEngine.Color)? {
    guard let name = color.colorSpace?.name, let components = color.components?.map(Float.init) else {
      return nil
    }
    // `IMGLYEngine.Color.cgColor` passes the CMYK tint as the alpha component, and gives a Gray color tinted.
    if name == CGColorSpace.genericCMYK, components.count == 5 {
      let (c, m, y, k, tint) = (components[0], components[1], components[2], components[3], components[4])
      // `naiveCMYKToSRGB` in the engine's ColorManagementService.
      let ink = { (component: Float) in min(max(component, 0), 1) * min(max(tint, 0), 1) }
      let key = 1 - ink(k)
      return (.cmyk(c: c, m: m, y: y, k: k, tint: tint),
              .rgba(r: (1 - ink(c)) * key, g: (1 - ink(m)) * key, b: (1 - ink(y)) * key, a: 1))
    }
    if name == CGColorSpace.genericGrayGamma2_2, components.count == 2, components[1] == 1 {
      let gray = min(max(components[0], 0), 1)
      return (.gray(gray: gray), .rgba(r: gray, g: gray, b: gray, a: 1))
    }
    return nil
  }

  /// The codes of a conversion that fails only because the CMYK or Gray profile is loading or failed to load.
  private static let profileErrorCodes: Set<String> = [
    EngineErrorCode.colorProfileNotLoaded.rawValue,
    EngineErrorCode.colorProfileMissing.rawValue,
  ]
}
