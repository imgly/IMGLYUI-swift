@_spi(Internal) import IMGLYCore
import IMGLYEngine
import SwiftUI
import UniformTypeIdentifiers

@_spi(Internal) public enum HistoryResetBehavior {
  case always
  case ifNeeded
  case never
}

private struct Random: RandomNumberGenerator {
  init(seed: Int) {
    srand48(seed)
  }

  func next() -> UInt64 {
    // swiftlint:disable:next legacy_random
    UInt64(drand48() * Double(UInt64.max))
  }
}

@_spi(Internal) public extension Engine {
  private var engine: Engine {
    self
  }

  private static var rng: RandomNumberGenerator = ProcessInfo
    .isUITesting ? Random(seed: 0) : SystemRandomNumberGenerator()

  // MARK: - Scene

  func selectionColors(
    forPage index: Int,
    includeUnnamed: Bool = false,
    includeDisabled: Bool = false,
    setDisabled: Bool = false,
    ignoreScope: Bool = false,
  ) throws -> SelectionColors {
    try selectionColors(
      getPage(index),
      includeUnnamed: includeUnnamed,
      includeDisabled: includeDisabled,
      setDisabled: setDisabled,
      ignoreScope: ignoreScope,
    )
  }

  private func getSelectionColors(_ id: DesignBlockID, includeUnnamed: Bool, includeDisabled: Bool, setDisabled: Bool,
                                  ignoreScope: Bool, selectionColors: inout SelectionColors) throws {
    let fillChangeEnabled = try engine.block.isScopeEnabled(id, scope: .key(.fillChange))
    let strokeChangeEnabled = try engine.block.isScopeEnabled(id, scope: .key(.strokeChange))

    guard (fillChangeEnabled && strokeChangeEnabled) || ignoreScope else {
      return
    }
    let name = try engine.block.getName(id)
    guard !name.isEmpty || includeUnnamed else {
      return
    }

    func addColor(property: Property, includeDisabled: Bool = false) throws -> IMGLYEngine.Color? {
      guard let enabled = property.enabled, try engine.block.get(id, property: enabled) || includeDisabled else {
        return nil
      }
      if property == .key(.fillSolidColor),
         let fillType: ColorFillType = try? engine.block.get(id, .fill, property: .key(.type)),
         fillType.isGradient {
        let colorStops: [GradientColorStop] = try engine.block.get(id, .fill, property: .key(.fillGradientColors))
        if let color = colorStops.first?.color, let cgColor = color.cgColor {
          selectionColors.add(id, property: property, value: cgColor, name: name)
          return color
        }
        return nil
      } else {
        let cgColor: CGColor = try engine.block.get(id, property: property)
        selectionColors.add(id, property: property, value: cgColor, name: name)
        let color: IMGLYEngine.Color = try engine.block.get(id, property: property)
        return color
      }
    }

    // Only solid/gradient fills have a readable `fill/solid/color`; others would throw.
    let hasFill: Bool = if try engine.block.supportsFill(id),
                           let fillType: ColorFillType = try? engine.block.get(id, .fill, property: .key(.type)) {
      fillType == .solid || fillType.isGradient
    } else {
      false
    }
    let hasStroke = try engine.block.supportsStroke(id)

    if hasFill, hasStroke {
      // Assign enabled color to disabled color to ease template creation.
      let fillColor = try addColor(property: .key(.fillSolidColor))
      let strokeColor = try addColor(property: .key(.strokeColor))

      // The engine color and not its `CGColor`, otherwise a Gray color becomes RGB and a CMYK color loses its tint.
      func setAndAddColor(property: Property, color: IMGLYEngine.Color) throws {
        if setDisabled, try engine.block.get(id, property: property) != color {
          try engine.block.overrideAndRestore([id], scopes: [.key(.fillChange), .key(.strokeChange)]) {
            _ = try engine.block.set($0, property: property, value: color)
          }
        }
        _ = try addColor(property: property, includeDisabled: includeDisabled)
      }

      if fillColor == nil, let strokeColor {
        try setAndAddColor(property: .key(.fillSolidColor), color: strokeColor)
      } else if strokeColor == nil, let fillColor {
        try setAndAddColor(property: .key(.strokeColor), color: fillColor)
      } else {
        _ = try addColor(property: .key(.fillSolidColor), includeDisabled: includeDisabled)
        _ = try addColor(property: .key(.strokeColor), includeDisabled: includeDisabled)
      }
    } else if hasFill {
      _ = try addColor(property: .key(.fillSolidColor), includeDisabled: includeDisabled)
    } else if hasStroke {
      _ = try addColor(property: .key(.strokeColor), includeDisabled: includeDisabled)
    }
  }

