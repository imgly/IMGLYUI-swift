import Foundation
@_spi(Internal) import IMGLYCore
import IMGLYEngine
import SwiftUI

// MARK: - Property mappings

/// Marker protocol for a type that is supported by the generic get/set `BlockAPI` methods.
@_spi(Internal) public protocol MappedType: Equatable {}

extension MappedType {
  static var objectIdentifier: ObjectIdentifier {
    ObjectIdentifier(Self.self)
  }
}

@_spi(Internal) extension Bool: MappedType {}
@_spi(Internal) extension Int: MappedType {}
@_spi(Internal) extension Float: MappedType {}
@_spi(Internal) extension Double: MappedType {}
@_spi(Internal) extension String: MappedType {}
@_spi(Internal) extension URL: MappedType {}
@_spi(Internal) extension IMGLYEngine.Color: MappedType {}
@_spi(Internal) extension CGColor: MappedType {}
@_spi(Internal) extension SwiftUI.Color: MappedType {}
@_spi(Internal) extension GradientColorStop: MappedType {}
@_spi(Internal) extension Array: MappedType where Element: MappedType {}

/// Property block type to redirect the generic get/set `BlockAPI` methods.
@_spi(Internal) public enum PropertyBlock {
  /// `strokeFill` is the fill block that paints the stroke. A block whose slot holds no block throws.
  case fill, blur, shape, strokeFill
}

@_spi(Internal) public extension BlockAPI {
  private func resolve(_ propertyBlock: PropertyBlock?, parent: DesignBlockID) throws -> DesignBlockID {
    switch propertyBlock {
    case .none: parent
    case .fill: try nonNil(getFill(parent))
    case .blur: try nonNil(getBlur(parent))
    case .shape: try nonNil(getShape(parent))
    case .strokeFill: try nonNil(getStrokeFill(parent))
    }
  }

  func get<T: MappedType>(_ id: DesignBlockID, _ propertyBlock: PropertyBlock? = nil,
                          property: Property) throws -> T {
    try get(id, propertyBlock, property: property.rawValue)
  }

  // swiftlint:disable:next cyclomatic_complexity
  func get<T: MappedType>(_ id: DesignBlockID, _ propertyBlock: PropertyBlock? = nil,
                          property: String) throws -> T {
    let id = try resolve(propertyBlock, parent: id)
    let type = try getType(ofProperty: property)

    // Map enum types
    if type == .enum, let type = T.self as? any MappedEnum.Type {
      let rawValue = try getEnum(id, property: property)
      if let value = type.init(rawValue: rawValue) {
        return try nonNil(value as? T)
      } else {
        throw Error(
          // swiftlint:disable:next line_length
          errorDescription: "Unimplemented type mapping from raw value '\(rawValue)' to type '\(T.self)' for property '\(property)'.",
        )
      }
    }
    // Map regular types
    switch (T.objectIdentifier, type) {
    case (Bool.objectIdentifier, .bool):
      return try nonNil(getBool(id, property: property) as? T)
    // .int mappings
    case (Int.objectIdentifier, .int):
      return try nonNil(getInt(id, property: property) as? T)
    case (Float.objectIdentifier, .int):
      return try nonNil(Float(getInt(id, property: property)) as? T)
    case (Double.objectIdentifier, .int):
      return try nonNil(Double(getInt(id, property: property)) as? T)
    // .float mappings
    case (Float.objectIdentifier, .float):
      return try nonNil(getFloat(id, property: property) as? T)
    case (Double.objectIdentifier, .float):
      return try nonNil(Double(getFloat(id, property: property)) as? T)
    // .double mappings
    case (Double.objectIdentifier, .double):
      return try nonNil(getDouble(id, property: property) as? T)
    // .string mappings
    case (String.objectIdentifier, .string):
      return try nonNil(getString(id, property: property) as? T)
    case (URL.objectIdentifier, .string):
      return try nonNil(URL(string: getString(id, property: property)) as? T)
    case (String.objectIdentifier, .enum):
      return try nonNil(getEnum(id, property: property) as? T)
    case (ColorFillType.objectIdentifier, .string):
      return try nonNil(ColorFillType(rawValue: getString(id, property: property)) as? T)
    // .color mappings
    case (IMGLYEngine.Color.objectIdentifier, .color):
      let color: IMGLYEngine.Color = try getColor(id, property: property)
      return try nonNil(color as? T)
    case (CGColor.objectIdentifier, .color):
      let color: IMGLYEngine.Color = try getColor(id, property: property)
      guard let cgColor = color.cgColor else {
        throw Error(errorDescription: "Could not convert IMGLYEngine.Color to CGColor.")
      }
      return try nonNil(cgColor as? T)
    case (SwiftUI.Color.objectIdentifier, .color):
      let color: IMGLYEngine.Color = try getColor(id, property: property)
      guard let cgColor = color.cgColor else {
        throw Error(errorDescription: "Could not convert IMGLYEngine.Color to CGColor.")
      }
      return try nonNil(SwiftUI.Color(cgColor: cgColor) as? T)
    // .struct mappings
    case ([GradientColorStop].objectIdentifier, .struct):
      return try nonNil(getGradientColorStops(id, property: property) as? T)
    default:
      throw Error(
        // swiftlint:disable:next line_length
        errorDescription: "Unimplemented type mapping from block property type '\(type)' to type '\(T.self)' for property '\(property)'.",
      )
    }
  }

