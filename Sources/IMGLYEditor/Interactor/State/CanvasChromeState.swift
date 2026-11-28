import SwiftUI

/// The heights of the bars and panels that sit between the canvas and the screen edge.
struct CanvasChromeState: Equatable {
  /// The bar carrying the dock or the inspector.
  var bottomBar: CGFloat = 0
  /// The page indicator below the bottom bar.
  var pageNavigation: CGFloat = 0
  /// The bottom panel at its minimized height.
  var minimizedBottomPanel: CGFloat = 0
  /// The bottom panel at its full height.
  var fullBottomPanel: CGFloat = 0
  /// The bar above the software keyboard in text mode.
  var keyboardToolbar: CGFloat = 0
  /// The software keyboard, or zero while it is down.
  var keyboard: CGFloat = 0
  /// Whether the bottom panel is currently minimized.
  var isBottomPanelMinimized = false
  /// The bottom safe area the device reserves, the home indicator on a phone that has one.
  var deviceSafeArea: CGFloat = 0
}
