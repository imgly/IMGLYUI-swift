import SwiftUI

@_spi(Internal) public struct ZoomModel {
  @_spi(Internal) public var defaultZoomLevel: Float?
  @_spi(Internal) public var defaultInsets: EdgeInsets
  @_spi(Internal) public var defaultPadding: CGFloat
  @_spi(Internal) public var padding: CGFloat
  @_spi(Internal) public var canvasHeight: CGFloat

  /// How far the camera may sit from ``defaultZoomLevel`` and still count as fitted, as a fraction of the level.
  ///
  /// The engine settles the camera after a zoom is applied, so the level read back on the same stack differs
  /// from every later read in its last significant digits. An exact comparison reads that as a manual zoom
  /// and never fits the page again for the rest of the session.
  ///
  /// A fraction rather than a fixed margin: the level a page fits at depends on the page and on the canvas, so a
  /// fixed margin is a different share of it at each fit, and at a small fit it covers a pinch the user can see.
  @_spi(Internal) public static let defaultZoomLevelTolerance: Float = 1e-3

  /// Whether two levels describe the same fit, within ``defaultZoomLevelTolerance``.
  ///
  /// - Parameters:
  ///   - lhs: One level.
  ///   - rhs: The other level.
  /// - Returns: Whether the two are the same fit.
  @_spi(Internal) public static func isSameZoomLevel(_ lhs: Float, _ rhs: Float) -> Bool {
    abs(lhs - rhs) <= defaultZoomLevelTolerance * max(abs(lhs), abs(rhs))
  }

  /// Whether the camera still sits at the level the last page fit produced.
  ///
  /// - Parameter zoomLevel: The level the engine reports now.
  /// - Returns: Whether the two are the same fit.
  @_spi(Internal) public func isAtDefaultZoomLevel(_ zoomLevel: Float) -> Bool {
    guard let defaultZoomLevel else {
      return false
    }
    return Self.isSameZoomLevel(defaultZoomLevel, zoomLevel)
  }

  @_spi(Internal) public init(defaultZoomLevel: Float? = nil,
                              defaultInsets: EdgeInsets = .init(),
                              defaultPadding: CGFloat = 0,
                              padding: CGFloat = 0,
                              canvasHeight: CGFloat = 0) {
    self.defaultZoomLevel = defaultZoomLevel
    self.defaultInsets = defaultInsets
    self.defaultPadding = defaultPadding
    self.padding = padding
    self.canvasHeight = canvasHeight
  }
}