  func set(_ id: DesignBlockID, _ propertyBlock: PropertyBlock? = nil,
           property: Property, value: some MappedType) throws {
    try set(id, propertyBlock, property: property.rawValue, value: value)
  }

  // swiftlint:disable:next cyclomatic_complexity
  func set<T: MappedType>(_ id: DesignBlockID, _ propertyBlock: PropertyBlock? = nil,
                          property: String, value: T) throws {
    let parentId = id
    let id = try resolve(propertyBlock, parent: id)
    let type = try getType(ofProperty: property)

    // Map enum types
    if type == .enum, let value = value as? any MappedEnum {
      try setEnum(id, property: property, value: value.rawValue)
      return
    }
    // Map regular types
    switch (T.objectIdentifier, type) {
    case (Bool.objectIdentifier, .bool):
      try setBool(id, property: property, value: nonNil(value as? Bool))
    // .int mappings
    case (Int.objectIdentifier, .int):
      try setInt(id, property: property, value: nonNil(value as? Int))
    case (Float.objectIdentifier, .int):
      try setInt(id, property: property, value: Int(nonNil(value as? Float)))
    case (Double.objectIdentifier, .int):
      try setInt(id, property: property, value: Int(nonNil(value as? Double)))
    // .float mappings
    case (Float.objectIdentifier, .float):
      try setFloat(id, property: property, value: nonNil(value as? Float))
    case (Double.objectIdentifier, .float):
      try setFloat(id, property: property, value: Float(nonNil(value as? Double)))
    // .double mappings
    case (Double.objectIdentifier, .double):
      try setDouble(id, property: property, value: nonNil(value as? Double))
    // .string mappings
    case (String.objectIdentifier, .string):
      try setString(id, property: property, value: nonNil(value as? String))
    case (URL.objectIdentifier, .string):
      try setString(id, property: property, value: nonNil(value as? URL).absoluteString)
    case (String.objectIdentifier, .enum):
      try setEnum(id, property: property, value: nonNil(value as? String))
    case (ColorFillType.objectIdentifier, .string):
      let colorFillType = try nonNil(value as? ColorFillType)
      if colorFillType == .none {
        try setFillEnabled(parentId, enabled: false)
      } else {
        if try supportsFill(parentId), let oldFill = try getFill(parentId) {
          try destroy(oldFill)
        }
        let newFill = try createFill(colorFillType.fillType())
        try setFill(parentId, fill: newFill)
      }
    // .color mappings
    case (IMGLYEngine.Color.objectIdentifier, .color):
      try setColor(id, property: property, color: nonNil(value as? IMGLYEngine.Color))
    case (CGColor.objectIdentifier, .color):
      // swiftlint:disable:next force_cast
      let cgColor = value as! CGColor
      guard let color = IMGLYEngine.Color(cgColor: cgColor) else {
        throw Error(errorDescription: "Could not convert CGColor to IMGLYEngine.Color.")
      }
      try setColor(id, property: property, color: color)
    case (SwiftUI.Color.objectIdentifier, .color):
      let cgColor = try nonNil(value as? SwiftUI.Color).asCGColor
      guard let color = IMGLYEngine.Color(cgColor: cgColor) else {
        throw Error(errorDescription: "Could not convert CGColor to IMGLYEngine.Color.")
      }
      try setColor(id, property: property, color: color)
    // .struct mappings
    case ([GradientColorStop].objectIdentifier, .struct):
      let colorStops = try nonNil(value as? [GradientColorStop])
      try setGradientColorStops(id, property: property, colors: colorStops)
    default:
      throw Error(
        // swiftlint:disable:next line_length
        errorDescription: "Unimplemented type mapping to block property type '\(type)' from type '\(T.self)' for property '\(property)'.",
      )
    }
  }