  /// Traverse design block hierarchy and collect used colors.
  /// - Attention: Use `setDisabled` with care!
  /// - Parameters:
  ///   - id: Parent block `id` to start traversal.
  ///   - includeUnnamed: Include colors of unnamed blocks.
  ///   - includeDisabled: Include currently invisible colors of disabled properties.
  ///   - setDisabled: Assign colors of enabled properties to colors of disabled properties of the same block to ease
  /// scene template creation.
  /// - Returns: The collected selection colors.
  func selectionColors(_ id: DesignBlockID, includeUnnamed: Bool, includeDisabled: Bool,
                       setDisabled: Bool, ignoreScope: Bool) throws -> SelectionColors {
    if setDisabled {
      print(
        // swiftlint:disable:next line_length
        "Assigning colors of enabled properties to colors of disabled properties of the same block while collecting selection colors.",
      )
    }
    func traverse(_ id: DesignBlockID, selectionColors: inout SelectionColors) throws {
      try getSelectionColors(
        id,
        includeUnnamed: includeUnnamed,
        includeDisabled: includeDisabled,
        setDisabled: setDisabled,
        ignoreScope: ignoreScope,
        selectionColors: &selectionColors,
      )
      let children = try engine.block.getChildren(id)
      for child in children {
        try traverse(child, selectionColors: &selectionColors)
      }
    }

    var selectionColors = SelectionColors()
    try traverse(id, selectionColors: &selectionColors)

    return selectionColors
  }

  // MARK: - Zoom

  private func showPage(
    index: Int?,
    layout axis: LayoutAxis,
    spacing: Float? = nil,
    resetHistory: Bool = false,
    deselectAll: Bool = true,
  ) throws {
    if deselectAll {
      try engine.block.deselectAll()
    }
    if resetHistory {
      try engine.editor.resetHistory()
    }

    if hasSceneAutoLayout(), let scene = try engine.scene.get() {
      try engine.scene.setAutoLayout(axis.sceneAutoLayoutDirection)
      if let spacing {
        try engine.block.set(scene, property: .key(.scenePageSpacing), value: spacing)
      }
    }

    try setPagesVisible(only: index)
  }

  /// Shows the page at `index` and hides the others, or shows every page when `index` is `nil`.
  private func setPagesVisible(only index: Int?) throws {
    let pages = try getSortedPages()
    for (i, block) in pages.enumerated() {
      try engine.block.overrideAndRestore(block, scope: .key(.layerVisibility)) {
        try engine.block.setVisible($0, visible: index == nil || i == index)
      }
    }
  }

  func zoomToPage(_ index: Int, _ insets: EdgeInsets?, zoomModel: ZoomModel) throws -> Float? {
    try updateZoom(with: insets, zoomToPage: true, pageIndex: index, zoomModel: zoomModel)
  }

  func zoomToBlock(_ block: DesignBlockID, with insets: EdgeInsets?) throws {
    // forceUpdate runs the layout pass, otherwise a block that has not been laid out yet zooms to a stale size.
    try engine.scene.immediateZoom(
      to: block,
      paddingLeft: Float(insets?.leading ?? 0),
      paddingTop: Float(insets?.top ?? 0),
      paddingRight: Float(insets?.trailing ?? 0),
      paddingBottom: Float(insets?.bottom ?? 0),
      forceUpdate: true,
    )
  }

