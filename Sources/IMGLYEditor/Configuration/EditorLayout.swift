import SwiftUI

/// The arrangement of the canvas and the editor's panels.
///
/// The navigation bar spans the full width in every layout. New cases can be added in a minor release, so compare a
/// value with `==`, or give a `switch` over this type a `default` case.
public enum EditorLayout: Sendable {
  /// The canvas sits above the bottom panel and the dock. This is the default.
  case stacked
  /// The canvas sits on the leading side. The bottom panel and the dock form a column on the trailing side, and the
  /// timeline fills the column's height. The inspector bar replaces the dock in the column while a block is selected.
  /// In a right-to-left layout the column is on the left.
  ///
  /// The column applies on an editor that has a bottom panel, is at least 600 points wide and is at least as wide as
  /// tall, such as the video editor on an iPhone or an iPad in landscape. Otherwise the editor shows ``stacked``. A
  /// phone and an iPad in portrait always do, and so does a design or photo editor without a bottom panel. The size is
  /// the editor's own size with its bars, not the screen's. The editor checks it on every change, such as a rotation.
  ///
  /// When the system reports a hinge, such as on an open foldable with iOS 27.1 or later, the hinge decides instead of
  /// the editor's shape. A vertical hinge gives the column, which starts at the hinge. A horizontal hinge, such as on
  /// an open iPhone Duo held upright, keeps the editor ``stacked``. Without a hinge the column takes half the width.
  ///
  /// A minor release can refine where this layout applies, so read ``EditorState/layout`` for the layout that the
  /// editor shows.
  ///
  /// Built-in sheets open inside the column; see ``SheetStyle`` for the detents they support there. The asset library
  /// and custom sheets open as system sheets over the editor.
  case sideBySide
}

extension EditorLayout {
  /// The width in points from which an editor can show ``sideBySide``.
  static let minimumSideBySideWidth: CGFloat = 600

  /// Whether an editor of `size` shows the trailing column. `nil` means the size is not measured yet. Without a bottom
  /// panel the column would hold only the dock, so the editor stays stacked. `division` is the hinge that the system
  /// reports, or `nil`. A hinge taller than wide gives the column. Without a hinge, the editor needs to be at least as
  /// wide as tall.
  func isSideBySide(in size: CGSize?, hasBottomPanel: Bool, division: CGRect?) -> Bool {
    // No minimum height, so a phone in landscape splits.
    guard self == .sideBySide, hasBottomPanel, let size, size.width >= Self.minimumSideBySideWidth else { return false }
    return division.map { $0.height >= $0.width } ?? (size.width >= size.height)
  }

  /// The width of the trailing column and the canvas inset on the trailing side, in an editor of `width` points.
  /// `division` is a vertical hinge in the same coordinates as `width`, or `nil` for a column of half the width.
  /// The hinge frame is physical and the insets are directional, so in a right-to-left layout the column lies left of
  /// the hinge.
  static func column(
    width: CGFloat, division: CGRect?, layoutDirection: LayoutDirection,
  ) -> (width: CGFloat, canvasTrailingInset: CGFloat) {
    guard let division else { return (width / 2, width / 2) }
    return switch layoutDirection {
    case .rightToLeft: (max(0, division.minX), max(0, division.maxX))
    default: (max(0, width - division.maxX), max(0, width - division.minX))
    }
  }
}

extension EnvironmentValues {
  @Entry var imglyIsSideBySideLayout = false
}