  func set(_ ids: [DesignBlockID], _ propertyBlock: PropertyBlock? = nil,
           property: Property, value: some MappedType) throws -> Bool {
    try set(ids, propertyBlock, property: property.rawValue, value: value)
  }

  func set(_ ids: [DesignBlockID], _ propertyBlock: PropertyBlock? = nil,
           property: String, value: some MappedType) throws -> Bool {
    let changed = try ids.filter {
      try get($0, propertyBlock, property: property) != value
    }
    if changed.count > 1, propertyBlock == nil, try setList(changed, property: property, value: value) {
      return true
    }
    try changed.forEach {
      try set($0, propertyBlock, property: property, value: value)
    }
    return !changed.isEmpty
  }

  // swiftlint:disable cyclomatic_complexity
  /// Sets the property of several blocks in one list call, so a refused call changes no block. Returns `false` for
  /// a value type that has no list setter; the caller then sets each block.
  private func setList(_ ids: [DesignBlockID], property: String, value: some MappedType) throws -> Bool {
    let propertyType = try getType(ofProperty: property)
    if propertyType == .enum, let value = value as? any MappedEnum {
      try setEnum(ids, property: property, value: value.rawValue)
      return true
    }
    switch (value, propertyType) {
    case let (value as Bool, .bool): try setBool(ids, property: property, value: value)
    case let (value as Int, .int): try setInt(ids, property: property, value: value)
    case let (value as Float, .float): try setFloat(ids, property: property, value: value)
    case let (value as Double, .float): try setFloat(ids, property: property, value: Float(value))
    case let (value as Double, .double): try setDouble(ids, property: property, value: value)
    case let (value as String, .string): try setString(ids, property: property, value: value)
    case let (value as String, .enum): try setEnum(ids, property: property, value: value)
    case let (value as IMGLYEngine.Color, .color): try setColor(ids, property: property, color: value)
    case let (value as SwiftUI.Color, .color):
      try setColor(ids, property: property, color: color(of: value.asCGColor))
    case (_, .color) where type(of: value).objectIdentifier == CGColor.objectIdentifier:
      // swiftlint:disable:next force_cast
      try setColor(ids, property: property, color: color(of: value as! CGColor))
    default: return false
    }
    return true
  }

  // swiftlint:enable cyclomatic_complexity

  private func color(of cgColor: CGColor) throws -> IMGLYEngine.Color {
    guard let color = IMGLYEngine.Color(cgColor: cgColor) else {
      throw Error(errorDescription: "Could not convert CGColor to IMGLYEngine.Color.")
    }
    return color
  }

  func enumValues<T: CaseIterable & RawRepresentable>(property: Property) throws -> [T]
    where T.RawValue == String {
    try enumValues(property: property.rawValue)
  }

  /// Get all enum cases orderend as defined by the enum `type` `T` and verify if all cases for the `property` are
  /// mapped.
  func enumValues<T: CaseIterable & RawRepresentable>(property: String) throws -> [T]
    where T.RawValue == String {
    let orderedCases = T.allCases.map(\.self) // Same order as defined in enum types.
    let cases = Set<String>(orderedCases.map(\.rawValue))
    let values = Set<String>(try getEnumValues(ofProperty: property))
    let unmappedValues = values.subtracting(cases)
    let unmappedCases = cases.subtracting(values)

    guard unmappedValues.isEmpty, unmappedCases.isEmpty else {
      var message = "Encountered "
      if !unmappedValues.isEmpty {
        message += "unmapped raw values: '\(unmappedValues.sorted())'"
      }
      if !unmappedValues.isEmpty, !unmappedCases.isEmpty {
        message += " and "
      }
      if !unmappedCases.isEmpty {
        message += "unmapped raw representable cases: '\(unmappedCases.sorted())'"
      }
      throw Error(errorDescription: message + " while mapping enum property '\(property)' to type '\(T.self)'.")
    }
    return orderedCases
  }
}

