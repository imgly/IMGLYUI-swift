import Foundation

/// Decides which measured bottom inset the canvas zoom may follow.
///
/// SwiftUI reports one composite safe area per frame while a layout moves, and some of those frames describe no
/// settled layout: the keyboard reaches the measurement before the notification announces it and before the edit
/// mode changes, so a frame can carry both the keyboard and the bars it replaces. Fitting the page into one of
/// those puts the camera where nothing leaves it.
///
/// Android composes the same inset from heights its view model owns (`max(bottomSheetHeight,
/// bottomStaticContentHeight)` in `EditorUiViewModel`), so an impossible combination cannot arise there. iOS reads
/// the composite where it has to: only the measurement follows the bottom panel's animation frame by frame. While
/// the keyboard is up it composes the inset the same way Android does, because there the measurement reports the
/// bar the toolbar replaces on the way in, and omits the toolbar altogether on a first entry.
enum CanvasZoomInset {
  /// The share of the canvas a sheet may claim of the zoom inset.
  static let maxSheetCanvasShare: CGFloat = 0.7

  /// The inset to zoom against.
  ///
  /// - Parameters:
  ///   - measured: The bottom safe area the canvas just reported, in points.
  ///   - isTextMode: Whether the editor is in text mode.
  ///   - keyboard: The height the keyboard notification last reported, in points, or zero while it is down.
  ///   - chrome: What the bars, the panel and the device's own safe area occupy, in points.
  ///   - keyboardChrome: What the keyboard, the toolbar above it and the zoom padding occupy, in points. The
  ///     keyboard hides the device's own safe area, so that is not in it. Holds a height only while the keyboard
  ///     is up, so read it only where `keyboard` is above zero.
  ///   - isSheetPresented: Whether a sheet covers the canvas. Its height is not in `chrome`.
  ///   - isSheetClosing: Whether a sheet has just gone and the canvas has not been measured since.
  /// - Returns: The bottom inset, in points.
  static func resolve(
    measured: CGFloat,
    isTextMode: Bool,
    keyboard: CGFloat,
    chrome: CGFloat,
    keyboardChrome: CGFloat,
    isSheetPresented: Bool,
    isSheetClosing: Bool,
  ) -> CGFloat {
    // A sheet's height is not in `chrome`, so it does not bound the measurement while a sheet is up.
    // `zoomParameters` caps the sheet's own term instead.
    if isSheetPresented {
      return measured
    }
    // Composed rather than bounded, because the measurement is wrong in both directions: an entering frame still
    // counts the bottom bar that the toolbar replaces, and a first entry settles without the toolbar the state
    // already reports. The keyboard hides everything else the editor would reserve, so this comes first.
    if keyboard > 0, measured >= keyboard {
      return keyboardChrome
    }
    // The dismissal starts the zoom rather than waiting for it, so the canvas still measures the layout under the
    // sheet, where the panel read as minimized. The chrome already holds what is left once the sheet has gone.
    if isSheetClosing {
      return chrome
    }
    // Away from text mode the measurement is the whole story, and following it keeps the canvas with the panel
    // through its animation. Not bounded by the chrome: `isBottomPanelMinimized` flips when the animation starts,
    // so a bound built from it pins the minimize to its end state on the first frame.
    guard isTextMode else {
      return measured
    }
    // Below the keyboard that is still reported, so the keyboard is leaving and the bars have not come back.
    // Built rather than remembered: the last measurement before text mode already carries the keyboard, so there
    // is no uncontaminated one to keep, and one kept from further back goes stale.
    return max(measured, chrome)
  }
}
