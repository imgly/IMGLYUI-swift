@_spi(Internal) import IMGLYCore
@_spi(Internal) import IMGLYCoreUI
import IMGLYEngine
import SwiftUI

/// The stroke controls read what a block draws and write through `BlockAPI.writeStroke`, so a text or caption shows
/// and changes the stroke of its letters.
extension Interactor {
  /// The stroke toggle of the edited blocks: on only while every block draws a stroke on every letter.
  func bindStrokeEnabled(_ id: BlockID?) -> Binding<Bool> {
    bind(id, property: .key(.strokeEnabled), default: false) { engine, id, _, property in
      try !self.isMixed(id, property: property) && engine.block.isStrokeDrawn(id)
    } setter: { engine, blocks, _, _, value, completion in
      let didChange = try engine.block.writeStroke(blocks, enabled: value)
      return try (completion?(engine, blocks, didChange) ?? false) || didChange
    }
  }

  /// The solid stroke colors of the edited blocks: the colors that the letters of a text draw, or the colors of every
  /// block while they differ, so several colors show a multi-color swatch. A pick also turns the stroke on.
  func bindStrokeColors(_ id: BlockID?) -> Binding<[CGColor]> {
    bind(id, property: .key(.strokeColor), default: [.imgly.black]) { engine, id, _, property in
      var colors: [IMGLYEngine.Color] = []
      let blocks = self.isMixed(id, property: property) ? self.blocks(for: id) : [id]
      for block in blocks {
        for color in try engine.block.strokeColorsDrawn(block) where !colors.contains(color) {
          colors.append(color)
        }
      }
      return colors.compactMap(\.cgColor)
    } setter: { engine, blocks, _, _, value, completion in
      guard let first = value.first, let color = IMGLYEngine.Color(cgColor: first) else { return false }
      let didChange = try engine.block.writeStroke(blocks, color: color)
      return try (completion?(engine, blocks, didChange) ?? false) || didChange
    } completion: { engine, blocks, didChange in
      try engine.block.writeStroke(blocks, enabled: true) || didChange
    }
  }

  /// Whether the stroke controls of `id` edit its selected letters, as they do for a text in text edit mode. A letter
  /// has a solid stroke color only, and a stroke fill paints the whole text, so the controls then offer no stroke fill.
  func editsSelectedLetters(_ id: BlockID?) -> Bool {
    guard editMode == .text, let id, let engine else { return false }
    return (try? engine.block.getType(id)) == BlockType.text.rawValue
  }
}

extension Interactor.Getter {
  /// Reads whether a block draws its stroke. A text or caption draws it only while every letter does.
  static func strokeDrawn() -> Interactor.PropertyGetter<Bool> {
    { engine, block, _, _ in try engine.block.isStrokeDrawn(block) }
  }

  /// Reads the stroke width that a block shows. A text or caption shows the width of its first letter.
  static func strokeWidth() -> Interactor.PropertyGetter<Float> {
    { engine, block, _, _ in try engine.block.strokeWidthShown(block) }
  }
}

extension Interactor.Setter {
  /// Writes the stroke width through `BlockAPI.writeStroke`, so a text or caption sets the width of its letters.
  static func strokeWidth() -> Interactor.PropertySetter<Float> {
    { engine, blocks, _, _, value, completion in
      let didChange = try engine.block.writeStroke(blocks, width: value)
      return try (completion?(engine, blocks, didChange) ?? false) || didChange
    }
  }
}