// MARK: - Stroke

@_spi(Internal) public extension BlockAPI {
  /// Whether `id` is a text or a caption, whose letters can draw a stroke of their own over the block stroke.
  func isTextOrCaption(_ id: DesignBlockID) throws -> Bool {
    let type = try getType(id)
    return type == DesignBlockType.text.rawValue || type == DesignBlockType.caption.rawValue
  }

  /// Whether the stroke of `id` is on. A text or caption is on only while every letter draws a stroke: of the
  /// selection while the text is edited, otherwise of the whole text.
  func isStrokeDrawn(_ id: DesignBlockID) throws -> Bool {
    try isTextOrCaption(id) ? getTextStrokeEnabled(id) == [true] : isStrokeEnabled(id)
  }

  /// The distinct solid stroke colors of `id`: the colors that the letters of a text or caption draw, of the selection
  /// while the text is edited, otherwise the stroke color.
  func strokeColorsDrawn(_ id: DesignBlockID) throws -> [IMGLYEngine.Color] {
    try isTextOrCaption(id) ? getTextStrokeColors(id) : [getStrokeColor(id)]
  }

  /// The stroke width that `id` shows: the width of the first letter of a text or caption, of the selection while the
  /// text is edited, otherwise the stroke width.
  func strokeWidthShown(_ id: DesignBlockID) throws -> Float {
    try isTextOrCaption(id) ? getTextStrokeWidths(id).first ?? getStrokeWidth(id) : getStrokeWidth(id)
  }

  /// Turns the stroke of `ids` on or off, and returns whether a block changed.
  /// `writeStroke(_:property:value:differs:setText:setTexts:)` routes each block.
  func writeStroke(_ ids: [DesignBlockID], enabled: Bool) throws -> Bool {
    try writeStroke(ids, property: .key(.strokeEnabled), value: enabled,
                    differs: { try getTextStrokeEnabled($0) != [enabled] },
                    setText: { try setTextStrokeEnabled($0, enabled: enabled) },
                    setTexts: { try setTextStrokeEnabled($0, enabled: enabled) }).didChange
  }

  /// Strokes `ids` in a solid color, and returns whether a block changed. A solid color paints the stroke only while no
  /// fill paints it, so the stroke fill goes: the engine removes it from a text that takes the color as a whole, and
  /// this removes it from the other blocks.
  /// `writeStroke(_:property:value:differs:setText:setTexts:)` routes each block.
  func writeStroke(_ ids: [DesignBlockID], color: IMGLYEngine.Color) throws -> Bool {
    let result = try writeStroke(
      ids, property: .key(.strokeColor), value: color,
      differs: { try getTextStrokeColors($0) != [color] || canPaintStrokeWithFill($0) && getStrokeFill($0) != nil },
      setText: { try setTextStrokeColor($0, color: color) },
      setTexts: { try setTextStrokeColor($0, color: color) },
    )
    var didChange = result.didChange
    for id in result.others where try removeStrokeFill(id) {
      didChange = true
    }
    return didChange
  }

  /// Sets the stroke width of `ids`, and returns whether a block changed.
  /// `writeStroke(_:property:value:differs:setText:setTexts:)` routes each block.
  func writeStroke(_ ids: [DesignBlockID], width: Float) throws -> Bool {
    try writeStroke(ids, property: .key(.strokeWidth), value: width,
                    differs: { try getTextStrokeWidths($0) != [width] },
                    setText: { try setTextStrokeWidth($0, width: width) },
                    setTexts: { try setTextStrokeWidth($0, width: width) }).didChange
  }

