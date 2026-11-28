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
    try changed.forEach {
      try set($0, propertyBlock, property: property, value: value)
    }
    return !changed.isEmpty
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

// MARK: - Stroke fill

@_spi(Internal) public extension BlockAPI {
  /// Whether a fill block can paint the stroke of `id`. The engine takes a stroke fill on graphics and pages only,
  /// and a line paints its fill on its stroke, so a line takes none.
  func canPaintStrokeWithFill(_ id: DesignBlockID) throws -> Bool {
    guard try supportsStroke(id), try !isLineOrigin(id) else { return false }
    let type = try getType(id)
    return type == DesignBlockType.graphic.rawValue || type == DesignBlockType.page.rawValue
  }

  /// What paints the stroke of `id`: `.none` while the stroke is disabled, `.gradient` for a linear gradient stroke
  /// fill, and `.solid` for the stroke color. Another stroke fill, such as a radial gradient or an image, shows as
  /// `.solid`.
  func getStrokeFillType(_ id: DesignBlockID) throws -> ColorFillType {
    guard try isStrokeEnabled(id) else { return .none }
    guard try canPaintStrokeWithFill(id), let fill = try getStrokeFill(id) else { return .solid }
    return try getType(fill) == FillType.linearGradient.rawValue ? .gradient : .solid
  }

  /// Paints the stroke of `id` as `type`, and returns whether the block changed. `.none` disables the stroke. `.solid`
  /// writes the first stop of a gradient stroke fill to the stroke color and removes the stroke fill. `.gradient`
  /// paints the stroke with a linear gradient from the stops of another gradient, or from the stroke color.
  func setStrokeFillType(_ id: DesignBlockID, _ type: ColorFillType) throws -> Bool {
    let wasEnabled = try isStrokeEnabled(id)
    try setStrokeEnabled(id, enabled: type != .none)
    switch type {
    case .none:
      return wasEnabled
    case .radialGradient, .conicalGradient:
      // The sheet offers no radial or conical stroke, so only the stroke enabled state changes.
      return !wasEnabled
    case .solid:
      if let color = try strokeGradientStops(id)?.first?.color {
        try setStrokeColor(id, color: color)
      }
      return try removeStrokeFill(id) || !wasEnabled
    case .gradient:
      let colorBefore = try getStrokeColor(id)
      let color = try makeStrokeColorOpaque(id)
      let current = try getStrokeFill(id)
      if let current, try getType(current) == FillType.linearGradient.rawValue {
        return !wasEnabled || color != colorBefore
      }
      let stops = try strokeGradientStops(id) ?? gradientStops(from: color)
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
    guard case let .rgba(r, g, b, a) = color, a == 0 else { return color }
    let opaque = IMGLYEngine.Color.rgba(r: r, g: g, b: b, a: 1)
    try setStrokeColor(id, color: opaque)
    return opaque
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
  func generatePageThumbnail(_ id: DesignBlockID, height: CGFloat, scale: CGFloat) async throws -> UIImage {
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