  func zoomToSelectedText(_ insets: EdgeInsets?, canvasHeight: CGFloat) throws {
    let paddingTop = insets?.top ?? 0
    let paddingBottom = insets?.bottom ?? 0

    let overlapTop: CGFloat = 50
    let overlapBottom: CGFloat = 50

    let selectedTexts = engine.block.findAllSelected()
    if selectedTexts.count == 1 {
      let cursorPosY = CGFloat(engine.editor.getTextCursorPositionInScreenSpaceY())
      // The first cursorPosY is 0 if no cursor has been layouted yet. Then we ignore zoom commands.
      let cursorPosIsValid = cursorPosY != 0
      if !cursorPosIsValid {
        return
      }
      let visiblePageAreaY = (canvasHeight - overlapBottom - paddingBottom)

      let visiblePageAreaYCanvas = try pointToCanvasUnit(visiblePageAreaY)
      let cursorPosYCanvas = try pointToCanvasUnit(cursorPosY)
      let cameraPosY = try engine.block.getPositionY(getCamera())

      let newCameraPosY = cursorPosYCanvas + cameraPosY - visiblePageAreaYCanvas

      if cursorPosY > visiblePageAreaY ||
        cursorPosY < (overlapTop + paddingTop) {
        try engine.block.overrideAndRestore(getCamera(), scope: .key(.layerMove)) {
          try engine.block.setPositionY($0, value: newCameraPosY)
        }
      }
    }
  }

  func updateZoom(
    with insets: EdgeInsets?,
    and canvasHeight: CGFloat? = nil,
    zoomToPage: Bool = false,
    clampOnly: Bool = false,
    pageIndex: Int,
    zoomModel: ZoomModel,
  ) throws -> Float? {
    var updatedDefaultZoomLevel: Float?

    var updatedInsets = insets ?? zoomModel.defaultInsets
    updatedInsets.leading += zoomModel.padding
    updatedInsets.trailing += zoomModel.padding
    updatedInsets.top += zoomModel.padding
    updatedInsets.bottom += zoomModel.padding

    let paddingLeft = Float(updatedInsets.leading)
    let paddingRight = Float(updatedInsets.trailing)
    let paddingTop = Float(updatedInsets.top)
    let paddingBottom = Float(updatedInsets.bottom)
    let margin = Float(zoomModel.defaultPadding + zoomModel.padding)
    let page = try engine.getPage(pageIndex)

    let zoomLevel = try engine.scene.getZoom()
    let selection = engine.block.findAllSelected().first
    let editMode = engine.editor.getEditMode()
    var blocks = [page]

    if let selection, editMode == .text {
      blocks.append(selection)
    }

    // If the zoom level is at 100%, we need to zoom clamp the page.
    let isDefaultZoomLevel = zoomModel.isAtDefaultZoomLevel(zoomLevel)

    // Otherwise, we should zoom to the page if either:
    // 1. `zoomToPage` is true AND the edit mode is not text
    // 2. OR the selection is `nil`
    let shouldZoomToPage = ((zoomToPage && editMode != .text) || selection == nil)

    try engine.scene.unstable_enableCameraPositionClamping(blocks,
                                                           paddingLeft: paddingLeft - margin,
                                                           paddingTop: paddingTop - margin,
                                                           paddingRight: paddingRight - margin,
                                                           paddingBottom: paddingBottom - margin,
                                                           scaledPaddingLeft: margin,
                                                           scaledPaddingTop: margin,
                                                           scaledPaddingRight: margin,
                                                           scaledPaddingBottom: margin)

    // If `clampOnly` is enabled, we only need position clamping.
    if (!clampOnly && shouldZoomToPage) || isDefaultZoomLevel {
      try engine.scene.unstable_enableCameraZoomClamping(blocks, minZoomLimit: 1,
                                                         maxZoomLimit: 5,
                                                         paddingLeft: paddingLeft,
                                                         paddingTop: paddingTop,
                                                         paddingRight: paddingRight,
                                                         paddingBottom: paddingBottom)
      try zoomToBlock(page, with: updatedInsets)
      let zoom = try engine.scene.getZoom()
      updatedDefaultZoomLevel = zoom
    }

    if let selection, !zoomToPage, editMode != .text {
      let boundingBox = try engine.block.getScreenSpaceBoundingBox(containing: [selection])

      let camera = try engine.getCamera()
      let oldCameraPosX = try engine.block.getPositionX(camera)
      let oldCameraPosY = try engine.block.getPositionY(camera)
      var newCameraPosX = oldCameraPosX
      var newCameraPosY = oldCameraPosY
      let resolution: Float = try engine.block.get(camera, property: .key(.cameraResolutionWidth))
      let pixelRatio: Float = try engine.block.get(camera, property: .key(.cameraPixelRatio))
      let canvasWidthPt = resolution / pixelRatio
      let boundingBoxCenterX = Float(boundingBox.midX)

      if boundingBoxCenterX > canvasWidthPt {
        let first = (CGFloat(canvasWidthPt) / 2 - boundingBox.size.width / 2)
        let second = (boundingBox.maxX - CGFloat(canvasWidthPt))
        let new = try engine.pointToCanvasUnit(first + second)
        newCameraPosX = oldCameraPosX + new
      } else if boundingBoxCenterX < 0 {
        let first = (CGFloat(canvasWidthPt) / 2 - boundingBox.size.width / 2)
        let new = try engine.pointToCanvasUnit(first - boundingBox.minX)
        newCameraPosX = oldCameraPosX - new
      }

      // bottom sheet is covering more than 50% of selected block
      if let canvasHeight, let bottomSheetHeight = insets?.bottom {
        let bottomSheetTop = canvasHeight - bottomSheetHeight
        if bottomSheetTop < boundingBox.midY {
          let converted = try engine.pointToCanvasUnit(48 + boundingBox.maxY - bottomSheetTop)
          newCameraPosY = oldCameraPosY + converted
        } else if boundingBox.midY < 64 {
          let converted = try engine.pointToCanvasUnit(48 + bottomSheetTop - boundingBox.maxY)
          newCameraPosY = oldCameraPosY - converted
        }
      }

      if newCameraPosX != oldCameraPosX || newCameraPosY != oldCameraPosY {
        try engine.block.overrideAndRestore(camera, scope: .key(.layerMove)) {
          try engine.block.setPositionX($0, value: newCameraPosX)
          try engine.block.setPositionY($0, value: newCameraPosY)
        }
      }
    }
    return updatedDefaultZoomLevel
  }