  /// Writes a stroke `property` of `ids`. A text or caption takes the text API, so its letters draw the value: one
  /// block with `setText`, which has no range and so takes the selection while the text is edited and the whole text
  /// otherwise, and several with the list call `setTexts`. `differs` tells whether a text draws another value. The
  /// other blocks take the block property in one list call. A list call that one block refuses changes no block, so
  /// several blocks keep those that `findBlocksWithProperty` keeps.
  /// - Returns: Whether a block changed, and the blocks other than texts and captions that took the value.
  private func writeStroke(
    _ ids: [DesignBlockID],
    property: Property,
    value: some MappedType,
    differs: (DesignBlockID) throws -> Bool,
    setText: (DesignBlockID) throws -> Void,
    setTexts: ([DesignBlockID]) throws -> Void,
  ) throws -> (didChange: Bool, others: [DesignBlockID]) {
    let targets = ids.count > 1 ? try findBlocksWithProperty(ids, property: property.rawValue) : ids
    var texts: [DesignBlockID] = []
    var others: [DesignBlockID] = []
    for id in targets {
      if try !isTextOrCaption(id) {
        others.append(id)
      } else if try differs(id) {
        texts.append(id)
      }
    }
    if ids.count == 1, let text = texts.first {
      try setText(text)
    } else if !texts.isEmpty {
      try setTexts(texts)
    }
    let didChangeOthers = try set(others, property: property, value: value)
    return (!texts.isEmpty || didChangeOthers, others)
  }

  /// Whether a fill block can paint the stroke of `id`. The engine takes a stroke fill on graphics, pages and text, not
  /// on captions. A line paints its fill on its stroke, so a line takes none.
  func canPaintStrokeWithFill(_ id: DesignBlockID) throws -> Bool {
    guard try supportsStroke(id), try !isLineOrigin(id) else { return false }
    let type = try getType(id)
    return type == DesignBlockType.graphic.rawValue || type == DesignBlockType.page.rawValue ||
      type == DesignBlockType.text.rawValue
  }

  /// What paints the stroke of `id`: `.none` while the stroke is off, as `isStrokeDrawn(_:)` reads it, the gradient
  /// type of a gradient stroke fill, and `.solid` for the stroke color. Another stroke fill, such as an image, shows as
  /// `.solid`.
  func getStrokeFillType(_ id: DesignBlockID) throws -> ColorFillType {
    guard try isStrokeDrawn(id) else { return .none }
    guard try canPaintStrokeWithFill(id), let fill = try getStrokeFill(id),
          let type = try ColorFillType(rawValue: getType(fill)), type.isGradient else { return .solid }
    return type
  }

  /// Paints the stroke of `id` as `type`, and returns whether the block changed. `.none` disables the stroke. `.solid`
  /// writes the first stop of a gradient stroke fill to the stroke color and removes the stroke fill. `.gradient`
  /// paints the stroke with a linear gradient from the stops of another gradient, or from the stroke color.
  /// A text or caption takes the stroke state and the solid color through `writeStroke`, so a text that is edited
  /// changes them for the selection, and its gradient starts from the first color that its letters draw.
  func setStrokeFillType(_ id: DesignBlockID, _ type: ColorFillType) throws -> Bool {
    let didEnable = try writeStroke([id], enabled: type != .none)
    switch type {
    case .none:
      return didEnable
    case .radialGradient, .conicalGradient:
      // The sheet offers no radial or conical stroke, so only the stroke enabled state changes.
      return didEnable
    case .solid:
      if try isTextOrCaption(id) {
        guard try canPaintStrokeWithFill(id), try getStrokeFill(id) != nil,
              let color = try strokeGradientStops(id)?.first?.color ?? strokeColorsDrawn(id).first else {
          return didEnable
        }
        return try writeStroke([id], color: color) || didEnable
      }
      if let color = try strokeGradientStops(id)?.first?.color {
        try setStrokeColor(id, color: color)
      }
      return try removeStrokeFill(id) || didEnable
    case .gradient:
      let colorBefore = try getStrokeColor(id)
      let color = try makeStrokeColorOpaque(id)
      let current = try getStrokeFill(id)
      if let current, try getType(current) == FillType.linearGradient.rawValue {
        return didEnable || color != colorBefore
      }
      // A text shows the colors of its letters, so its gradient starts from the first of them.
      let seed = try isTextOrCaption(id) ? strokeColorsDrawn(id).first.map(opaque) ?? color : color
      let stops = try strokeGradientStops(id) ?? gradientStops(from: seed)
      let fill = try createFill(.linearGradient)
      try setGradientColorStops(fill, property: Property.key(.fillGradientColors).rawValue, colors: stops)
      try setStrokeFill(id, fill: fill)
      if let current {
        try destroy(current)
      }
      return true
    }
  }

