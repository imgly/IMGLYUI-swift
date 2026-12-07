import Foundation

enum ZoomEvent {
  case canvasGeometryChanged
  case pageChanged
  /// The page overview closed, so the camera may still point at the slot of a page deleted there.
  case pageOverviewClosed
  case sheetGeometryChanged
  case textCursorChanged(CGPoint?)
  case sheetClosed
  case pageSizeChanged

  /// Whether a sheet has just gone, so the canvas has not reported a layout without it yet.
  var isSheetClosed: Bool {
    if case .sheetClosed = self {
      return true
    }
    return false
  }
}
