import CoreGraphics
import SwiftUI

/// A revision that grows when an engine update changes a selected block, such as each frame of a drag. Views that read
/// selected block properties observe this object, so an update of a selected block does not refresh every view that
/// observes the `Interactor`.
@MainActor final class SelectedBlockState: ObservableObject {
  /// Grows by one when an engine update changes a selected block.
  @Published private(set) var revision = 0

  func update(selectedBlockChanged: Bool) {
    if selectedBlockChanged {
      revision &+= 1
    }
  }
}

/// The screen-space box that contains the selected blocks. It has its own object, because a pan or zoom moves the box
/// without changing a block, and that must not refresh the views that observe ``SelectedBlockState``.
@MainActor final class SelectionBox: ObservableObject {
  /// The box, or `.zero` without a selection.
  @Published private(set) var rect: CGRect = .zero

  func update(_ rect: CGRect) {
    if self.rect != rect {
      self.rect = rect
    }
  }
}
