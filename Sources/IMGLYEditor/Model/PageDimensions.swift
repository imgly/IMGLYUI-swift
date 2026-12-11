import Foundation

struct PageDimensions {
  let designUnit: Interactor.DesignUnit
  let fontUnit: Interactor.FontUnit
  let dpi: CGFloat
  let pixelScale: CGFloat
  /// The width of each page of a spread, or `nil` when the widths differ.
  let pageWidth: CGFloat?
  /// The height of each page of a spread, or `nil` when the heights differ.
  let pageHeight: CGFloat?
}
