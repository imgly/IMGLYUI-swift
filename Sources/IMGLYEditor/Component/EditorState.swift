/// A type for the state of the editor.
@MainActor
public protocol EditorState {
  /// Indicates that the ``EditorConfiguration/Builder/onCreate(_:)`` callback did not yet complete.
  var isCreating: Bool { get }
  /// Indicates that the ``EditorConfiguration/Builder/onExport(_:)`` callback is running.
  var isExporting: Bool { get }
  /// The view mode of the editor.
  var viewMode: EditorViewMode { get }
  /// The layout that the editor shows. It can differ from ``EditorConfiguration/layout``, the layout that the app asks
  /// for: it is ``EditorLayout/stacked`` wherever ``EditorLayout/sideBySide`` does not apply, such as on a phone in
  /// portrait.
  var layout: EditorLayout { get }
}

public extension EditorState {
  /// ``EditorLayout/stacked`` for a conforming type that does not implement ``EditorState/layout``. The states that the
  /// editor passes to components report the layout that it shows.
  var layout: EditorLayout {
    .stacked
  }
}

/// The view mode of the editor.
public enum EditorViewMode {
  /// Editing mode of the editor.
  /// - Note: Best used in all editor solutions.
  case edit
  /// Preview mode of the editor that previews the current design.
  /// - Note: Best used with `IMGLYPhotoEditor`, `IMGLYApparelEditor`, and `IMGLYPostcardEditor`.
  case preview
  /// Pages mode of the editor that displays thumbnails of all the pages in a grid.
  /// - Note: Best used with `IMGLYDesignEditor`.
  case pages
}
