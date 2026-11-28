import SwiftUI

/// Ends the content at the safe area on the edge where the system shows a vertical toolbar, such as the closed
/// iPhone Duo's status strip. A scroll view otherwise draws under that inset, where the toolbar's buttons cover it.
@_spi(Internal) public struct EndsAtVerticalToolbar: ViewModifier {
  @_spi(Internal) public init() {}

  @_spi(Internal) public func body(content: Content) -> some View {
    // `toolbarVerticalEdge` exists from the iOS 27.1 SDK on. Xcode 27.0 has the same compiler without it, so the gate
    // is the SwiftUI module version.
    #if canImport(SwiftUI, _version: 8.0.85)
      if #available(iOS 27.1, *) {
        content.modifier(VerticalToolbarInset())
      } else {
        content
      }
    #else
      content
    #endif
  }
}

// iOS 27.1 SDK only, for the reason in `EndsAtVerticalToolbar`.
#if canImport(SwiftUI, _version: 8.0.85)
  @available(iOS 27.1, *)
  private struct VerticalToolbarInset: ViewModifier {
    @Environment(\.toolbarVerticalEdge) private var toolbarVerticalEdge
    /// In points.
    private let gap: CGFloat = 1

    func body(content: Content) -> some View {
      content
        // A scroll view that touches a safe area draws under it, so the content ends one point before it. A padding
        // of zero instead of a branch, so the content keeps its state when the toolbar changes its edge.
        .padding(.leading, toolbarVerticalEdge == .leading ? gap : 0)
        .padding(.trailing, toolbarVerticalEdge == .trailing ? gap : 0)
    }
  }
#endif