  // MARK: - Actions

  func bringToFrontSelectedElement() throws {
    try engine.block.findAllSelected().forEach {
      try engine.block.bringToFront($0)
    }
    try engine.editor.addUndoStep()
  }

  func bringForwardSelectedElement() throws {
    try bringForward(selectedElements(allowedBy: .layerMove))
  }

  /// Moves each of `ids` that can move one layer up, the top one first. A block stays below a neighbor of `ids` that
  /// cannot move, so `ids` keep their order.
  func bringForward(_ ids: [DesignBlockID]) throws {
    try moveEach(ids, step: 1, canMove: engine.block.canBringForward, move: engine.block.bringForward)
  }

  func sendBackwardSelectedElement() throws {
    try sendBackward(selectedElements(allowedBy: .layerMove))
  }

  /// Moves each of `ids` that can move one layer down, the bottom one first. A block stays above a neighbor of `ids`
  /// that cannot move, so `ids` keep their order.
  func sendBackward(_ ids: [DesignBlockID]) throws {
    try moveEach(ids, step: -1, canMove: engine.block.canBringBackward, move: engine.block.sendBackward)
  }

  private func moveEach(
    _ ids: [DesignBlockID],
    step: Int,
    canMove: (DesignBlockID) throws -> Bool,
    move: (DesignBlockID) throws -> Void,
  ) throws {
    // The engine moves a block past the siblings it is ordered with, such as no audio block for a shape.
    func position(of id: DesignBlockID) throws -> (siblings: [DesignBlockID], index: Int) {
      let siblings = try engine.block.getParent(id).map { try engine.block.getReorderableChildren($0, child: id) } ?? []
      return (siblings, siblings.firstIndex(of: id) ?? 0)
    }
    var moved = false
    for id in try ids.sorted(by: { try position(of: $0).index * step > position(of: $1).index * step }) {
      let (siblings, index) = try position(of: id)
      let neighbor = siblings.indices.contains(index + step) ? siblings[index + step] : nil
      guard try canMove(id), !ids.contains(where: { $0 == neighbor }) else { continue }
      try move(id)
      moved = true
    }
    if moved {
      try engine.editor.addUndoStep()
    }
  }