  /// Removes and destroys the fill that paints the stroke of `id`, so the stroke color paints it again. Returns whether
  /// the block had a stroke fill.
  func removeStrokeFill(_ id: DesignBlockID) throws -> Bool {
    guard try canPaintStrokeWithFill(id), let fill = try getStrokeFill(id) else { return false }
    try setStrokeFill(id, fill: nil)
    try destroy(fill)
    return true
  }

  /// The color stops of a gradient stroke fill of `id`, or `nil` when no gradient paints the stroke.
  private func strokeGradientStops(_ id: DesignBlockID) throws -> [GradientColorStop]? {
    guard try canPaintStrokeWithFill(id), let fill = try getStrokeFill(id) else { return nil }
    let gradients: [FillType] = [.linearGradient, .radialGradient, .conicalGradient]
    guard try gradients.map(\.rawValue).contains(getType(fill)) else { return nil }
    return try getGradientColorStops(fill, property: Property.key(.fillGradientColors).rawValue)
  }

  /// A stroke color with alpha 0 also hides a stroke fill, so it becomes opaque. Returns the stroke color.
  private func makeStrokeColorOpaque(_ id: DesignBlockID) throws -> IMGLYEngine.Color {
    let color = try getStrokeColor(id)
    let opaqueColor = opaque(color)
    if opaqueColor != color {
      try setStrokeColor(id, color: opaqueColor)
    }
    return opaqueColor
  }

  /// `color` with alpha 1 when its alpha is 0, otherwise `color`.
  private func opaque(_ color: IMGLYEngine.Color) -> IMGLYEngine.Color {
    guard case let .rgba(r, g, b, a) = color, a == 0 else { return color }
    return .rgba(r: r, g: g, b: b, a: 1)
  }

  /// The stops of a gradient that replaces the solid `color` of a fill or a stroke: `color`, then a color of another
  /// brightness. A CMYK or spot color has no brightness to change, so both stops keep it.
  func gradientStops(from color: IMGLYEngine.Color) throws -> [GradientColorStop] {
    guard case let .rgba(r, g, b, a) = color else {
      return [.init(color: color, stop: 0), .init(color: color, stop: 1)]
    }
    let other = try RGBA(r: r, g: g, b: b, a: a).changeBrightness(by: 0.4)
    return [.init(color: color, stop: 0), .init(color: .rgba(r: other.r, g: other.g, b: other.b, a: other.a), stop: 1)]
  }

  /// Writes the default geometry of a radial or conical gradient `fill` of `block`: centered, turned a quarter turn,
  /// and an ellipse that fits the frame of `block`. A frame without area keeps a circle. Other fills stay as they are.
  func setGradientFillDefaults(_ fill: DesignBlockID, of block: DesignBlockID) throws {
    let type: String
    switch try getType(fill) {
    case FillType.radialGradient.rawValue: type = "radial"
    case FillType.conicalGradient.rawValue: type = "conical"
    default: return
    }
    let width = try getFrameWidth(block)
    let height = try getFrameHeight(block)
    let hasArea = width > 0 && height > 0
    try setFloat(fill, property: "fill/gradient/\(type)/centerPointX", value: 0.5)
    try setFloat(fill, property: "fill/gradient/\(type)/centerPointY", value: 0.5)
    try setFloat(fill, property: "fill/gradient/\(type)/angle", value: .pi / 2)
    try setFloat(
      fill,
      property: "fill/gradient/\(type)/radius",
      value: hasArea ? height / (2 * min(width, height)) : 0.5,
    )
    try setFloat(fill, property: "fill/gradient/\(type)/spread", value: hasArea ? width / height : 1)
  }
}

// MARK: - Crop

@_spi(Internal) public extension BlockAPI {
  /// Whether the Crop sheet's Reset button should be enabled. The engine
  /// recomputes crop translation from the block frame on every `resetCrop`, so
  /// the caller owns `initialCropTranslation*` as a baseline.
  func canResetCrop(
    _ id: DesignBlockID,
    initialCropTranslationX: Float,
    initialCropTranslationY: Float,
  ) throws -> Bool {
    if try getContentFillMode(id) != .crop {
      return true
    }
    if try getCropRotation(id) != 0 {
      return true
    }
    if try getCropScaleX(id) < 1 {
      return true
    }
    if try getCropScaleY(id) < 1 {
      return true
    }
    if try getCropScaleRatio(id) != 1 {
      return true
    }
    if try getCropTranslationX(id) != initialCropTranslationX {
      return true
    }
    if try getCropTranslationY(id) != initialCropTranslationY {
      return true
    }
    return false
  }
}

