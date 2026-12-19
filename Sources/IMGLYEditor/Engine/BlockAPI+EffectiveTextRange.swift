import IMGLYEngine

@MainActor
extension BlockAPI {
  /// The text selection when characters are highlighted, otherwise the whole
  /// text.
  func effectiveTextRange(_ id: DesignBlockID) throws -> Range<String.Index> {
    if let cursor = try textCursorRange(of: id), cursor.lowerBound != cursor.upperBound {
      return cursor
    }
    let text = try getString(id, property: "text/text")
    return text.startIndex ..< text.endIndex
  }

  /// The block and the text range that a text style call such as `toggleBoldFont` reads and writes. A caption uses
  /// its whole text, so the engine syncs the change to every caption. A linked text block with no highlighted
  /// characters uses the whole text of its first linked block, so the change reaches every linked block. A later
  /// linked block shows only its part of the text, so its own whole range misses the other blocks.
  func textStyleTarget(_ id: DesignBlockID) throws -> (block: DesignBlockID, range: Range<String.Index>?) {
    if try getType(id) == DesignBlockType.caption.rawValue {
      return (id, nil)
    }
    let cursor = try textCursorRange(of: id)
    if cursor?.isEmpty ?? true, try isInTextChain(id), let first = try getLinkedTextBlocks(id).first {
      return (first, nil)
    }
    return try (id, effectiveTextRange(id))
  }

  /// The colors of the text that ``textStyleTarget(_:)`` names. On a linked text block with no highlighted characters,
  /// these are the colors of the whole linked text.
  func textColors(_ id: DesignBlockID) throws -> [Color] {
    let (target, range) = try textStyleTarget(id)
    return try getTextColors(target, in: range)
  }

  /// The list style shared across the paragraphs at the text cursor/selection, or `nil` when they
  /// use mixed styles. Empty text resolves to `.none`.
  func resolveTextListStyle(_ id: DesignBlockID) throws -> ListStyle? {
    let cursorRange = try textCursorRange(of: id)
    let indices = try getTextParagraphIndices(id, in: cursorRange)
    guard !indices.isEmpty else { return .none }
    let styles = try indices.map { try getTextListStyle(id, paragraphIndex: $0) }
    guard let first = styles.first else { return .none }
    return styles.dropFirst().allSatisfy { $0 == first } ? first : nil
  }

  /// The id of the typeface font shared across the text that ``textStyleTarget(_:)`` names — the
  /// font matching the uniform style and weight of the whole range — or `nil`
  /// when the range mixes multiple styles or weights or has no resolvable typeface.
  func resolveTextFontID(_ id: DesignBlockID) throws -> String? {
    let (target, range) = try textStyleTarget(id)
    guard let styles = try? getTextFontStyles(target, in: range),
          let weights = try? getTextFontWeights(target, in: range),
          let typeface = try? getTypeface(target) else {
      return nil
    }
    guard let style = styles.first, let weight = weights.first,
          styles.dropFirst().allSatisfy({ $0 == style }),
          weights.dropFirst().allSatisfy({ $0 == weight }) else {
      return nil
    }
    return typeface.fonts.first { $0.style == style && $0.weight == weight }?.id
  }

  /// The text cursor range when it counts in the text of `id`, otherwise `nil`. A linked text block counts the range in
  /// the first selected linked block. A view can still pass the block that was selected before a tap moved the cursor
  /// to another linked block, and the range can then end past the text of that block.
  func textCursorRange(of id: DesignBlockID) throws -> Range<String.Index>? {
    guard let cursor = try getTextCursorRange() else { return nil }
    guard try isText(id) else { return cursor }
    return try getLinkedTextBlocks(id).first(where: { try isSelected($0) }) == id ? cursor : nil
  }

  /// Whether the block is a text block that shares its text with other text blocks in a text chain.
  func isInTextChain(_ id: DesignBlockID) throws -> Bool {
    try isText(id) && getLinkedTextBlocks(id).count > 1
  }

  /// Whether the text of the block continues in a next text block of its text chain.
  func hasNextTextBlock(_ id: DesignBlockID) throws -> Bool {
    try isText(id) && getLinkedTextBlocks(id).last != id
  }

  private func isText(_ id: DesignBlockID) throws -> Bool {
    try isValid(id) && getType(id) == DesignBlockType.text.rawValue
  }
}
