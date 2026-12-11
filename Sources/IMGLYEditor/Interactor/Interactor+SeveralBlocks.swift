@_spi(Internal) import IMGLYCore
@_spi(Internal) import IMGLYCoreUI
import IMGLYEngine

/// The editor reacts to a selection of several blocks that the engine reports, for example from an API call. The
/// sheets edit the first of them, the lead block, and a bound property of the lead block changes every edited
/// block in one list call.
enum SeveralBlocks {
  /// The selected blocks the sheets edit: the selection without the pages, because a scene selects its page when it
  /// is created. Empty while fewer than two such blocks are selected.
  static func editedBlocks(selected: [DesignBlockID], isPage: (DesignBlockID) -> Bool) -> [DesignBlockID] {
    let blocks = selected.filter { !isPage($0) }
    return blocks.count > 1 ? blocks : []
  }

  /// The inspector bar buttons whose sheets edit several blocks. Format text shows only while every block is a
  /// text block; every other button edits one block, so it hides.
  static func isShown(_ id: EditorComponentID, blockTypes: [String]) -> Bool {
    switch id {
    case InspectorBar.Buttons.ID.layer, InspectorBar.Buttons.ID.fillStroke:
      true
    case InspectorBar.Buttons.ID.formatText:
      blockTypes.allSatisfy { $0 == DesignBlockType.text.rawValue }
    default:
      false
    }
  }

  /// Whether an open sheet stays open when the selection changes: it edits several blocks, and its lead block is
  /// still the lead block, as when the selection grows from one block to two.
  static func keepsSheet(_ type: SheetType, oldLead: DesignBlockID?, newLead: DesignBlockID?) -> Bool {
    guard let oldLead, oldLead == newLead else { return false }
    return type is SheetTypes.Layer || type is SheetTypes.FillStroke || type is SheetTypes.FormatText
  }
}

extension Interactor {
  /// The selected blocks without the pages, or empty while fewer than two such blocks are selected.
  var editedBlocks: [BlockID] {
    guard let engine, let selected = selection?.blocks, selected.count > 1 else { return [] }
    return SeveralBlocks.editedBlocks(selected: selected) {
      (try? engine.block.getType($0)) == DesignBlockType.page.rawValue
    }
  }

  /// The block the sheets and the inspector bar edit: the first edited block, else the first selected block.
  var leadBlock: BlockID? {
    editedBlocks.first ?? selection?.blocks.first
  }

  /// The blocks that a change to `id` applies to. A property of the lead block applies to every edited block; a
  /// property of a child block, such as the fill, belongs to one block only.
  func blocks(for id: BlockID, _ propertyBlock: PropertyBlock? = nil) -> [BlockID] {
    let edited = editedBlocks
    guard propertyBlock == nil, edited.first == id else { return [id] }
    return edited
  }

  /// Whether several blocks are edited through `id`.
  func editsSeveralBlocks(_ id: BlockID?) -> Bool {
    guard let id else { return false }
    return blocks(for: id).count > 1
  }

  /// Whether the edited blocks have different values for `property`.
  func isMixed(_ id: BlockID?, _ propertyBlock: PropertyBlock? = nil, property: Property) -> Bool {
    guard let engine, let id else { return false }
    let blocks = blocks(for: id, propertyBlock)
    guard blocks.count > 1 else { return false }
    return !((try? engine.block.hasSameValue(blocks, property: property.rawValue)) ?? true)
  }
}
