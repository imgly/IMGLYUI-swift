import IMGLYEngine
import SwiftUI
@_spi(Internal) import IMGLYCore

/// A view that displays the highlight colors of a text.
public struct TextHighlightIcon: View {
  @EnvironmentObject private var interactor: Interactor
  private let id: DesignBlockID

  /// Creates a highlight color icon for a design block. The icon shows the highlight colors of the selected characters
  /// while the text is edited, and of the whole text otherwise. Several colors show as stripes. The icon shows no color
  /// unless every character has its highlight on.
  /// - Parameter id: The id of the text or caption design block.
  public init(id: DesignBlockID) {
    self.id = id
  }

  public var body: some View {
    FillColorImage(
      isEnabled: interactor.bindTextHighlightEnabled(id).wrappedValue,
      colors: .constant(interactor.textHighlightColors(id)),
      multiColorStyle: .stripes,
    )
    .imgly.selection(id)
  }
}