// MARK: - Layering

@_spi(Internal) public extension BlockAPI {
  /// Whether ``bringForward(_:)`` would change layout. Any clip in a multi-clip
  /// track returns `true` — the engine pops it out before walking siblings.
  func canBringForward(_ id: DesignBlockID) throws -> Bool {
    guard let parent = try getParent(id) else {
      return false
    }
    if try getType(parent) == DesignBlockType.track.rawValue {
      if try getChildren(parent).count > 1 {
        return true
      }
      return try canBringForward(parent)
    }
    let children = try getReorderableChildren(parent, child: id)
    return children.last != id
  }

  /// Mirror of ``canBringForward(_:)``.
  func canBringBackward(_ id: DesignBlockID) throws -> Bool {
    guard let parent = try getParent(id) else {
      return false
    }
    if try getType(parent) == DesignBlockType.track.rawValue {
      if try getChildren(parent).count > 1 {
        return true
      }
      return try canBringBackward(parent)
    }
    let children = try getReorderableChildren(parent, child: id)
    return children.first != id
  }

  /// Get all reorderable children for a given parent and contained child.
  /// This method filters out children that are not reorderable with the given child.
  func getReorderableChildren(_ parent: DesignBlockID, child: DesignBlockID) throws -> [IMGLYEngine.DesignBlockID] {
    let childIsAlwaysOnTop = try isAlwaysOnTop(child)
    let childIsAlwaysOnBottom = try isAlwaysOnBottom(child)
    let childIsAudioLike = try isAudioLike(child)
    let childIsCaptionTrack = try isCaptionTrack(child)

    return try getChildren(parent).filter {
      let matchingIsAlwaysOnTop = try childIsAlwaysOnTop == isAlwaysOnTop($0)
      let matchingIsAlwaysOnBottom = try childIsAlwaysOnBottom == isAlwaysOnBottom($0)
      let matchingIsAudioLike = try childIsAudioLike == isAudioLike($0)
      let matchingIsCaptionTrack = try childIsCaptionTrack == isCaptionTrack($0)
      return matchingIsAlwaysOnTop && matchingIsAlwaysOnBottom && matchingIsAudioLike && matchingIsCaptionTrack
    }
  }

  /// The caption track, which reorders against nothing: captions draw above the whole page whatever
  /// the track order is, and the track itself is not always-on-top, so cutouts still outrank it.
  func isCaptionTrack(_ id: DesignBlockID) throws -> Bool {
    try getType(id) == DesignBlockType.captionTrack.rawValue
  }

  /// Audio block, or a track whose first child is audio. Mirrors the engine's
  /// `isOrderedWith` audio bucket — also used by the iOS timeline to keep
  /// audio-bearing tracks pinned to the audio lane.
  func isAudioLike(_ id: DesignBlockID) throws -> Bool {
    let type = try getType(id)
    if type == DesignBlockType.audio.rawValue {
      return true
    }
    guard type == DesignBlockType.track.rawValue,
          let firstChild = try getChildren(id).first else { return false }
    return try getType(firstChild) == DesignBlockType.audio.rawValue
  }
}

// MARK: - Playback

@_spi(Internal) public extension BlockAPI {
  /// Whether `id` has the `playback/reversed` property: a video fill or an audio block.
  func supportsReversePlayback(_ id: DesignBlockID) throws -> Bool {
    try findAllProperties(id).contains(Property.key(.playbackReversed).rawValue)
  }
}

// MARK: - Fonts

@_spi(Internal) public extension BlockAPI {
  /// Whether every character in `subrange` (or the whole text when `nil`) is bold.
  func isBoldFont(_ id: DesignBlockID, in subrange: Range<String.Index>? = nil) throws -> Bool {
    let weights = try getTextFontWeights(id, in: subrange)
    return !weights.isEmpty && weights.allSatisfy { $0 == .bold }
  }

  /// Whether every character in `subrange` (or the whole text when `nil`) is italic.
  func isItalicFont(_ id: DesignBlockID, in subrange: Range<String.Index>? = nil) throws -> Bool {
    let styles = try getTextFontStyles(id, in: subrange)
    return !styles.isEmpty && styles.allSatisfy { $0 == .italic }
  }
}

// MARK: - Scopes