  func sendToBackSelectedElement() throws {
    try engine.block.findAllSelected().forEach {
      try engine.block.sendToBack($0)
    }
    try engine.editor.addUndoStep()
  }

  func duplicateSelectedElement() throws {
    let ids = try selectedElements(allowedBy: .lifecycleDuplicate)
    if !ids.isEmpty {
      try duplicate(ids)
    }
  }

  func duplicate(_ ids: [DesignBlockID]) throws {
    try ids.forEach {
      let duplicate = try engine.block.duplicate($0)
      try placeAudioCopyAboveTheOriginal(original: $0, copy: duplicate)

      let isPage = try engine.block.getType($0) == DesignBlockType.page.rawValue
      if !isPage, try !engine.block.isTransformLocked($0) {
        // Remember values
        let positionModeX = try engine.block.getPositionXMode($0)
        let positionModeY = try engine.block.getPositionYMode($0)

        try engine.block.overrideAndRestore($0, scope: .key(.layerMove)) {
          try engine.block.setPositionXMode($0, mode: .absolute)
          let x = try engine.block.getPositionX($0)
          try engine.block.setPositionYMode($0, mode: .absolute)
          let y = try engine.block.getPositionY($0)

          try engine.block.setPositionXMode(duplicate, mode: .absolute)
          try engine.block.setPositionX(duplicate, value: x + 5)
          try engine.block.setPositionYMode(duplicate, mode: .absolute)
          try engine.block.setPositionY(duplicate, value: y - 5)

          // Restore values
          try engine.block.setPositionXMode($0, mode: positionModeX)
          try engine.block.setPositionYMode($0, mode: positionModeY)
        }
      }

      if try engine.block.getKind(duplicate) == .key(.sticker) {
        try engine.block.setScopeEnabled(duplicate, scope: .key(.layerCrop), enabled: false)
      }

      if !isPage {
        try engine.block.setSelected(duplicate, selected: true)
        try engine.block.setSelected($0, selected: false)
      }
    }
    try engine.editor.addUndoStep()
  }

  /// The timeline shows the audio rows in the order of the page children, the first one on top, so a copy of an audio
  /// clip moves in front of the original to show directly above it. The engine places the copy after the original.
  /// Audio inside a track stays there: a track holds its clips in one row.
  private func placeAudioCopyAboveTheOriginal(original: DesignBlockID, copy: DesignBlockID) throws {
    guard try engine.block.getType(original) == DesignBlockType.audio.rawValue,
          let parent = try engine.block.getParent(original),
          try engine.block.getType(parent) == DesignBlockType.page.rawValue,
          let index = try engine.block.getChildren(parent).firstIndex(of: original) else { return }
    try engine.block.insertChild(into: parent, child: copy, at: index)
  }

  func deleteSelectedElement(delay nanoseconds: UInt64 = .zero) throws {
    let ids = try selectedElements(allowedBy: .lifecycleDestroy)
    if !ids.isEmpty {
      try delete(ids, delay: nanoseconds)
    }
  }

  /// The selected blocks that `scope` allows. The editor shows an action when the first selected block allows it.
  private func selectedElements(allowedBy scope: ScopeKey) throws -> [DesignBlockID] {
    try engine.block.findAllSelected().filter { try engine.block.isAllowedByScope($0, scope: .key(scope)) }
  }

  func delete(_ ids: [DesignBlockID], delay nanoseconds: UInt64 = .zero) throws {
    func delete() throws {
      try ids.forEach {
        try engine.block.destroy($0)
      }
      try engine.editor.addUndoStep()
    }

    if nanoseconds != .zero {
      // Delay real deletion, e.g., to wait for sheet disappear animations
      // to complete but fake deletion in the meantime.
      try ids.forEach {
        if try engine.block.supportsOpacity($0) {
          // Linked text blocks share one opacity, so a hidden linked block would hide every block of its set.
          if try !isLinkedTextBlock($0) {
            try engine.block.overrideAndRestore($0, scope: .key(.layerOpacity)) {
              try engine.block.setOpacity($0, value: 0)
            }
          }
          try engine.block.setSelected($0, selected: false)
        }
      }
      Task {
        try await Task.sleep(nanoseconds: nanoseconds)
        try delete()
      }
    } else {
      try delete()
    }
  }