@_spi(Internal) public extension BlockAPI {
  func setScopeEnabled(_ id: DesignBlockID, scope: Scope, enabled: Bool) throws {
    try setScopeEnabled(id, key: scope.rawValue, enabled: enabled)
  }

  func isScopeEnabled(_ id: DesignBlockID, scope: Scope) throws -> Bool {
    try isScopeEnabled(id, key: scope.rawValue)
  }

  func isAllowedByScope(_ id: DesignBlockID, scope: Scope) throws -> Bool {
    try isAllowedByScope(id, key: scope.rawValue)
  }

  func overrideAndRestore<T>(_ id: DesignBlockID, scope: Scope,
                             action: (DesignBlockID) throws -> T) throws -> T {
    let action: ([DesignBlockID]) throws -> T = { ids in try action(ids.first!) }
    return try overrideAndRestore([id], scopes: [scope], action: action)
  }

  func overrideAndRestore<T>(_ id: DesignBlockID, scopes: Set<Scope>,
                             action: (DesignBlockID) throws -> T) throws -> T {
    let action: ([DesignBlockID]) throws -> T = { ids in try action(ids.first!) }
    return try overrideAndRestore([id], scopes: scopes, action: action)
  }

  func overrideAndRestore<T>(_ ids: [DesignBlockID], scope: Scope,
                             action: ([DesignBlockID]) throws -> T) throws -> T {
    try overrideAndRestore(ids, scopes: [scope], action: action)
  }

  func overrideAndRestore<T>(_ ids: [DesignBlockID],
                             scopes: Set<Scope>,
                             action: ([DesignBlockID]) throws -> T) throws -> T {
    let enabledScopesPerID = try ids.map { id in
      let enabledScopes = try scopes.map { scope in
        let wasEnabled = try isScopeEnabled(id, scope: scope)
        try setScopeEnabled(id, scope: scope, enabled: true)
        return (scope: scope, isEnabled: wasEnabled)
      }
      return (id: id, enabledScopes: enabledScopes)
    }

    let result = try action(ids)

    try enabledScopesPerID.forEach { id, enabledScopes in
      try enabledScopes.forEach { scope, isEnabled in
        if isValid(id) {
          try setScopeEnabled(id, scope: scope, enabled: isEnabled)
        }
      }
    }

    return result
  }

  func overrideAndRestoreAsync(_ id: DesignBlockID, scope: Scope,
                               action: (DesignBlockID) async throws -> Void) async throws {
    try await overrideAndRestoreAsync(id, scopes: [scope], action: action)
  }

  func overrideAndRestoreAsync(_ id: DesignBlockID, scopes: Set<Scope>,
                               action: (DesignBlockID) async throws -> Void) async throws {
    let enabledScopes = try scopes.map { scope in
      let wasEnabled = try isScopeEnabled(id, scope: scope)
      try setScopeEnabled(id, scope: scope, enabled: true)
      return (scope: scope, isEnabled: wasEnabled)
    }

    try await action(id)

    try enabledScopes.forEach { scope, isEnabled in
      if isValid(id) {
        try setScopeEnabled(id, scope: scope, enabled: isEnabled)
      }
    }
  }
}

// MARK: - Thumbnails

@_spi(Internal) public extension BlockAPI {
  func generatePageThumbnail(
    _ id: DesignBlockID,
    height: CGFloat,
    scale: CGFloat,
    isolation _: isolated (any Actor)? = #isolation,
  ) async throws -> UIImage {
    let stream = generateVideoThumbnailSequence(
      id,
      thumbnailHeight: Int(height * scale),
      timeRange: 0 ... 0.1,
      numberOfFrames: 1,
    )
    for try await thumbnail in stream {
      try Task.checkCancellation()
      return .init(cgImage: thumbnail.image, scale: scale, orientation: .up)
    }
    try Task.checkCancellation()
    throw Error(errorDescription: "Could not generate page thumbnail.")
  }
}

// MARK: - Utilities

@_spi(Internal) public extension BlockAPI {
  func deselectAll() throws {
    try findAllSelected().forEach {
      try setSelected($0, selected: false)
    }
  }
}

// MARK: - Kind

@_spi(Internal) public extension BlockAPI {
  func getKind(_ id: DesignBlockID) throws -> BlockKind {
    let string: String = try getKind(id)
    return BlockKind(rawValue: string)
  }
}