  private func isLinkedTextBlock(_ id: DesignBlockID) throws -> Bool {
    try engine.block.getType(id) == DesignBlockType.text.rawValue && engine.block.getLinkedTextBlocks(id).count > 1
  }

  func resetCropSelectedElement() throws {
    try engine.block.findAllSelected().forEach {
      try engine.block.resetCrop($0)
      // `resetCrop` switches the fill mode to `.cover`; restore `.crop` so the
      // user stays in the Crop sheet's editing mode.
      if try engine.block.supportsContentFillMode($0) {
        try engine.block.setContentFillMode($0, mode: .crop)
      }
    }
    try engine.editor.addUndoStep()
  }

  func flipCropSelectedElement() throws {
    try engine.block.findAllSelected().forEach {
      try engine.block.flipCropHorizontal($0)
    }
    try engine.editor.addUndoStep()
  }

  // MARK: - Utilities

  func pointToCanvasUnit(_ point: CGFloat) throws -> Float {
    let sceneUnit = try engine.block.getEnum(getScene(), property: "scene/designUnit")
    let sceneDpi: Float = try engine.block.get(getScene(), property: .key(.sceneDPI))
    var densityFactor: Float = 1
    if sceneUnit == "Millimeter" {
      densityFactor = sceneDpi / 25.4
    }
    if sceneUnit == "Inch" {
      densityFactor = sceneDpi
    }
    let zoomLevel = try engine.scene.getZoom()
    let pixelRatio: Float = try engine.block.get(getCamera(), property: .key(.cameraPixelRatio))
    return (Float(point) * pixelRatio) / (densityFactor * zoomLevel)
  }

  // All non-text blocks in this demo should be added with the same square size
  private func setSize(_ block: DesignBlockID) throws {
    try engine.block.setHeightMode(block, mode: .absolute)
    try engine.block.setHeight(block, value: 40)
    try engine.block.setWidthMode(block, mode: .absolute)
    try engine.block.setWidth(block, value: 40)
  }

  // Appends a block into the scene and positions it somewhat randomly.
  private func addBlock(_ block: DesignBlockID, toPage index: Int) throws {
    try engine.block.deselectAll()
    try engine.block.appendChild(to: getPage(index), child: block)

    try engine.block.setPositionXMode(block, mode: .absolute)
    try engine.block.setPositionX(block, value: 15 + Float.random(in: 0 ... 1, using: &Self.rng) * 20)
    try engine.block.setPositionYMode(block, mode: .absolute)
    try engine.block.setPositionY(block, value: 5 + Float.random(in: 0 ... 1, using: &Self.rng) * 20)

    try engine.block.setSelected(block, selected: true)
    try engine.editor.addUndoStep()
  }

  func addPage(_ index: Int) throws {
    guard let currentPage = try engine.scene.getCurrentPage(),
          let parent = try engine.block.getParent(currentPage) else {
      throw Error(errorDescription: "Invalid current page.")
    }
    // A spread is as wide as all its pages, so the new page takes the size of its last one, as on the web.
    let source = try engine.block.getPageSlices(currentPage).last ?? currentPage
    let newPage = try engine.block.create(.page)
    try engine.block.setWidthMode(newPage, mode: engine.block.getWidthMode(source))
    try engine.block.setHeightMode(newPage, mode: engine.block.getHeightMode(source))
    try engine.block.setWidth(newPage, value: engine.block.getWidth(source))
    try engine.block.setHeight(newPage, value: engine.block.getHeight(source))
    try engine.block.insertChild(into: parent, child: newPage, at: index)
    try engine.editor.addUndoStep()
  }

  /// Inserts the page of the page template at `url` at `index` among the pages of the scene.
  /// The engine adds the one undo step.
  @discardableResult
  func addPage(fromTemplate url: URL, at index: Int) async throws -> DesignBlockID {
    try await engine.scene.insertPageTemplate(from: url, index: index)
  }

  private func getAllSelectedElements(of elementType: DesignBlockType? = nil) throws -> [DesignBlockID] {
    try getAllSelectedElements(of: elementType?.rawValue)
  }

  private func getAllSelectedElements(of elementType: String? = nil) throws -> [DesignBlockID] {
    let allSelected = engine.block.findAllSelected()

    guard let elementType else {
      return allSelected
    }

    return try allSelected.filter {
      try engine.block.getType($0).starts(with: elementType)
    }
  }

  func getCamera() throws -> DesignBlockID {
    guard let camera = try engine.block.find(byType: .camera).first else {
      throw Error(errorDescription: "No camera found.")
    }
    return camera
  }

  /// Whether the canvas has given the camera its size. Until its first layout the camera has the engine's 1×1 default.
  func hasCanvasSize() throws -> Bool {
    let camera = try getCamera()
    let width: Float = try engine.block.get(camera, property: .key(.cameraResolutionWidth))
    let height: Float = try engine.block.get(camera, property: .key(.cameraResolutionHeight))
    return width > 1 || height > 1
  }

  /// Whether a scene exists and arranges its pages one after another.
  func hasSceneAutoLayout() -> Bool {
    guard (try? engine.scene.get()) != nil else { return false }
    return (try? engine.scene.getAutoLayout()) != nil
  }

  func getPage(_ index: Int) throws -> DesignBlockID {
    let pages = try getSortedPages()
    guard index < pages.endIndex else {
      throw Error(errorDescription: "Invalid page index.")
    }
    return pages[index]
  }

  func getSortedPages() throws -> [DesignBlockID] {
    guard (try? engine.scene.get()) != nil else { return [] }
    return try engine.scene.getPages()
  }

  func getPageIndex(_ id: DesignBlockID) throws -> Int {
    guard let pageIndex = try getSortedPages().firstIndex(of: id) else {
      throw Error(errorDescription: "Page not found.")
    }
    return pageIndex
  }

  func getCurrentPageIndex() throws -> Int {
    guard (try? engine.scene.get()) != nil else {
      throw Error(errorDescription: "No scene found.")
    }
    guard let currentPage = try engine.scene.getCurrentPage() else {
      throw Error(errorDescription: "No current page available.")
    }
    guard let currentPageIndex = try engine.scene.getPages().firstIndex(of: currentPage) else {
      throw Error(errorDescription: "No current page found.")
    }
    return currentPageIndex
  }

  func getScene() throws -> DesignBlockID {
    guard let scene = try engine.block.find(byType: .scene).first else {
      throw Error(errorDescription: "No scene found.")
    }
    return scene
  }
}

@_spi(Internal) public extension Engine {
  /// Shows all pages in the scene with the specified layout.
  /// - Parameters:
  ///   - layout: The layout axis for arranging pages (horizontal or vertical).
  ///   - spacing: The spacing between pages in pixels. Defaults to 16.
  /// - Throws: An error if the operation fails.
  func showAllPages(layout: LayoutAxis, spacing: Float = 16) throws {
    try showPage(index: nil, layout: layout, spacing: spacing)
  }

  /// Shows all pages in the scene and keeps the scene layout.
  /// - Throws: An error if the operation fails.
  func showAllPages() throws {
    try setPagesVisible(only: nil)
  }

  /// Shows a specific page by index.
  /// - Parameters:
  ///   - index: The zero-based index of the page to show.
  ///   - resetHistory: Whether to reset the undo/redo history. Defaults to false.
  ///   - deselectAll: Whether to deselect all blocks before showing the page. Defaults to true.
  /// - Throws: An error if the page index is invalid or the operation fails.
  func showPage(_ index: Int, resetHistory: Bool = false, deselectAll: Bool = true) throws {
    try showPage(index: index, layout: .depth, resetHistory: resetHistory, deselectAll: deselectAll)
  }
}
