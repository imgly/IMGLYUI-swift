import Combine
import CoreMedia
import Foundation
@_spi(Internal) import IMGLYCore
@_spi(Internal) import IMGLYCoreUI
import IMGLYEngine
import SwiftUI

@MainActor
@_spi(Internal) public final class Interactor: ObservableObject, KeyboardObserver {
  /// Converts a swatch color to the color that the canvas draws. One closure for the interactor, so the environment
  /// value stays the same between updates.
  lazy var displayColor: @MainActor (CGColor) -> CGColor = { [weak self] color in
    self?.engine?.displayColor(color) ?? color
  }

  // MARK: - Properties

  @_spi(Internal) public let config: EngineConfiguration

  var spinner: some View {
    ProgressView()
      .frame(maxWidth: .infinity, maxHeight: .infinity)
  }

  @ViewBuilder var canvas: some View {
    if let engine {
      ZStack {
        IMGLYEngine.Canvas(engine: engine)
          .opacity(isCreating ? 0 : 1)
        if isCreating {
          spinner
        }
      }
    } else {
      spinner
    }
  }

  let fontLibrary = FontLibrary()
  /// The last font upload. Uploads of one family merge into one asset, so each one waits for the one before.
  var fontUploadTask: Task<Void, Never>?

  @Published @_spi(Internal) public private(set) var isCreating = true
  @Published private(set) var viewMode = EditorViewMode.edit {
    didSet { viewModeChanged(oldValue) }
  }

  var isPreviewMode: Bool {
    viewMode == .preview
  }

  var isPagesMode: Bool {
    viewMode == .pages
  }

  @Published private(set) var isExporting = false
  @Published @_spi(Internal) public private(set) var isAddingAsset = false
  /// The page index that a page template tapped in the library is inserted at. Set when the page overview opens the
  /// page-template library.
  private(set) var pageTemplateInsertIndex: Int?

  @Published var error = AlertState()
  @Published var sheet = SheetState() {
    didSet { sheetChanged(oldValue) }
  }

  private var nextSheet: SheetState? {
    didSet {
      if nextSheet != nil, sheet.isPresented {
        sheet.isPresented = false
      }
    }
  }

  @Published var shareItem: ShareItem?
  @Published var isCloseConfirmationAlertPresented = false
  var export = ExportSheetState()
  var dismiss: DismissAction?
  var assetLibrary: any AssetLibrary
  @Published private(set) var registeredTextDesignSources: Set<String> = []

  typealias BlockID = IMGLYEngine.DesignBlockID
  typealias BlockType = IMGLYEngine.DesignBlockType
  typealias EditMode = IMGLYEngine.EditMode
  typealias RGBA = IMGLYEngine.RGBA
  typealias GradientColorStop = IMGLYEngine.GradientColorStop
  typealias Color = IMGLYEngine.Color
  typealias BlurType = IMGLYEngine.BlurType
  typealias EffectType = IMGLYEngine.EffectType
  typealias Font = IMGLYEngine.Font
  typealias TextCase = IMGLYEngine.TextCase
  typealias DesignUnit = IMGLYEngine.DesignUnit
  typealias FontUnit = IMGLYEngine.FontUnit
  typealias FillType = IMGLYEngine.FillType

  struct Selection: Equatable {
    let blocks: [BlockID]
  }

  @Published var verticalSizeClass: UserInterfaceSizeClass?

  /// Height of the presented sheet in the canvas coordinate space, 0 when no sheet is shown.
  @Published var presentedSheetHeight: CGFloat = 0

  /// Whether the editor shows the panels in a trailing column. There the editor draws the sheet inside the column
  /// instead of presenting it on the window, so the sheet covers no part of the canvas.
  @Published var isSideBySideLayout = false

  /// The value of ``EditorState/layout``.
  var shownLayout: EditorLayout {
    isSideBySideLayout ? .sideBySide : .stacked
  }

  var isWindowSheetPresented: Bool {
    sheet.isPresented && !isColumnSheetPresented
  }

  var isColumnSheetPresented: Bool {
    sheet.isPresented && isSideBySideLayout && !opensAsSystemSheet
  }

  /// The asset library and custom sheets keep the system sheet in side by side: content with its own
  /// `NavigationStack`, drawn in the editor, pops the editor off a host's `NavigationStack(path:)`.
  var opensAsSystemSheet: Bool {
    sheet.type is SheetTypes.LibraryAdd || sheet.type is SheetTypes.LibraryReplace || sheet.type is SheetTypes.Custom
  }

  /// Whether the bottom panel keeps its full height while a sheet is presented. In compact height
  /// the panel must collapse — sheet detents shrink but the timeline does not, otherwise a band of
  /// bare timeline chrome stays exposed above the sheet. Voiceover is the exception: its draft
  /// placeholder must stay visible on the pinned background lane.
  var allowsExpandedBottomPanelWithSheet: Bool {
    guard sheet.isPresented else { return true }
    if verticalSizeClass == .compact {
      return sheet.content == .voiceover
    }
    return sheet.isFloating || sheet.isReplacing
  }

  @Published @_spi(Internal) public private(set) var page = 0 {
    didSet { pageChanged(oldValue) }
  }

  @Published var pageOverview = PageOverviewState() {
    didSet { pageOverviewChanged(oldValue) }
  }

  @Published @_spi(Internal) public var selectionColors = SelectionColors()
  let selectedBlockState = SelectedBlockState()
  let selectionBox = SelectionBox()
  @Published private(set) var selection: Selection? {
    didSet { selectionChanged(oldValue) }
  }

  @Published private(set) var editMode: EditMode = .transform {
    didSet { editModeChanged(oldValue) }
  }

  /// The gradient fill that the canvas handles edit in the `.handles` edit mode, and its selected color stop or `-1`.
  @Published private(set) var editHandleTarget: DesignBlockID?
  @Published private(set) var selectedGradientStop = -1

  @Published private(set) var textCursorPosition: CGPoint?
  @Published private(set) var canUndo = false
  @Published private(set) var canRedo = false
  @Published private(set) var historyVersion = 0
  @Published private var isKeyboardPresented = false
  @Published private(set) var isDefaultZoomLevel = false
  @Published private(set) var canvasChrome = CanvasChromeState()
  @Published var isCameraSheetShown = false
  @Published var isSystemCameraShown = false
  @Published var isImagePickerShown = false
  @Published var isSceneFileImporterShown = false

  @Published var isLoopingPlaybackEnabled = true
  @Published var isSelectionVisible = true
  /// Whether the playhead sits far enough inside the selected block to divide it.
  ///
  /// Nothing reads this value: the split button re-reads the engine itself. It exists so that
  /// crossing the threshold publishes a change, which is what re-evaluates the button — a detent
  /// on the playhead alone would republish every frame of playback.
  @Published var isSelectionSplittable = false
  @Published var isVoiceOverRecordModeActive = false
  @Published var isVoiceOverRecordModeRecording = false
  @Published var hasVoiceOverRecordModeRecordedAudio = false
  @Published var isVoiceOverRecordModeMuteOtherAudio = true

  /// The in-flight caption generation. Owned here rather than by the captions sheet so that dismissing the
  /// sheet leaves it running — transcription takes long enough that closing the sheet to look at the
  /// timeline would otherwise throw the work away. Reopening the sheet shows it still in progress.
  @Published var captionsGenerationTask: Task<Void, Never>?
  @Published var voiceOverRecordModeElapsedDuration: TimeInterval = 0
  @Published var voiceOverRecordModeTarget: BlockID?

  @Published var forceCropState: ForceCropState?

  var voiceOverRecordModeDeletesTargetOnCancel = true
  var voiceOverRecordModeSelectionToRestore: [BlockID] = []
  var voiceOverRecordModeSelectionHidden = false
  var ignoresNextVoiceOverSheetDismiss = false
  var pendingVoiceOverRevealTarget: BlockID?
  var voiceOverRecordCoordinator: VoiceOverRecordCoordinator?

  var uploadAssetSourceIDs: [MediaType: String] = EditorEvents.AddFrom.defaultAssetSourceIDs
  var imageUploadAssetSourceID: String {
    uploadAssetSourceIDs[.image] ?? "ly.img.image.upload"
  }

  var videoUploadAssetSourceID: String {
    uploadAssetSourceIDs[.movie] ?? "ly.img.video.upload"
  }

  var isAddingCameraRecording = false

  /// The clipboard that copy and paste use. A test sets its own, so it leaves the system clipboard alone.
  var pasteboard: UIPasteboard = .general
  var lastClipboardCopy: ClipboardCopy?

  /// Display scale of the window that hosts the editor. `EditorUI` sets it before the scene loads, so thumbnails
  /// render for that window and not for `UIScreen.main`.
  var displayScale: CGFloat = 1 {
    didSet {
      if oldValue != displayScale {
        refreshZoomDependentThumbnails()
      }
    }
  }

  @_spi(Internal) public var zoomModel = ZoomModel() {
    didSet { zoomLevelChanged(zoomModel.defaultZoomLevel) }
  }

  var defaultPinchAction: String = ""

  /// The crop scale that straightening returns to. Kept here and not in `CropOptions`, for the reason at
  /// `SheetState.detentBeforeEditing`. A crop sheet that opens clears it, and `CropOptions` sets it when it appears.
  /// Not published, because the crop sheet writes it on each frame of a pinch and reads it only when the rotation
  /// changes.
  var cropMinScaleRatio: Float?

  /// The crop translation that Reset in the crop sheet compares with. Kept here and not in `CropOptionsSheet`, for the
  /// reason at `SheetState.detentBeforeEditing`. A crop sheet that opens clears it.
  @Published var cropResetTranslation: CropResetTranslation?

  var pageCount: Int {
    (try? engine?.getSortedPages().count) ?? 0
  }

  // MARK: - Page Thumbnails

  /// Thumbnail queue, cache, and delivery for the page overview (see `PageThumbnailProvider`).
  private let pageThumbnails = PageThumbnailProvider()

  func cachedPageThumbnail(_ id: BlockID, height: CGFloat, scale: CGFloat) -> UIImage? {
    guard let engine else { return nil }
    return pageThumbnails.cachedThumbnail(id, height: height, scale: scale, engine: engine)
  }

  func pageThumbnail(_ id: BlockID, height: CGFloat, scale: CGFloat) async throws -> UIImage {
    guard let engine else {
      throw Error(errorDescription: "Engine unavailable.")
    }
    return try await pageThumbnails.thumbnail(id, height: height, scale: scale, engine: engine)
  }

  var isCanvasHitTestingEnabled: Bool {
    !isPreviewMode && !isVoiceOverRecordModeActive
  }

  var isCanvasActionEnabled: Bool {
    !isCreating && !sheet
      .isPresented && editMode == .transform && isSelectionVisible && sheetContentForSelection != .page &&
      !isPageSliceSelected && timelineProperties.selectedClip?.clipType != .voiceOver
  }

  /// The engine refuses to arrange a page slice, so a page slice gets no canvas menu, as a page does.
  private var isPageSliceSelected: Bool {
    guard let engine, let blocks = selection?.blocks else {
      return false
    }
    return blocks.contains { (try? engine.block.getType($0)) == BlockType.pageSlice.rawValue }
  }

  var sheetContentForSelection: SheetContent? {
    isCreating ? nil : sheetContent(for: selection)
  }

  var sheetContentForBottomBar: SheetContent? {
    if isPagesMode {
      return .pageOverview
    }
    if isVoiceOverRecordModeActive {
      return nil
    }
    return sheetContentForSelection
  }

  func sheetContent(_ id: BlockID?) -> SheetContent? {
    guard let id, let engine, let type = try? engine.block.getType(id) else {
      return nil
    }
    let fill = try? engine.block.getFill(id)
    let kind: BlockKind? = try? engine.block.getKind(id)
    var fillType: String?
    if let fill {
      fillType = try? engine.block.getType(fill)
    }
    return sheetContent(for: type, with: fillType, and: kind)
  }

  func shapeType(_ id: BlockID?) -> ShapeType? {
    guard let id, let engine, let shape = try? engine.block.getShape(id),
          let type = try? engine.block.getType(shape) else {
      return nil
    }
    return ShapeType(rawValue: type)
  }

  var rotationForSelection: CGFloat? {
    guard let first = selection?.blocks.first,
          let rotation = try? engine?.block.getRotation(first) else {
      return nil
    }
    return CGFloat(rotation)
  }

  /// Whether a canvas gesture runs, see ``isGestureActive(_:)``.
  private var isGestureRunning = false
  /// Whether a selected block changed while the gesture ran, so its end refreshes the interactor's observers.
  private var selectedBlockChangedDuringGesture = false

  func isGestureActive(_ started: Bool) {
    isGestureRunning = started
    if !started, selectedBlockChangedDuringGesture {
      selectedBlockChangedDuringGesture = false
      objectWillChange.send()
    }
    guard let engine else {
      return
    }

    do {
      try config.callbacks.onChanged(
        .gestureActive(oldValue: !started, newValue: started),
        .init(engine: engine, eventHandler: self),
      )
    } catch {
      handleError(error)
    }
  }

  /// All timeline-specific properties are bundled here.
  var timelineProperties = TimelineProperties()

  @_spi(Internal) public var backgroundTracksItemCount: Int {
    timelineProperties.dataSource.backgroundTrack.clips.count
  }

  /// Stores Combine subscriptions
  var cancellables = Set<AnyCancellable>()

  var isResizingPages = false

  // MARK: - Life cycle

  init(
    config: EngineConfiguration,
    dismiss: DismissAction,
    assetLibrary: any AssetLibrary,
  ) {
    self.config = config
    self.dismiss = dismiss
    self.assetLibrary = assetLibrary
  }

  /// - Parameter engine: An engine with its scene, for a test that loads none.
  init(config: EngineConfiguration, assetLibrary: any AssetLibrary, sheet: SheetState?, engine: Engine? = nil) {
    _engine = engine
    self.config = config
    self.assetLibrary = assetLibrary
    if let sheet {
      _sheet = .init(initialValue: sheet)
    }
  }

  deinit {
    stateTask?.cancel()
    eventTask?.cancel()
    sceneTask?.cancel()
    zoomTask?.cancel()
    canvasRevealTask?.cancel()
    exportTask?.cancel()
    zoomLevelTask?.cancel()
    historyTask?.cancel()
    pageTask?.cancel()
    clickedTask?.cancel()
    onLoadedTask?.cancel()
    assetSourceUpdatedTask?.cancel()
    blockStateTask?.cancel()
    blockTasks.forEach { $0.value.cancel() }
    blockTasks.removeAll()
  }

  private func onAppear() {
    updateState()
    stateTask = observeState()
    eventTask = observeEvent()
    zoomLevelTask = observeZoomLevel()
    historyTask = observeHistory()
    pageTask = observePage()
    clickedTask = observeClicked()
    assetSourceUpdatedTask = observeAssetSourceUpdated()
    blockStateTask = observeBlockStates()
    onLoadedTask?.cancel()
    keyboardPublisher.assign(to: &$isKeyboardPresented)
    keyboardHeightPublisher
      .sink { [weak self] height in
        self?.updateCanvasChrome { $0.keyboard = height }
      }
      .store(in: &cancellables)
  }

  func onWillDisappear() {
    try? engine?.block.deselectAll()
    sheet.isPresented = false
  }

  func onDismiss() {
    stateTask?.cancel()
    eventTask?.cancel()
    sceneTask?.cancel()
    zoomTask?.cancel()
    canvasRevealTask?.cancel()
    exportTask?.cancel()
    zoomLevelTask?.cancel()
    historyTask?.cancel()
    pageTask?.cancel()
    clickedTask?.cancel()
    onLoadedTask?.cancel()
    assetSourceUpdatedTask?.cancel()
    blockStateTask?.cancel()
    pageThumbnails.shutDown()
    // A sheet's content closure can capture the dock's context, which holds the engine and this interactor, so a
    // sheet whose dismissal never reported keeps both alive. SwiftUI calls this while it removes the editor's views,
    // so the published write waits for the next main-actor turn, otherwise Swift aborts on an exclusivity conflict.
    nextSheet = nil
    Task { @MainActor [weak self] in
      self?.sheet = SheetState()
    }
    _engine = nil
    isSceneLoaded = false
    timelineProperties.timeline = nil
    timelineProperties.thumbnailsManager.destroyProviders()
    blockTasks.forEach { $0.value.cancel() }
    blockTasks.removeAll()
  }

  // MARK: - Private properties

  // The optional _engine instance allows to control the deinitialization.
  private var _engine: Engine?

  /// The audio context of the editor engine. `.none` has no audio output device, so playback never starts one on the
  /// main thread, which blocked for minutes in the simulator.
  static var engineAudioContext = Engine.AudioContext.auto

  private var previousEditMode: EditMode?
  /// Preview mode sets its own zoom, so the first resize after it re-fits the page like a default zoom.
  private var refitsAfterPreview = false
  /// The zoom level that fits the page into the canvas of the current resize, or `nil` when it is unknown.
  private var resizedCanvasFitZoomLevel: Float?

  private var viewModeState: OnChanged.ViewModeState = .init(
    editorViewMode: .edit,
    pageIndex: 0,
    insets: nil,
    verticalSizeClass: nil,
  )

  private var stateTask: Task<Void, Never>?
  private var eventTask: Task<Void, Never>?
  private var sceneTask: Task<Void, Never>?
  private var safeAreaInsets = EdgeInsets()
  private var isSceneLoaded = false
  private var zoomTask: Task<Void, Never>?
  /// Decides which measured bottom inset the zoom follows.
  /// The page size the remembered default zoom level was fitted to.
  private var defaultZoomPageSize: CGSize?
  private var canvasRevealTask: Task<Void, Never>?
  private var exportTask: Task<Void, Never>?
  private var exportGeneration = 0
  /// Counts the undo history changes, so a change that waits can tell that the user changed something in between.
  private var historyChanges = 0
  private var zoomLevelTask: Task<Void, Never>?
  private var historyTask: Task<Void, Never>?
  private var pageTask: Task<Void, Never>?
  private var clickedTask: Task<Void, Never>?
  private var onLoadedTask: Task<Void, Never>?
  private var assetSourceUpdatedTask: Task<Void, Never>?
  private var blockStateTask: Task<Void, Never>?
  var blockTasks = [BlockID: Task<Void, Never>]()
}

// MARK: - Block queries

extension Interactor {
  // The query gets the block API, not a method reference on it, so the compiler can check its isolation.
  private func block(_ id: BlockID?, _ query: (BlockAPI, BlockID) throws -> Bool) -> Bool? {
    guard let engine, let id, engine.block.isValid(id) else {
      return nil
    }
    do {
      // The lead block of several blocks supports a property only while every edited block supports it.
      return try blocks(for: id).allSatisfy { try query(engine.block, $0) }
    } catch {
      handleErrorWithTask(error)
      return nil
    }
  }

  private func colorFillType(_ id: DesignBlockID?, _ propertyBlock: PropertyBlock = .fill) -> ColorFillType? {
    guard let id, let engine else { return nil }
    return try? engine.block.get(id, propertyBlock, property: .key(.type))
  }

  func canBringForward(_ id: BlockID?) -> Bool {
    block(id) { try $0.canBringForward($1) } ?? false
  }

  func canBringBackward(_ id: BlockID?) -> Bool {
    block(id) { try $0.canBringBackward($1) } ?? false
  }

  /// Whether the page overview's Move Up or Move Down applies to `page`.
  func canMovePage(_ page: BlockID?, _ mode: SheetMode) -> Bool {
    switch mode {
    case .moveUp:
      canMovePage(page, by: -1)
    case .moveDown:
      canMovePage(page, by: 1)
    default:
      true
    }
  }

  /// Whether the page overview can swap `page` with the page `offset` places away.
  /// A page with a locked transform neither moves nor is passed by one.
  private func canMovePage(_ page: BlockID?, by offset: Int) -> Bool {
    guard let page, let engine, let pages = try? engine.getSortedPages(),
          let index = pages.firstIndex(of: page), pages.indices.contains(index + offset)
    else { return false }
    return [page, pages[index + offset]].allSatisfy { (try? engine.block.isTransformLocked($0)) == false }
  }

  func supportsFill(_ id: BlockID?) -> Bool {
    block(id) { try $0.supportsFill($1) } ?? false
  }

  func supportsStroke(_ id: BlockID?) -> Bool {
    block(id) { try $0.supportsStroke($1) } ?? false
  }

  func supportsBackground(_ id: BlockID?) -> Bool {
    block(id) { try $0.supportsBackgroundColor($1) } ?? false
  }

  func supportsOpacity(_ id: BlockID?) -> Bool {
    block(id) { try $0.supportsOpacity($1) } ?? false
  }

  func supportsBlendMode(_ id: BlockID?) -> Bool {
    block(id) { try $0.supportsBlendMode($1) } ?? false
  }

  func supportsBlur(_ id: BlockID?) -> Bool {
    block(id) { try $0.supportsBlur($1) } ?? false
  }

  func supportsCrop(_ id: BlockID?) -> Bool {
    block(id) { try $0.supportsCrop($1) } ?? false
  }

  func canRevertToOriginalRatio(_ id: BlockID?) -> Bool {
    block(id) { try $0.canRevertToOriginalRatio($1) } ?? false
  }

  func canResetCrop(_ id: BlockID?, initialCropTranslationX: Float, initialCropTranslationY: Float) -> Bool {
    block(id) {
      try $0.canResetCrop(
        $1,
        initialCropTranslationX: initialCropTranslationX,
        initialCropTranslationY: initialCropTranslationY,
      )
    } ?? false
  }

  func isSolidFill(_ id: DesignBlockID?) -> Bool {
    colorFillType(id) == .solid
  }

  /// Whether the fill is a linear, radial or conical gradient: the fill of `id`, or with `.strokeFill` the fill that
  /// paints its stroke.
  func isGradientFill(_ id: DesignBlockID?, _ propertyBlock: PropertyBlock = .fill) -> Bool {
    colorFillType(id, propertyBlock)?.isGradient ?? false
  }

  func isLinearGradientFill(_ id: DesignBlockID?, _ propertyBlock: PropertyBlock = .fill) -> Bool {
    colorFillType(id, propertyBlock) == .gradient
  }

  func isConicalGradientFill(_ id: DesignBlockID?, _ propertyBlock: PropertyBlock = .fill) -> Bool {
    colorFillType(id, propertyBlock) == .conicalGradient
  }

  /// The gradient fill of `id`, or with `.strokeFill` the fill that paints its stroke, that the canvas handles edit.
  /// A text or caption fill gradient has no canvas handles, as on the web and Android, so it returns `nil` for it.
  func gradientEditTarget(_ id: DesignBlockID?, _ propertyBlock: PropertyBlock) -> DesignBlockID? {
    guard let id, let engine, isGradientFill(id, propertyBlock) else { return nil }
    if propertyBlock == .fill,
       let type = try? engine.block.getType(id),
       type == BlockType.text.rawValue || type == BlockType.caption.rawValue {
      return nil
    }
    return try? propertyBlock == .strokeFill ? engine.block.getStrokeFill(id) : engine.block.getFill(id)
  }

  func isEditingGradientOnCanvas(_ id: DesignBlockID?, _ propertyBlock: PropertyBlock) -> Bool {
    editMode == .handles && editHandleTarget != nil && editHandleTarget == gradientEditTarget(id, propertyBlock)
  }

  func editGradientOnCanvas(_ id: DesignBlockID?, _ propertyBlock: PropertyBlock) {
    guard let target = gradientEditTarget(id, propertyBlock) else { return }
    do {
      previousEditMode = editMode
      try engine?.editor.setEditHandleTarget(target)
    } catch {
      handleError(error)
    }
  }

  func selectGradientStop(_ index: Int) {
    do {
      try engine?.editor.setSelectedGradientStop(index)
    } catch {
      handleError(error)
    }
  }

  func removeSelectedGradientStop() {
    do {
      try engine?.editor.removeSelectedGradientStop()
    } catch {
      handleError(error)
    }
  }

  func canPaintStrokeWithFill(_ id: BlockID?) -> Bool {
    block(id) { try $0.canPaintStrokeWithFill($1) } ?? false
  }

  func isColorFill(_ id: DesignBlockID?) -> Bool {
    isSolidFill(id) || isGradientFill(id)
  }

  func isLineOrigin(_ id: BlockID?) -> Bool {
    block(id) { try $0.isLineOrigin($1) } ?? false
  }

  func isVisibleAtCurrentPlaybackTime(_ id: BlockID?) -> Bool {
    block(id) { try $0.isVisibleAtCurrentPlaybackTime($1) } ?? false
  }
}

// MARK: - Property bindings

extension Interactor {
  /// Binding for the selected font's asset id; applies the matching typeface to the blocks on set.
  /// - Parameter fontFileURIProperty: The property holding the block's font file URI. Defaults to
  /// `text/fontFileUri`; pass `caption/fontFileUri` for caption blocks.
  func bindFontAssetID(
    _ id: BlockID?,
    overrideScopes: Set<Scope> = [],
    fontFileURIProperty: Property = .key(.textFontFileURI),
  ) -> Binding<String?> {
    bind(id, default: nil as String?) { engine, block in
      // No resolvable typeface (e.g. curved text) means no selection, not an error.
      guard let name = (try? engine.block.getTypeface(block))?.name else { return nil }
      return self.fontLibrary.assetFor(typefaceName: name)?.id
    } setter: { engine, blocks, assetID, completion in
      guard let assetID,
            let typeface = self.fontLibrary.typefaceFor(id: assetID),
            let font = typeface.previewFont else {
        return false
      }
      let changed = try blocks.filter { block in
        // Read as String: a typeface-less block (e.g. curved text) has an empty
        // fontFileUri, and reading it as URL would crash on URL("") == nil.
        let currentURI: String = try engine.block.get(block, property: fontFileURIProperty)
        return URL(string: currentURI) != font.uri
      }
      try changed.forEach {
        try engine.block.overrideAndRestore($0, scopes: overrideScopes) {
          try engine.block.setTypeface($0, typeface: typeface)
        }
      }
      let didChange = !changed.isEmpty
      return try (completion?(engine, blocks, didChange) ?? false) || didChange
    }
  }

  /// The distinct ``BlockAPI/textStyleTarget(_:)`` of `blocks`. A toggle that runs twice on one linked text set
  /// undoes itself, so each target appears once.
  private static func textStyleTargets(
    _ engine: Engine,
    _ blocks: [DesignBlockID],
  ) throws -> [(block: DesignBlockID, range: Range<String.Index>?)] {
    var seen = Set<DesignBlockID>()
    return try blocks.map { try engine.block.textStyleTarget($0) }.filter { seen.insert($0.block).inserted }
  }

  func bindBoldToggle(_ id: BlockID?) -> Binding<TextProperty?> {
    let raw: Binding<TextProperty?> = bind(id, default: nil as TextProperty?) { engine, block -> TextProperty? in
      let (target, range) = try engine.block.textStyleTarget(block)
      guard try engine.block.canToggleBoldFont(target, in: range) else { return nil }
      return try engine.block.isBoldFont(target, in: range) ? .bold : .inactive
    } setter: { engine, blocks, _, completion in
      for (target, range) in try Self.textStyleTargets(engine, blocks) {
        try engine.block.toggleBoldFont(target, in: range)
      }
      let didChange = !blocks.isEmpty
      return try (completion?(engine, blocks, didChange) ?? false) || didChange
    }
    return inactiveWrapped(raw)
  }

  func bindItalicToggle(_ id: BlockID?) -> Binding<TextProperty?> {
    let raw: Binding<TextProperty?> = bind(id, default: nil as TextProperty?) { engine, block -> TextProperty? in
      let (target, range) = try engine.block.textStyleTarget(block)
      guard try engine.block.canToggleItalicFont(target, in: range) else { return nil }
      return try engine.block.isItalicFont(target, in: range) ? .italic : .inactive
    } setter: { engine, blocks, _, completion in
      for (target, range) in try Self.textStyleTargets(engine, blocks) {
        try engine.block.toggleItalicFont(target, in: range)
      }
      let didChange = !blocks.isEmpty
      return try (completion?(engine, blocks, didChange) ?? false) || didChange
    }
    return inactiveWrapped(raw)
  }

  func bindUnderlineToggle(_ id: BlockID?) -> Binding<TextProperty?> {
    bindDecorationToggle(id, property: .underline, line: .underline) { engine, block, range in
      try engine.block.toggleTextDecorationUnderline(block, in: range)
    }
  }

  func bindStrikethroughToggle(_ id: BlockID?) -> Binding<TextProperty?> {
    bindDecorationToggle(id, property: .strikethrough, line: .strikethrough) { engine, block, range in
      try engine.block.toggleTextDecorationStrikethrough(block, in: range)
    }
  }

  func bindLetterCase(_ id: BlockID?) -> Binding<TextCase?> {
    bind(id, default: nil as TextCase?) { engine, block -> TextCase? in
      let (target, range) = try engine.block.textStyleTarget(block)
      return try engine.block.getTextCases(target, in: range).first ?? .normal
    } setter: { engine, blocks, value, completion in
      guard let value else { return false }
      var didChange = false
      for (target, range) in try Self.textStyleTargets(engine, blocks) {
        let isUniform = try engine.block.getTextCases(target, in: range).allSatisfy { $0 == value }
        guard !isUniform else { continue }
        try engine.block.setTextCase(target, textCase: value, in: range)
        didChange = true
      }
      return try (completion?(engine, blocks, didChange) ?? false) || didChange
    }
  }

  func bindScriptStyle(_ id: BlockID?) -> Binding<ScriptStyle?> {
    bind(id, default: nil as ScriptStyle?) { engine, block -> ScriptStyle? in
      let (target, range) = try engine.block.textStyleTarget(block)
      return try engine.block.getTextScriptStyles(target, in: range).first ?? .normal
    } setter: { engine, blocks, value, completion in
      guard let value else { return false }
      var didChange = false
      for (target, range) in try Self.textStyleTargets(engine, blocks) {
        let isUniform = try engine.block.getTextScriptStyles(target, in: range).allSatisfy { $0 == value }
        guard !isUniform else { continue }
        try engine.block.setTextScriptStyle(target, scriptStyle: value, in: range)
        didChange = true
      }
      return try (completion?(engine, blocks, didChange) ?? false) || didChange
    }
  }

  /// Whether the effective text range has more than one horizontal scale, so the stepper shows no single value.
  func hasMixedTextHorizontalScales(_ id: BlockID?) -> Bool {
    guard let engine, let id, let target = try? engine.block.textStyleTarget(id) else { return false }
    return ((try? engine.block.getTextHorizontalScales(target.block, in: target.range).count) ?? 0) > 1
  }

  /// The highlight colors of the range that a swatch draws. A spot color has no `CGColor`, so a swatch leaves it out.
  func textHighlightColors(_ id: BlockID?) -> [CGColor] {
    guard let id else { return [] }
    return get(id) { engine, block in
      try Self.textHighlightColors(engine, block).compactMap(\.cgColor)
    } ?? []
  }

  /// Whether every character of the range has its highlight on. Setting turns the highlight of the range on or off,
  /// and keeps its color.
  func bindTextHighlightEnabled(_ id: BlockID?) -> Binding<Bool> {
    bind(id, default: false) { engine, block in
      try Self.textHighlightEnabled(engine, block) == [true]
    } setter: { engine, blocks, isEnabled, completion in
      var didChange = false
      for (target, range) in try Self.textStyleTargets(engine, blocks) {
        guard try engine.block.getTextBackgroundColorEnabled(target, in: range) != [isEnabled] else { continue }
        try engine.block.setTextBackgroundColorEnabled(target, enabled: isEnabled, in: range)
        didChange = true
      }
      return try (completion?(engine, blocks, didChange) ?? false) || didChange
    }
  }

  /// Whether only some characters of the range have their highlight on.
  func isTextHighlightPartlyEnabled(_ id: BlockID?) -> Bool {
    guard let id else { return false }
    return get(id) { engine, block in
      try Self.textHighlightEnabled(engine, block).count > 1
    } ?? false
  }

  /// The highlight colors of the range, also of characters whose highlight is off. Visible colors come first, so the
  /// color well of a partly highlighted range shows its highlight. A spot highlight has no `CGColor`, so a range with
  /// only spot highlights reads as no color, which the picker writes back as no change. Setting applies the first color
  /// to the range and turns its highlight on.
  func bindTextHighlightColors(_ id: BlockID?) -> Binding<[CGColor]> {
    bind(id, default: [], getter: { engine, block -> [CGColor] in
      let colors = try Self.textHighlightColors(engine, block).compactMap(\.cgColor)
      return colors.filter { $0.alpha > 0 } + colors.filter { $0.alpha == 0 }
    }, setter: { engine, blocks, value, completion in
      guard let first = value.first else { return false }
      let didChange = try Self.setTextHighlight(engine, blocks, cgColor: first)
      return try (completion?(engine, blocks, didChange) ?? false) || didChange
    }, completion: nil)
  }

  private static func textHighlightColors(_ engine: Engine, _ block: DesignBlockID) throws -> [Color] {
    let (target, range) = try engine.block.textStyleTarget(block)
    return try engine.block.getTextBackgroundColors(target, in: range)
  }

  private static func textHighlightEnabled(_ engine: Engine, _ block: DesignBlockID) throws -> [Bool] {
    let (target, range) = try engine.block.textStyleTarget(block)
    return try engine.block.getTextBackgroundColorEnabled(target, in: range)
  }

  /// Writes `cgColor` to the range and turns its highlight on. The picker writes back the `CGColor` that it read, so a
  /// stored color with that `CGColor` is written instead and keeps its color space. A range is unchanged only while
  /// every character has its highlight on with that color, otherwise a tap on the kept color after None does nothing.
  private static func setTextHighlight(_ engine: Engine, _ blocks: [DesignBlockID], cgColor: CGColor) throws -> Bool {
    guard let picked = Color(cgColor: cgColor) else { return false }
    var didChange = false
    for (target, range) in try textStyleTargets(engine, blocks) {
      let colors = try engine.block.getTextBackgroundColors(target, in: range)
      let color = colors.first { isUnchanged($0, color: picked, cgColor: cgColor) } ?? picked
      let isOn = try engine.block.getTextBackgroundColorEnabled(target, in: range) == [true]
      guard !isOn || colors != [color] else { continue }
      try engine.block.setTextBackgroundColor(target, color: color, in: range)
      didChange = true
    }
    return didChange
  }

  /// Inserts a soft hyphen (U+00AD) at the text cursor, replacing the selection, and puts the cursor after it.
  func insertSoftHyphen(_ id: BlockID?) {
    guard let engine, let id else { return }
    do {
      guard let range = try engine.block.getTextCursorRange() else { return }
      let text = try engine.block.getString(id, property: "text/text")
      let offset = text.distance(from: text.startIndex, to: range.lowerBound)
      try engine.block.replaceText(id, text: "\u{00AD}", in: range)
      // The soft hyphen is one grapheme of its own, so the cursor moves one grapheme past the insert.
      let updated = try engine.block.getString(id, property: "text/text")
      let cursor = updated.index(updated.startIndex, offsetBy: offset + 1)
      try engine.block.setTextCursorRange(cursor ..< cursor)
      try engine.editor.addUndoStep()
    } catch {
      handleError(error)
    }
  }

  func bindListStyle(_ id: BlockID?) -> Binding<IMGLYEngine.ListStyle?> {
    bind(id, default: nil as IMGLYEngine.ListStyle?) { engine, block -> IMGLYEngine.ListStyle? in
      try engine.block.resolveTextListStyle(block)
    } setter: { engine, blocks, value, completion in
      guard let value else { return false }
      let cursorRange = try engine.block.getTextCursorRange()
      let changed = try blocks.filter { block in
        let indices = try engine.block.getTextParagraphIndices(block, in: cursorRange)
        guard !indices.isEmpty else { return false }
        return try indices.contains {
          try engine.block.getTextListStyle(block, paragraphIndex: $0) != value
        }
      }
      try changed.forEach { block in
        let indices = try engine.block.getTextParagraphIndices(block, in: cursorRange)
        try indices.forEach { index in
          try engine.block.setTextListStyle(block, listStyle: value, paragraphIndex: index)
        }
      }
      let didChange = !changed.isEmpty
      return try (completion?(engine, blocks, didChange) ?? false) || didChange
    }
  }

  private func bindDecorationToggle(
    _ id: BlockID?,
    property: TextProperty,
    line: TextDecorationLine,
    toggle: @escaping @MainActor (Engine, DesignBlockID, Range<String.Index>?) throws -> Void,
  ) -> Binding<TextProperty?> {
    let raw: Binding<TextProperty?> = bind(id, default: nil as TextProperty?) { engine, block -> TextProperty? in
      let (target, range) = try engine.block.textStyleTarget(block)
      let decorations = try engine.block.getTextDecorations(target, in: range)
      let allDecorated = !decorations.isEmpty && decorations.allSatisfy { $0.line.contains(line) }
      return allDecorated ? property : .inactive
    } setter: { engine, blocks, _, completion in
      for (target, range) in try Self.textStyleTargets(engine, blocks) {
        try toggle(engine, target, range)
      }
      let didChange = !blocks.isEmpty
      return try (completion?(engine, blocks, didChange) ?? false) || didChange
    }
    return inactiveWrapped(raw)
  }

  /// Wraps a toggle binding so ``GenericPropertyButton`` deselecting to `nil` re-applies `.inactive`,
  /// which fires the setter (a plain `nil` would otherwise be a no-op).
  private func inactiveWrapped(_ raw: Binding<TextProperty?>) -> Binding<TextProperty?> {
    Binding<TextProperty?>(
      get: { raw.wrappedValue },
      set: { raw.wrappedValue = $0 ?? .inactive },
    )
  }

  // swiftlint:disable cyclomatic_complexity
  /// Create `SelectionColor` bindings categorized by block names for a given set of `selectionColors`.
  func bind(_ selectionColors: SelectionColors,
            completion: PropertyCompletion? = Completion.addUndoStep) -> [(name: String, colors: [SelectionColor])] {
    selectionColors.sorted.map { name, colors in
      let colors = colors.map { color in
        SelectionColor(color: color, binding: .init {
          // Assume all properties and valid blocks assigned to the selection color still share the same color.
          // Otherwise the first found visible color is returned.
          guard let engine = self.engine, let properties = selectionColors[name, color] else {
            return color
          }

          for (property, blocks) in properties {
            let validBlock = blocks.first { id in
              let isEnabled: Bool = {
                guard let enabledProperty = property.enabled else {
                  return false
                }
                do {
                  return try engine.block.get(id, property: enabledProperty)
                } catch {
                  self.handleErrorWithTask(error)
                  return false
                }
              }()
              return engine.block.isValid(id) && isEnabled
            }

            if let validBlock {
              // If the property is set to solid fill color we need to
              // check for gradient color as well.
              if property == .key(.fillSolidColor), self.isGradientFill(validBlock) {
                if let engine = self.engine, let colorStops: [GradientColorStop] = try? engine.block.get(
                  validBlock,
                  .fill,
                  property: .key(.fillGradientColors),
                ), let color = colorStops.first?.color.cgColor {
                  return color
                }
              } else {
                if let value: CGColor = self.get(validBlock, property: property) {
                  return value
                }
              }
            }
          }

          // No valid block found.
          return color
        } set: { value, _ in
          guard let properties = selectionColors[name, color] else {
            return
          }
          for (property, ids) in properties {
            var gradientIDs: [DesignBlockID] = []
            for id in ids where self.isGradientFill(id) {
              gradientIDs.append(id)
            }
            _ = self.set(gradientIDs, .fill, property: .key(.type), value: ColorFillType.solid, completion: nil)
            _ = self.set(ids, property: property, value: value,
                         setter: Setter.set(overrideScopes: [.key(.fillChange), .key(.strokeChange)]),
                         completion: completion)
          }
        })
      }

      return (name: name, colors: colors)
    }
  }

  // swiftlint:enable cyclomatic_complexity

  /// Create a `property` `Binding` for a block `id`. The `defaultValue` will be used as fallback if the property
  /// cannot be resolved.
  func bind<T: MappedType>(_ id: BlockID?, _ propertyBlock: PropertyBlock? = nil,
                           property: Property, default defaultValue: T,
                           getter: @escaping PropertyGetter<T> = Getter.get(),
                           setter: @escaping PropertySetter<T> = Setter.set(),
                           completion: PropertyCompletion? = Completion.addUndoStep) -> Binding<T> {
    .init {
      guard let id, let value: T = self.get(id, propertyBlock, property: property, getter: getter) else {
        return defaultValue
      }
      return value
    } set: { value, _ in
      guard let id else {
        return
      }
      _ = self.set(self.blocks(for: id, propertyBlock), propertyBlock, property: property, value: value,
                   setter: setter, completion: completion)
    }
  }

  /// Create a propertyless `Binding` for a block `id`. The `defaultValue` will be used as fallback if the property
  /// cannot be resolved.
  func bind<T>(_ id: BlockID?, default defaultValue: T,
               getter: @escaping RawGetter<T>,
               setter: @escaping RawSetter<T>,
               completion: PropertyCompletion? = Completion.addUndoStep) -> Binding<T> {
    .init {
      guard let id, let value: T = self.get(id, getter: getter) else {
        return defaultValue
      }
      return value
    } set: { value, _ in
      guard let id else {
        return
      }
      _ = self.set(self.blocks(for: id), value: value, setter: setter, completion: completion)
    }
  }

  /// Create a `property` `Binding` for a block `id`. The value `nil` will be used as fallback if the property
  /// cannot be resolved.
  func bind<T: MappedType>(_ id: BlockID?, _ propertyBlock: PropertyBlock? = nil,
                           property: Property,
                           getter: @escaping PropertyGetter<T> = Getter.get(),
                           setter: @escaping PropertySetter<T> = Setter.set(),
                           completion: PropertyCompletion? = Completion.addUndoStep) -> Binding<T?> {
    .init {
      // Several blocks with different values show no value, so the control can show Mixed.
      guard let id, !self.isMixed(id, propertyBlock, property: property) else {
        return nil
      }
      return self.get(id, propertyBlock, property: property, getter: getter)
    } set: { value, _ in
      guard let value, let id else {
        return
      }
      _ = self.set(self.blocks(for: id, propertyBlock), propertyBlock, property: property, value: value,
                   setter: setter, completion: completion)
    }
  }

  /// Create a propertyless `Binding` for a block `id`. The value `nil` will be used as fallback if the property
  /// cannot be resolved.
  func bind<T>(_ id: BlockID?,
               getter: @escaping RawGetter<T>,
               setter: @escaping RawSetter<T>,
               completion: PropertyCompletion? = Completion.addUndoStep) -> Binding<T?> {
    .init {
      guard let id else {
        return nil
      }
      return self.get(id, getter: getter)
    } set: { value, _ in
      guard let value, let id else {
        return
      }
      _ = self.set(self.blocks(for: id), value: value, setter: setter, completion: completion)
    }
  }

  func addUndoStep() {
    do {
      try engine?.editor.addUndoStep()
    } catch {
      handleError(error)
    }
  }

  typealias PropertyGetter<T: MappedType> = @MainActor (
    _ engine: Engine,
    _ block: DesignBlockID,
    _ propertyBlock: PropertyBlock?,
    _ property: Property,
  ) throws -> T

  typealias RawGetter<T> = @MainActor (
    _ engine: Engine,
    _ block: DesignBlockID,
  ) throws -> T

  enum Getter {
    static func get<T: MappedType>() -> Interactor.PropertyGetter<T> {
      { engine, block, propertyBlock, property in
        try engine.block.get(block, propertyBlock, property: property)
      }
    }

    /// Reads the first horizontal scale of the effective text range in percent. The engine stores a factor.
    static func textHorizontalScalePercent() -> Interactor.PropertyGetter<Float> {
      { engine, block, _, _ in
        let (target, range) = try engine.block.textStyleTarget(block)
        return try (engine.block.getTextHorizontalScales(target, in: range).first ?? 1) * 100
      }
    }

    /// Reads the size the text is laid out at. A caption keeps its size in its text runs, and the engine
    /// reads a run's size in preference to the block property, so the property on its own reports a stale
    /// value. Empty text has no runs to read, so it falls back to the property.
    static func textFontSize() -> Interactor.PropertyGetter<Float> {
      { engine, block, propertyBlock, property in
        try engine.block.getTextFontSizes(block).first
          ?? engine.block.get(block, propertyBlock, property: property)
      }
    }

    /// Reads the line height of the first paragraph at the text cursor, or of the first paragraph outside text
    /// editing. A paragraph can have its own line height, which `text/lineHeight` does not report. A later linked
    /// block that shows no text has no paragraph, and the engine refuses paragraph 0 for it, so it reads the block
    /// value.
    static func textLineHeight() -> Interactor.PropertyGetter<Float> {
      { engine, block, propertyBlock, property in
        let paragraphs = try engine.block.getTextParagraphIndices(block, in: engine.block.textCursorRange(of: block))
        guard let paragraph = paragraphs.first else {
          return try engine.block.get(block, propertyBlock, property: property)
        }
        return try engine.block.getTextLineHeight(block, paragraphIndex: paragraph)
      }
    }
  }

  typealias PropertySetter<T: MappedType> = @MainActor (
    _ engine: Engine,
    _ blocks: [DesignBlockID],
    _ propertyBlock: PropertyBlock?,
    _ property: Property,
    _ value: T,
    _ completion: PropertyCompletion?,
  ) throws -> Bool

  typealias RawSetter<T> = @MainActor (
    _ engine: Engine,
    _ blocks: [DesignBlockID],
    _ value: T,
    _ completion: PropertyCompletion?,
  ) throws -> Bool

  @MainActor
  enum Setter {
    static func set<T: MappedType>() -> Interactor.PropertySetter<T> {
      { engine, blocks, propertyBlock, property, value, completion in
        let didChange = try engine.block.set(blocks, propertyBlock, property: property, value: value)
        return try (completion?(engine, blocks, didChange) ?? false) || didChange
      }
    }

    static func set<T: MappedType>(overrideScope: Scope) -> Interactor.PropertySetter<T> {
      set(overrideScopes: [overrideScope])
    }

    static func set<T: MappedType>(overrideScopes: Set<Scope>) -> Interactor.PropertySetter<T> {
      { engine, blocks, propertyBlock, property, value, completion in
        let didChange = try engine.block.overrideAndRestore(blocks, scopes: overrideScopes) {
          try engine.block.set($0, propertyBlock, property: property, value: value)
        }
        return try (completion?(engine, blocks, didChange) ?? false) || didChange
      }
    }

    /// Writes a percent as a horizontal scale factor to the effective text range. The scale is a text-run
    /// attribute with no block property, so a property write does not reach it.
    static func textHorizontalScalePercent() -> Interactor.PropertySetter<Float> {
      { engine, blocks, _, _, value, completion in
        let scale = value / 100
        var didChange = false
        for (target, range) in try Interactor.textStyleTargets(engine, blocks) {
          guard try engine.block.getTextHorizontalScales(target, in: range) != [scale] else { continue }
          try engine.block.setTextHorizontalScale(target, scale: scale, in: range)
          didChange = true
        }
        return try (completion?(engine, blocks, didChange) ?? false) || didChange
      }
    }

    /// Writes the size through the text API instead of the block property. A caption's size lives in its
    /// text runs, which the engine reads in preference to `text/fontSize`, so a property write leaves the
    /// caption looking unchanged. Passing no subrange updates the runs, the block property and the
    /// caption's sibling sync in a single call — matching what the style presets and web both do.
    static func textFontSize() -> Interactor.PropertySetter<Float> {
      { engine, blocks, _, _, value, completion in
        var didChange = false
        for block in blocks {
          guard try engine.block.getTextFontSizes(block).first != value else { continue }
          try engine.block.setTextFontSize(block, fontSize: value)
          didChange = true
        }
        return try (completion?(engine, blocks, didChange) ?? false) || didChange
      }
    }

    /// Writes the line height to the paragraphs at the text cursor, or to every paragraph outside text editing. A
    /// write of `text/lineHeight` leaves a paragraph with its own line height unchanged. A later linked block that
    /// shows no text has no paragraph, so outside text editing it compares the block value.
    static func textLineHeight() -> Interactor.PropertySetter<Float> {
      { engine, blocks, propertyBlock, property, value, completion in
        let cursorRange = try engine.block.getTextCursorRange()
        var didChange = false
        for block in blocks {
          let paragraphs = try engine.block.getTextParagraphIndices(block, in: cursorRange)
          let lineHeights: [Float] = if paragraphs.isEmpty, cursorRange == nil {
            try [engine.block.get(block, propertyBlock, property: property)]
          } else {
            try paragraphs.map { try engine.block.getTextLineHeight(block, paragraphIndex: $0) }
          }
          guard lineHeights.contains(where: { $0 != value }) else { continue }
          if cursorRange == nil {
            // Without a paragraph index, the engine also clears each paragraph's own line height.
            try engine.block.setTextLineHeight(block, lineHeight: value)
          } else {
            for paragraph in paragraphs {
              try engine.block.setTextLineHeight(block, lineHeight: value, paragraphIndex: paragraph)
            }
          }
          didChange = true
        }
        return try (completion?(engine, blocks, didChange) ?? false) || didChange
      }
    }
  }

  typealias PropertyCompletion = @MainActor (
    _ engine: Engine,
    _ blocks: [DesignBlockID],
    _ didChange: Bool,
  ) throws -> Bool

  @MainActor
  enum Completion {
    static let addUndoStep: PropertyCompletion = addUndoStep()

    static func addUndoStep(completion: Interactor.PropertyCompletion? = nil) -> Interactor.PropertyCompletion {
      { engine, blocks, didChange in
        if didChange {
          try engine.editor.addUndoStep()
        }
        return try (completion?(engine, blocks, didChange) ?? false) || didChange
      }
    }

    static func set(_ propertyBlock: PropertyBlock? = nil,
                    property: Property, value: some MappedType,
                    completion: Interactor.PropertyCompletion? = nil) -> Interactor.PropertyCompletion {
      { engine, blocks, didChange in
        let didSet = try engine.block.set(blocks, propertyBlock, property: property, value: value)
        let didChange = didChange || didSet
        return try (completion?(engine, blocks, didChange) ?? false || didChange)
      }
    }
  }

  func enumValues<T: CaseIterable & RawRepresentable>(property: Property) -> [T]
    where T.RawValue == String {
    guard let engine else {
      return []
    }
    do {
      return try engine.block.enumValues(property: property)
    } catch {
      handleErrorWithTask(error)
      return []
    }
  }
}

// MARK: - Constraints

extension Interactor {
  func isAllowed(_ id: BlockID?, scope: ScopeKey) -> Bool {
    guard let engine, let id, engine.block.isValid(id) else {
      return false
    }
    do {
      // The lead block of several blocks allows a change only while every edited block allows it.
      return try blocks(for: id).allSatisfy { try engine.block.isAllowedByScope($0, scope: .init(scope)) }
    } catch {
      handleErrorWithTask(error)
      return false
    }
  }

  /// Whether the block's text is laid out on a path. The engine lays out text on a path as a
  /// single line, so multi-line options (Justify, list style, line height, paragraph spacing,
  /// frame behavior and clipping) have no effect and are disabled.
  func isTextOnPath(_ id: BlockID?) -> Bool {
    guard let id else { return false }
    return get(id) { engine, block in
      try engine.block.getTextOnPath(block) != nil
    } ?? false
  }

  func hasTextDesign(_ id: BlockID?) -> Bool {
    guard let id else { return false }
    return get(id) { engine, block in
      try engine.block.getType(block) == DesignBlockType.text.rawValue &&
        !engine.block.getString(block, property: "text/designPreset").isEmpty
    } ?? false
  }

  func hasTextArtwork(_ id: BlockID?) -> Bool {
    guard let id else { return false }
    return get(id) { engine, block in
      try engine.block.getType(block) == DesignBlockType.text.rawValue && engine.block.getTextArtwork(block) != nil
    } ?? false
  }

  func isAllowed(_ id: BlockID?, _ mode: SheetMode) -> Bool {
    switch mode {
    case .resize:
      (try? engine?.canResizeAllPages()) ?? false
    case .delete:
      isAllowed(id, Action.delete)
    case .duplicate:
      isAllowed(id, Action.duplicate)
    case .editPage, .addPage:
      true
    case .moveUp, .moveDown:
      true
    }
  }

  func isAllowed(_ id: BlockID?, _ action: Action) -> Bool {
    switch action {
    case .toFront, .bringForward, .sendBackward, .toBack:
      let canReorderTrack = if let id, let clip = timelineProperties.dataSource.findClip(id: id),
                               clip.isInBackgroundTrack || Set([.audio, .voiceOver]).contains(clip.clipType) {
        false
      } else {
        true
      }
      return isAllowed(id, scope: .layerMove) && canReorderTrack
    case .duplicate:
      return isAllowed(id, scope: .lifecycleDuplicate)
    case .delete:
      return isAllowed(id, scope: .lifecycleDestroy)
    case .page, .addPage: return true
    case .resetCrop, .flipCrop:
      return isAllowed(id, scope: .layerCrop) || isAllowed(id, scope: .layerClipping)
    }
  }
}

// MARK: - Page templates

extension Interactor {
  static let pageTemplateMimeType = "application/ubq-page-template"

  /// The asset sources whose assets are page templates.
  var pageTemplateSourceIDs: [String] {
    guard let engine else { return [] }
    return engine.asset.findAllSources().filter {
      (try? engine.asset.getSupportedMIMETypes(sourceID: $0).contains(Self.pageTemplateMimeType)) ?? false
    }
  }

  /// Opens the library of page templates. The template that the user taps is inserted at `index` among the pages.
  func openPageTemplateLibrary(insertAt index: Int) {
    let sourceIDs = pageTemplateSourceIDs
    guard !sourceIDs.isEmpty else { return }
    pageTemplateInsertIndex = index
    send(.openSheet(type: .libraryAdd(.imgly.localized("ly_img_editor_asset_library_title_page_templates")) {
      for sourceID in sourceIDs {
        AssetLibrarySource.image(
          .title(.imgly.localized("ly_img_editor_asset_library_section_page_templates")),
          source: .init(id: sourceID),
        )
      }
    }))
  }

  private func insertPageTemplate(_ asset: AssetResult, at index: Int) {
    pageTemplateInsertIndex = nil
    sheet.isPresented = false
    guard let engine, let uri = asset.meta?["uri"], let url = URL(string: uri) else {
      handleError(Error(errorDescription: "Invalid page template."))
      return
    }
    isAddingAsset = true
    Task(priority: .userInitiated) {
      defer { isAddingAsset = false }
      do {
        let page = try await engine.addPage(fromTemplate: url, at: index)
        pageOverview.currentPage = page
      } catch {
        handleError(error)
      }
    }
  }
}

// MARK: - AssetLibraryInteractor

extension Interactor: AssetLibraryInteractor {
  // A query of a remote source waits on the network, so it holds only `AssetAPI`. Otherwise the wait keeps the
  // `Engine` alive after the editor closes.
  @_spi(Internal) public func findAssets(sourceID: String, query: AssetQueryData) async throws -> AssetQueryResult {
    guard let asset = engine?.asset else {
      throw Error(errorDescription: "Engine unavailable.")
    }
    return try await asset.findAssets(sourceID: sourceID, query: query)
  }

  @_spi(Internal) public func getGroups(sourceID: String) async throws -> [String] {
    guard let asset = engine?.asset else {
      throw Error(errorDescription: "Engine unavailable.")
    }
    return try await asset.getGroups(sourceID: sourceID)
  }

  @_spi(Internal) public func getCredits(sourceID: String) -> AssetCredits? {
    engine?.asset.getCredits(sourceID: sourceID)
  }

  @_spi(Internal) public func getLicense(sourceID: String) -> AssetLicense? {
    engine?.asset.getLicense(sourceID: sourceID)
  }

  @_spi(Internal) public func addAsset(to sourceID: String, asset: AssetDefinition) async throws -> AssetDefinition {
    guard let engine else {
      throw Error(errorDescription: "Engine unavailable.")
    }
    let asset = try await config.callbacks.onUpload(engine, sourceID, asset)
    try engine.asset.addAsset(to: sourceID, asset: asset)
    return asset
  }

  @_spi(Internal) public func registeredImageCodecs() -> [ImageCodecDescriptor] {
    (try? engine?.editor.unstable_getRegisteredImageCodecs()) ?? []
  }

  @_spi(Internal) public func uploadAsset(to sourceID: String, asset: AssetUpload) async throws -> AssetResult {
    do {
      let asset = try await Self.uploadAsset(interactor: self, engine: engine, to: sourceID, asset: asset)
      if !isAddingCameraRecording {
        assetTapped(sourceID: sourceID, asset: asset)
      }
      return asset
    } catch {
      handleError(error)
      throw error
    }
  }

  // swiftlint:disable:next cyclomatic_complexity
  @_spi(Internal) public func assetTapped(sourceID: String, asset: AssetResult) {
    guard let engine else {
      return
    }
    if let index = pageTemplateInsertIndex, asset.meta?["mimeType"] == Self.pageTemplateMimeType {
      insertPageTemplate(asset, at: index)
      return
    }
    isAddingAsset = true
    sheet.isPresented = false

    Task(priority: .userInitiated) {
      defer { isAddingAsset = false }
      do {
        let isTextDesign = asset.isTextDesign(sourceID: sourceID)
        if sheet.isReplacing, let id = selection?.blocks.first {
          if isTextDesign {
            do {
              try await engine.asset.applyToBlock(sourceID: sourceID, assetResult: asset, block: id)
              try engine.editor.addUndoStep()
            } catch let error as EngineError where error.catalogCode == .asyncOperationCancelled {
              return
            }
            return
          }
          let oldDuration = try engine.block.getDuration(id)

          // If replacing GIFs/looping videos with non-looping videos
          // we need to set the properties for the fill based on the new\
          // asset. This will be part of the engine later.
          if try engine.block.supportsFill(id), let fillID = try engine.block.getFill(id) {
            if try engine.block.supportsPlaybackControl(fillID) {
              if let looping = asset.looping {
                try engine.block.setLooping(fillID, looping: looping)
              } else {
                try engine.block.setLooping(fillID, looping: false)
              }
            }
          }
          if let kind = asset.blockKind {
            try engine.block.setKind(id, kind: kind)
          }

          try await engine.asset.applyToBlock(sourceID: sourceID, assetResult: asset, block: id)
          if sheet.content == .sticker {
            try engine.block.overrideAndRestore(id, scope: .key(.layerCrop)) {
              try engine.block.setContentFillMode($0, mode: .contain)
            }
          }
          if try engine.editor.getRole() == "Adopter" {
            try engine.block.setPlaceholderEnabled(id, enabled: false)
          }
          try engine.editor.addUndoStep()

          // In the future, this may be set by the default implementation.
          if let artist = asset.artist,
             let title = asset.title {
            try engine.block.setMetadata(id, key: "name", value: "\(artist) · \(title)")
          } else if let label = asset.label {
            try engine.block.setMetadata(id, key: "name", value: label)
          }

          var trimID = id
          if try engine.block.supportsFill(id), let fillID = try engine.block.getFill(id) {
            let fillType = try engine.block.getType(fillID)
            if fillType == FillType.video.rawValue {
              try await engine.block.forceLoadAVResource(fillID)
              let newFootageDuration = try engine.block.getAVResourceTotalDuration(fillID)
              try engine.block.setDuration(id, duration: min(newFootageDuration, oldDuration))
            }
            trimID = fillID
          } else if try engine.block.getType(id) == BlockType.audio.rawValue {
            try await engine.block.forceLoadAVResource(id)
            let newFootageDuration = try engine.block.getAVResourceTotalDuration(id)
            try engine.block.setDuration(id, duration: min(newFootageDuration, oldDuration))
          }

          // When replacing a block, we need to reset its trim properties.
          if try engine.block.supportsTrim(trimID) {
            try? engine.block.setTrimOffset(trimID, offset: .zero)
            if let newDuration = try? engine.block.getDuration(id) {
              try? engine.block.setTrimLength(trimID, length: newDuration)
            }
          }
        } else {
          let addToBackgroundTrack = sheet.content == .clip
          let parent = isTextDesign ? try engine.scene.getCurrentPage() : nil
          let placement = AssetPlacement(parent: parent)

          if let id = try await engine.asset.apply(sourceID: sourceID, assetResult: asset, placement: placement) {
            guard let pageID = try engine.scene.getCurrentPage() else { return }
            // The layout can finish after a page switch. Keep the engine's original placement in that case.
            if isTextDesign, try engine.block.getParent(id) != pageID {
              if let label = asset.label {
                try engine.block.setMetadata(id, key: "name", value: label)
              }
              return
            }

            let minClipDuration: TimeInterval = 1
            var placementOffset = SIMD2<Float>.zero

            if addToBackgroundTrack {
              createBackgroundTrackIfNeeded()
              guard let backgroundTrack = timelineProperties.backgroundTrack else {
                handleError(
                  Error(errorDescription: "No Background Track."),
                )
                return
              }
              // Append to background track and configure
              try engine.block.appendChild(to: backgroundTrack, child: id)
              try engine.block.fillParent(id)

              // Make sure to put the playhead on the added track and not slightly before it due to floating-point
              // precision issues.
              let epsilon = 0.0001
              try engine.block.setPlaybackTime(pageID, time: engine.block.getTimeOffset(id) + epsilon)
            } else {
              // Append to page
              try engine.block.appendChild(to: pageID, child: id)
              placementOffset = try placeAddedBlock(id)

              // Set time properties — harmless for design blocks (properties stored but not used)
              let playbackTime = try engine.block.getPlaybackTime(pageID)
              let totalDuration = try engine.block.getDuration(pageID)

              // Prevent inserting at the very end of the timeline
              var clampedOffset = max(0, min(playbackTime, totalDuration - minClipDuration))

              if let blockType = try? engine.block.getType(id),
                 blockType == BlockType.audio.rawValue {
                // Always insert audio at the beginning
                clampedOffset = 0
              }

              // Set the time offset
              try engine.block.setTimeOffset(id, offset: clampedOffset)
            }

            if let duration = asset.duration {
              try engine.block.setDuration(id, duration: duration)
            }

            // In the future, this may be set by the default implementation.
            if let artist = asset.artist,
               let title = asset.title {
              try engine.block.setMetadata(id, key: "name", value: "\(artist) · \(title)")
            } else if let label = asset.label {
              try engine.block.setMetadata(id, key: "name", value: label)
            }

            if try engine.block.supportsFill(id), let fillID = try engine.block.getFill(id) {
              let fillType = try engine.block.getType(fillID)
              if fillType == FillType.video.rawValue {
                // Wait for the video data to load
                try await engine.block.forceLoadAVResource(fillID)
              }
            } else if try engine.block.getType(id) == BlockType.audio.rawValue {
              // Prevent audio blocks from being considered in the z-index reordering
              try engine.block.setAlwaysOnTop(id, enabled: true)

              // Wait for the audio data to load
              try await engine.block.forceLoadAVResource(id)
              if asset.duration == nil {
                let duration = try min(engine.block.getDuration(id), engine.block.getAVResourceTotalDuration(id))
                try engine.block.setDuration(id, duration: duration)
              }

              try engine.block.setLooping(id, looping: false)
            }

            if ProcessInfo.isUITesting {
              try engine.block.setPositionX(id, value: 15)
              try engine.block.setPositionY(id, value: 5)
            }
            if !addToBackgroundTrack {
              placeAgainAfterFontsLoad(id, on: pageID, offset: placementOffset)
            }
          }
        }
      } catch {
        handleError(error)
      }
    }
  }

  /// A text measures with a fallback font until its own font loads, so the editor shows the block at once and centers
  /// it again with its final size. Any change that the user makes before, or a page change, keeps the block in place.
  private func placeAgainAfterFontsLoad(_ id: DesignBlockID, on page: DesignBlockID, offset: SIMD2<Float>) {
    guard let placed = try? position(of: id) else { return }
    let changesBefore = historyChanges
    Task {
      do {
        guard try await loadTextFonts(of: id) else { return }
        // The add's undo step arrives as one history change, in the update after the add or later.
        for _ in 0 ..< 60 where historyChanges == changesBefore {
          try await Task.sleep(for: .milliseconds(16))
        }
        // A second change is the user's, and the move must not join it.
        guard historyChanges == changesBefore + 1, let engine, engine.block.isValid(id),
              try position(of: id) == placed, editMode != .text,
              try engine.scene.getCurrentPage() == page else { return }
        // The add's step is the last one, so the move joins it, and an undo of the user's next edit keeps the block
        // centered.
        try engine.editor.removeUndoStep()
        // A move that throws, such as for a page panned off the screen, must not lose the add's step.
        defer { try? engine.editor.addUndoStep() }
        if ProcessInfo.isUITesting {
          try engine.block.setPositionX(id, value: 15)
          try engine.block.setPositionY(id, value: 5)
        } else {
          try centerOnVisiblePage(id, offset: offset)
        }
      } catch {
        handleError(error)
      }
    }
  }

  private func position(of id: DesignBlockID) throws -> [Float] {
    guard let engine else { return [] }
    return try [engine.block.getPositionX(id), engine.block.getPositionY(id)]
  }

  /// Loads the fonts of `id` and of the texts it groups, and returns whether it holds a text. A font that fails to load
  /// keeps the fallback size.
  private func loadTextFonts(of id: DesignBlockID) async throws -> Bool {
    guard let engine else { return false }
    let texts = try ([id] + engine.block.getChildren(id)).filter {
      try engine.block.getType($0) == DesignBlockType.text.rawValue
    }
    // An empty list loads every block.
    guard !texts.isEmpty else { return false }
    try? await engine.block.forceLoadResources(texts)
    return true
  }

  /// Centers an added `id` on the part of the page that the screen shows, with a random offset of up to 8 % of that
  /// part, as the engine's default placement does, so that blocks added one after another do not stack. Returns the
  /// offset as a fraction of the shown part.
  func placeAddedBlock(_ id: DesignBlockID) throws -> SIMD2<Float> {
    guard let engine else { return .zero }
    let camera = try engine.getCamera()
    let pixelRatio: Float = try engine.block.get(camera, property: .key(.cameraPixelRatio))
    let cameraWidth: Float = try engine.block.get(camera, property: .key(.cameraResolutionWidth)) / pixelRatio
    let pageWidth = try Float(engine.block.getScreenSpaceBoundingBox(containing: [engine.getPage(page)]).width)
    // Scale before the centering, otherwise the offset is clamped to the size before the scale.
    if pageWidth > cameraWidth {
      try engine.block.scale(id, to: cameraWidth / pageWidth, anchorX: 0.5, anchorY: 0.5)
    }
    let offset = SIMD2<Float>.random(in: -0.08 ... 0.08)
    try centerOnVisiblePage(id, offset: offset)
    return offset
  }

  /// Centers `id` on the part of the current page that the screen shows, moved by `offset` times the size of that part.
  /// The offset shrinks so that `id` stays inside the shown part, and a block larger than the shown part stays
  /// centered.
  private func centerOnVisiblePage(_ id: DesignBlockID, offset: SIMD2<Float>) throws {
    guard let engine else { return }
    let camera = try engine.getCamera()
    let width = try engine.block.getFrameWidth(id)
    let height = try engine.block.getFrameHeight(id)

    let pixelRatio: Float = try engine.block.get(camera, property: .key(.cameraPixelRatio))
    let cameraWidth: Float = try engine.block.get(camera, property: .key(.cameraResolutionWidth)) / pixelRatio
    let cameraHeight: Float = try engine.block.get(camera, property: .key(.cameraResolutionHeight)) / pixelRatio

    let screenRect = CGRect(x: 0, y: 0, width: Int(cameraWidth), height: Int(cameraHeight))
    let pageRect = try engine.block.getScreenSpaceBoundingBox(containing: [engine.getPage(page)])

    let visiblePageRect = pageRect.intersection(screenRect)
    try engine.block.setPositionXMode(id, mode: .absolute)
    try engine.block.setPositionYMode(id, mode: .absolute)

    let size = SIMD2(width, height)
    let visibleSize = try SIMD2(
      engine.pointToCanvasUnit(visiblePageRect.size.width),
      engine.pointToCanvasUnit(visiblePageRect.size.height),
    )
    let visibleOrigin = try SIMD2(
      engine.pointToCanvasUnit(visiblePageRect.origin.x - pageRect.origin.x),
      engine.pointToCanvasUnit(visiblePageRect.origin.y - pageRect.origin.y),
    )
    let slack = pointwiseMax(.zero, (visibleSize - size) / 2)
    let shift = (offset * visibleSize).clamped(lowerBound: -slack, upperBound: slack)
    let position = visibleOrigin + (visibleSize - size) / 2 + shift
    try engine.block.setPositionX(id, value: position.x)
    try engine.block.setPositionY(id, value: position.y)
  }
}

// MARK: - Resizing

extension Interactor {
  func applyResizeAsset(sourceID: String, asset: AssetResult, to id: DesignBlockID?) {
    if asset.payload?.transformPreset == .contentAspectRatio, !canRevertToOriginalRatio(id) {
      return
    }
    func resizePages() async throws {
      let pages = try engine?.getSortedPages()
      let scene = try engine?.scene.get()
      if let engine, let pages, let scene {
        // Temporarily disable camera clamping as otherwise the page carousel breaks
        // while resizing as we cannot batch update the sizes for all pages.
        // Do not temporarily disable the page carousel because this leads to
        // visual bugs. It will be reapplied with the next zoom update.
        try disableCameraClamping()

        // Main-actor tasks, not a task group: the region-based isolation checker cannot check a group whose
        // children run on the main actor. The applies still overlap at their awaits, and their errors stay ignored.
        let applies = pages.map { page in
          Task { @MainActor in
            try await engine.asset.applyToBlock(sourceID: sourceID, assetResult: asset, block: page)
          }
        }
        for apply in applies {
          _ = await apply.result
        }

        try applyTransformPresetSceneProperties(engine: engine, scene: scene, asset: asset, blockID: id)

        updateZoom(
          for: .pageSizeChanged,
          with: (zoomModel.defaultInsets, zoomModel.canvasHeight, zoomModel.padding),
        )
        isResizingPages = true
      }
    }

    Task(priority: .userInitiated) {
      do {
        if let id, let type = try engine?.block.getType(id) {
          if type == DesignBlockType.page.rawValue {
            try await resizePages()
          } else {
            try await engine?.asset.applyToBlock(sourceID: sourceID, assetResult: asset, block: id)
          }
        } else {
          try await resizePages()
        }
        try engine?.editor.addUndoStep()
      } catch {
        handleError(error)
      }
    }
  }

  /// A `nil` side keeps the size of each page on that side, for pages whose sizes differ.
  func resizePages(
    width: CGFloat?,
    height: CGFloat?,
    designUnit: DesignUnit,
    fontUnit: FontUnit? = nil,
    dpi: CGFloat,
    pixelScale: CGFloat,
    aspect: CGFloat? = nil,
  ) throws {
    guard let engine, let scene = try engine.scene.get() else { return }
    let resizablePages = try engine.getSortedPages().filter { try isResizablePage($0) }
    guard !resizablePages.isEmpty else { return }
    // Temporarily disable camera clamping as otherwise the page carousel breaks
    // while resizing as we cannot batch update the sizes for all pages.
    // Do not temporarily disable the page carousel because this leads to
    // visual bugs. It will be reapplied with the next zoom update.
    try disableCameraClamping()

    // A `nil` side keeps the size of each page, so only a typed side takes the limits, and 1 stands in for the other.
    let size = Self.pageSize(width: width ?? 1, height: height ?? 1, aspect: aspect, designUnit: designUnit, dpi: dpi)
    let width = width.map { _ in size.width }
    let height = height.map { _ in size.height }
    let previous = try SceneDimensions(engine: engine, scene: scene)
    do {
      // The unit goes first, because the engine converts the sizes with the resolution it has before the change.
      try engine.scene.setDesignUnit(designUnit)
      if let fontUnit {
        try engine.scene.setFontSizeUnit(fontUnit)
      }
      try engine.block.setFloat(scene, property: "scene/pixelScaleFactor", value: Float(pixelScale))
      try engine.block.setFloat(scene, property: "scene/dpi", value: Float(dpi))
      // No single size describes pages whose sizes differ, so the page format stays.
      if let width, let height {
        try engine.block.setFloat(scene, property: "scene/pageDimensions/width", value: width)
        try engine.block.setFloat(scene, property: "scene/pageDimensions/height", value: height)
      }
      // A spread gives the size to each of its pages, and `nil` keeps the size of each page on that side. One call
      // for all pages, because the engine checks each page of a call before it resizes one.
      try engine.block.resizePageSlicesContentAware(resizablePages, width: width, height: height)
    } catch {
      // The engine can still refuse a resizable page, so a refused resize leaves the scene as it was.
      try? previous.restore(engine: engine, scene: scene)
      throw error
    }

    updateZoom(for: .pageSizeChanged, with: (zoomModel.defaultInsets, zoomModel.canvasHeight, zoomModel.padding))

    isResizingPages = true
    try engine.editor.addUndoStep()
  }

  /// A typed page size within the limits of the web editor: each side at least one pixel at `dpi`, so that an image
  /// export keeps a pixel, and at most `Number.MAX_SAFE_INTEGER`. With a locked `aspect` (width / height), the limits
  /// move so that the clamped size keeps the ratio.
  static func pageSize(
    width: CGFloat,
    height: CGFloat,
    aspect: CGFloat?,
    designUnit: DesignUnit,
    dpi: CGFloat,
  ) -> (width: Float, height: Float) {
    let minimum: CGFloat = switch designUnit {
    case .in: 1 / dpi
    case .mm: 25.4 / dpi
    default: 1
    }
    let maximum: CGFloat = 9_007_199_254_740_991
    // A typed height of 0 gives an infinite ratio, so only a finite one moves the limits.
    let limits: (width: (CGFloat, CGFloat), height: (CGFloat, CGFloat)) =
      switch aspect.flatMap({ $0.isFinite && $0 > 0 ? $0 : nil }) {
      case let .some(ratio) where ratio < 1: ((minimum, maximum * ratio), (minimum / ratio, maximum))
      case let .some(ratio): ((minimum * ratio, maximum), (minimum, maximum / ratio))
      case .none: ((minimum, maximum), (minimum, maximum))
      }
    // A NaN, such as the 0 / 0 that the dialog can compute, falls through `min` and `max`, so it takes the minimum.
    func clamp(_ value: CGFloat, _ bounds: (lower: CGFloat, upper: CGFloat)) -> Float {
      Float(value.isNaN ? bounds.lower : min(max(value, bounds.lower), bounds.upper))
    }
    return (clamp(width, limits.width), clamp(height, limits.height))
  }

  /// The scene properties that `resizePages` writes before the engine resizes the pages.
  @MainActor private struct SceneDimensions {
    let designUnit: DesignUnit
    let fontUnit: FontUnit
    let pixelScale: Float
    let dpi: Float
    let width: Float
    let height: Float

    init(engine: Engine, scene: DesignBlockID) throws {
      designUnit = try engine.scene.getDesignUnit()
      fontUnit = try engine.scene.getFontSizeUnit()
      pixelScale = try engine.block.getFloat(scene, property: "scene/pixelScaleFactor")
      dpi = try engine.block.getFloat(scene, property: "scene/dpi")
      width = try engine.block.getFloat(scene, property: "scene/pageDimensions/width")
      height = try engine.block.getFloat(scene, property: "scene/pageDimensions/height")
    }

    func restore(engine: Engine, scene: DesignBlockID) throws {
      // The resolution goes back before the unit, so that the unit converts back with the resolution it converted
      // with. The page dimensions go back last, because the unit change converts them too.
      try engine.block.setFloat(scene, property: "scene/pixelScaleFactor", value: pixelScale)
      try engine.block.setFloat(scene, property: "scene/dpi", value: dpi)
      try engine.scene.setFontSizeUnit(fontUnit)
      try engine.scene.setDesignUnit(designUnit)
      try engine.block.setFloat(scene, property: "scene/pageDimensions/width", value: width)
      try engine.block.setFloat(scene, property: "scene/pageDimensions/height", value: height)
    }
  }

  /// The engine checks every block before it resizes one, so one page that it refuses stops the resize of all pages.
  /// It refuses a page while the page or one of its page slices is transform locked. It does not check the resize
  /// scope here, so a page without that scope stays in the resize.
  private func isResizablePage(_ page: DesignBlockID) throws -> Bool {
    guard let engine else { return false }
    return try ([page] + engine.block.getPageSlices(page)).allSatisfy {
      try !engine.block.isTransformLocked($0)
    }
  }

  /// Applies transform preset scene properties after applying an asset.
  /// This is shared logic used by both crop preset application and force crop.
  func applyTransformPresetSceneProperties(
    engine: Engine,
    scene: DesignBlockID,
    asset: AssetResult,
    blockID: DesignBlockID?,
  ) throws {
    switch asset.payload?.transformPreset {
    case let .fixedSize(width, height, designUnit):
      try engine.block.setFloat(scene, property: "scene/pageDimensions/width", value: width)
      try engine.block.setFloat(scene, property: "scene/pageDimensions/height", value: height)
      try engine.block.setFloat(scene, property: "scene/dpi", value: designUnit == .px ? 72 : 300)
    case .fixedAspectRatio:
      guard let blockID else { return }

      // A template gives the value to each page of a spread, so it holds the size of one page.
      let source = try engine.block.getPageSlices(blockID).first ?? blockID
      let width = try engine.block.getWidth(source)
      let height = try engine.block.getHeight(source)
      try engine.block.setFloat(scene, property: "scene/pageDimensions/width", value: width)
      try engine.block.setFloat(scene, property: "scene/pageDimensions/height", value: height)
    default: break
    }
  }

  private func disableCameraClamping() throws {
    guard let engine else { return }
    let scene = try engine.getScene()
    if try engine.scene.unstable_isCameraZoomClampingEnabled(scene) {
      try engine.scene.unstable_disableCameraZoomClamping()
    }
    if try engine.scene.unstable_isCameraPositionClampingEnabled(scene) {
      try engine.scene.unstable_disableCameraPositionClamping()
    }
  }
}

// MARK: - Actions

extension Interactor {
  func sheetDismissButtonTapped() {
    sheet.isPresented = false
  }

  func bottomBarCloseButtonTapped() {
    if isVoiceOverRecordModeActive {
      Task { [weak self] in
        await self?.cancelVoiceOverRecordMode()
      }
      return
    }
    do {
      try engine?.block.deselectAll()
    } catch {
      handleError(error)
    }
  }

  func keyboardBarDismissButtonTapped() {
    setEditMode(.transform)
  }

  // swiftlint:disable:next cyclomatic_complexity
  func bottomBarButtonTapped(for mode: SheetMode) {
    pause()

    // For certain sheets we want to guarantee that the selected clip is visible at the current playback time.
    if ![
      .delete,
    ].contains(mode) {
      clampPlayheadPositionToSelectedClip()
    }

    do {
      switch mode {
      case .delete:
        if isPagesMode {
          if let currentPage = pageOverview.currentPage {
            try engine?.delete([currentPage])
          }
        } else {
          try engine?.deleteSelectedElement(delay: NSEC_PER_MSEC * 200)
        }
      case .duplicate:
        if isPagesMode {
          if let currentPage = pageOverview.currentPage {
            try engine?.duplicate([currentPage])
          }
        } else {
          try engine?.duplicateSelectedElement()
        }
      case .editPage:
        viewMode = .edit
      case .addPage:
        try engine?.addPage(page + 1)
      case .moveUp:
        if isPagesMode {
          if let currentPage = pageOverview.currentPage {
            try engine?.sendBackward([currentPage])
          }
        } else {
          try engine?.bringForwardSelectedElement()
        }
      case .moveDown:
        if isPagesMode {
          if let currentPage = pageOverview.currentPage {
            try engine?.bringForward([currentPage])
          }
        } else {
          try engine?.sendBackwardSelectedElement()
        }
      case .resize:
        sheet.commit { model in
          model = .init(mode, style: .only(detent: .imgly.small))
        }
      }
    } catch {
      handleError(error)
    }
  }

  // swiftlint:disable:next cyclomatic_complexity
  @_spi(Internal) public func actionButtonTapped(for action: Action) {
    do {
      switch action {
      case .toFront: try engine?.bringToFrontSelectedElement()
      case .bringForward: try engine?.bringForwardSelectedElement()
      case .sendBackward: try engine?.sendBackwardSelectedElement()
      case .toBack: try engine?.sendToBackSelectedElement()
      case .duplicate: try engine?.duplicateSelectedElement()
      case .delete: try engine?.deleteSelectedElement(delay: NSEC_PER_MSEC * 200)
      case let .page(index): try setPage(index)
      case let .addPage(index): try engine?.addPage(index)
      case .resetCrop: try engine?.resetCropSelectedElement()
      case .flipCrop: try engine?.flipCropSelectedElement()
      }
    } catch {
      handleError(error)
    }
  }

  func loadScene(with insets: EdgeInsets?, safeAreaInsets: EdgeInsets) {
    guard sceneTask == nil else {
      return
    }
    zoomModel.defaultInsets = insets ?? EdgeInsets()
    self.safeAreaInsets = safeAreaInsets

    let audioContext = Self.engineAudioContext
    sceneTask = Task {
      do {
        let engine = try await Engine(
          audioContext: audioContext,
          license: config.settings.license,
          userID: config.settings.userID,
          buildHost: config.settings.host,
        )
        _engine = engine
        onAppear()

        try engine.editor.setSettingString(
          "basePath",
          value: config.settings.baseURL.absoluteString,
        )

        try await config.callbacks.onCreate(engine)

        try await performPostOnCreateSetup(engine)
        observeTextDesignSources(engine.asset)

        if engine.asset.findAllSources().contains("ly.img.typeface") {
          try await fontLibrary.loadFromAssetSource(
            engine: engine,
            sourceID: "ly.img.typeface",
          )
        }
        try await setUpFontUploads(engine)

        try configureTimeline()
        self.zoomLevelChanged(forceUpdate: true)

        // Reset history only once after onCreate!
        try engine.editor.resetHistory()

        isSceneLoaded = true
      } catch {
        // Closing the editor cancels this task, and with it a scene load in `onCreate`. That is no error of the host.
        if !Task.isCancelled {
          config.callbacks.onError(error, self)
        }
      }
    }
  }

  private func performPostOnCreateSetup(_ engine: Engine) async throws {
    if !(try engine.editor.getSettingBool("features/pageCarouselEnabled")) {
      try engine.showPage(page)
    }

    selectionColors = try engine.selectionColors(
      forPage: 0,
      includeDisabled: true,
      setDisabled: true,
      ignoreScope: true,
    )

    try applySafeAreaInsets(engine)
    // A fit to the camera's 1×1 default would remember a wrong default zoom level. The zoom of the canvas layout comes
    // next, waits for the size and fits the page then.
    guard (try? engine.hasCanvasSize()) != false else {
      return
    }
    let zoomLevel = try engine.zoomToPage(
      page,
      zoomModel.defaultInsets,
      zoomModel: zoomModel,
    )
    if let zoomLevel {
      rememberDefaultZoom(zoomLevel)
    }
  }

  private func onLoaded() {
    guard onLoadedTask == nil else {
      return
    }
    isCreating = false

    onLoadedTask = Task {
      do {
        // Add a small delay to prevent collisions with isCreating
        // in case the UI is updating simultaneously, e.g. when presenting a
        // large sheet.
        try await Task.sleep(for: .milliseconds(100))

        if let engine {
          let taskCollector = OnLoaded.TaskCollector()
          try await config.callbacks.onLoaded(.init(
            engine: engine,
            eventHandler: self,
            assetLibrary: assetLibrary,
            taskCollector: taskCollector,
          ))

          // Start all tasks registered via context.task(_:).
          // They run until onLoadedTask is cancelled.
          try await taskCollector.runAll()
        } else {
          throw Error(errorDescription: "Engine not initialized. Failed to execute `.imgly.onLoaded` callback.")
        }
      } catch {
        if !Task.isCancelled {
          handleError(error)
        }
      }
    }
  }

  func cancelExport() {
    exportTask?.cancel()
  }

  // MARK: - Zoom

  // swiftlint:disable:next large_tuple
  func updateZoom(for event: ZoomEvent, with zoom: (zoomPadding: CGFloat,
                                                    canvasGeometry: Geometry?,
                                                    sheetGeometry: Geometry?,
                                                    layoutDirection: LayoutDirection?)) {
    let zoomParameters = zoomParameters(
      zoomPadding: zoom.zoomPadding,
      canvasGeometry: zoom.canvasGeometry,
      sheetGeometry: zoom.sheetGeometry,
      layoutDirection: zoom.layoutDirection ?? .leftToRight,
      isSheetClosing: event.isSheetClosed,
    )
    safeAreaInsets = zoomParameters.safeAreaInsets
    resizedCanvasFitZoomLevel = if case .canvasGeometryChanged = event {
      fitZoomLevel(in: zoom.canvasGeometry, insets: zoomParameters.insets)
    } else {
      nil
    }
    updateZoom(
      for: event,
      with: (zoomParameters.insets, zoomParameters.canvasHeight, zoomParameters.padding),
    )
  }

  /// The page's on-screen size scales with the zoom level, so the fit for a new canvas follows without zooming.
  private func fitZoomLevel(in canvasGeometry: Geometry?, insets: EdgeInsets?) -> Float? {
    // `getZoom()` traps without a scene, which exists once the first zoom set the default zoom level.
    guard let engine, let canvasGeometry, let insets, zoomModel.defaultZoomLevel != nil,
          let zoomLevel = try? engine.scene.getZoom(),
          let pageFrame = try? engine.block.getScreenSpaceBoundingBox(containing: [engine.getPage(page)]),
          pageFrame.width > 0, pageFrame.height > 0 else {
      return nil
    }
    let padding = 2 * zoomModel.padding
    // `frame` is the canvas without its side insets. The vertical insets include an open sheet.
    let width = canvasGeometry.frame.width - padding
    let height = canvasGeometry.size.height - insets.top - insets.bottom - padding
    return zoomLevel * Float(min(width / pageFrame.width, height / pageFrame.height))
  }

  func updateZoom(for event: ZoomEvent,
                  // swiftlint:disable:next large_tuple
                  with zoom: (insets: EdgeInsets?, canvasHeight: CGFloat, padding: CGFloat)) {
    // The canvas size reaches the model even for a frame the camera sits out, so a later zoom measures against
    // the canvas it has rather than the one before the rotation.
    if zoomModel.defaultPadding != zoom.padding {
      zoomModel.defaultPadding = zoom.padding
    }
    if zoomModel.canvasHeight != zoom.canvasHeight {
      zoomModel.canvasHeight = zoom.canvasHeight
    }
    switch event {
    case .pageSizeChanged, .pageOverviewClosed:
      // Closing the overview zooms always: after deleting trailing pages the engine's current page index can equal
      // `page` while the camera still shows the deleted pages' slot, so the `.pageChanged` check would not zoom.
      updateZoom(with: zoom.insets, canvasHeight: zoom.canvasHeight, zoomToPage: true)
    case .canvasGeometryChanged:
      zoomModel.defaultInsets = zoom.insets ?? EdgeInsets()
      // A window resize (rotation, fold, multitasking) re-fits the page only at its default zoom level. A zoom the
      // user chose survives the resize and is clamped to the new viewport. Read the zoom level now, not in the task:
      // the engine's next frame clamps it to the new viewport, which would look like a zoom the user chose.
      // A zoom at or below the new fit re-fits too, because the engine's minimum-zoom clamp would raise it to a fit
      // the user never chose, which the next resize would keep.
      let keepsUserZoom = if !refitsAfterPreview,
                             let defaultZoomLevel = zoomModel.defaultZoomLevel,
                             let zoomLevel = try? engine?.scene.getZoom() {
        zoomLevel != defaultZoomLevel && zoomLevel > (resizedCanvasFitZoomLevel ?? 0) * 1.001
      } else {
        false
      }
      refitsAfterPreview = false
      updateZoom(
        with: zoom.insets,
        canvasHeight: zoom.canvasHeight,
        zoomToPage: previousEditMode != .text && !keepsUserZoom,
        clampOnly: keepsUserZoom,
      )
    case .pageChanged:
      let pageIndex = try? engine?.getCurrentPageIndex()
      if let pageIndex, pageIndex != page {
        updateZoom(with: zoom.insets, canvasHeight: zoom.canvasHeight, zoomToPage: true)
      }
    case .sheetGeometryChanged:
      // Reset zoom insets to properly allow zooming to the page while the sheet is open.
      zoomModel.defaultInsets = zoom.insets ?? EdgeInsets()
      updateZoom(with: zoom.insets, canvasHeight: zoom.canvasHeight)
    case .sheetClosed:
      zoomForClosedSheet(insets: zoom.insets, canvasHeight: zoom.canvasHeight)
    case let .textCursorChanged(value):
      zoomToText(with: zoom.insets, canvasHeight: zoom.canvasHeight, cursorPosition: value)
    }
  }

  /// The zoom for a sheet that has gone, or none when another sheet takes its place.
  ///
  /// The insets reset either way, because a canvas geometry change while the sheet was open, from a rotation or
  /// the keyboard, overwrites them without affecting the zoom of a floating sheet.
  private func zoomForClosedSheet(insets: EdgeInsets?, canvasHeight: CGFloat) {
    zoomModel.defaultInsets = insets ?? EdgeInsets()
    // The replacement zooms from its own geometry, and it lands where the camera already is, so fitting the page
    // without a sheet in between is a trip out and straight back.
    guard nextSheet == nil else {
      return
    }
    // In side by side the close keeps a zoom that the user chose under the sheet. The zoom for a custom sheet that does
    // not float is the default zoom, so its close still fits the page again.
    updateZoom(with: insets, canvasHeight: canvasHeight, clampOnly: sheet.isFloating || isSideBySideLayout)
  }

  @_spi(Internal) public func zoomToPage(withAdditionalPadding padding: CGFloat) {
    zoomModel.padding = padding
    updateZoom(zoomToPage: true)
  }

  private func updateZoom(
    with insets: EdgeInsets? = nil,
    canvasHeight: CGFloat = 0,
    zoomToPage: Bool = false,
    clampOnly: Bool = false,
  ) {
    guard isSceneLoaded else {
      // There is no scene to zoom until `sceneTask` finishes, so a starting session's zooms are the
      // only ones that cannot run on the caller's stack.
      zoomTask?.cancel()
      zoomTask = Task {
        _ = await sceneTask?.result
        if Task.isCancelled {
          return
        }
        performZoom(with: insets, canvasHeight: canvasHeight, zoomToPage: zoomToPage, clampOnly: clampOnly)
      }
      return
    }
    // A zoom queued just before the scene finished loading resumes after this one and would otherwise apply its
    // older insets on top.
    zoomTask?.cancel()
    performZoom(with: insets, canvasHeight: canvasHeight, zoomToPage: zoomToPage, clampOnly: clampOnly)
  }

  /// Runs `zoom` once the camera has a size, or after five seconds without one.
  private func zoomAfterCanvasSize(_ zoom: @escaping @MainActor () -> Void) -> Task<Void, Never> {
    Task { [weak self] in
      let deadline = ContinuousClock.now + .seconds(5)
      while !Task.isCancelled, ContinuousClock.now < deadline, let engine = self?.engine,
            (try? engine.hasCanvasSize()) == false {
        try? await Task.sleep(for: .milliseconds(16))
      }
      if !Task.isCancelled {
        zoom()
      }
    }
  }

  /// Applies the zoom on the caller's stack, so the camera lands in the same frame as the layout change that asked
  /// for it. Every value it reads is main actor state that the caller already observed. Before the canvas has a
  /// drawable size, the zoom waits for it in `zoomTask` instead, for at most five seconds.
  private func performZoom(
    with insets: EdgeInsets?,
    canvasHeight: CGFloat,
    zoomToPage: Bool,
    clampOnly: Bool,
    waitsForCanvasSize: Bool = true,
  ) {
    do {
      if let engine {
        try applySafeAreaInsets(engine)
        // On a slow device the canvas can lay out before its Metal view has a drawable size. A fit to the 1×1 default
        // leaves the camera far from the page, and the reveal would show the empty canvas. The size can arrive without
        // an engine update, so the zoom polls for it. A canvas that never gets one still zooms and reveals.
        if waitsForCanvasSize, (try? engine.hasCanvasSize()) == false {
          zoomTask = zoomAfterCanvasSize { [weak self] in
            self?.performZoom(with: insets, canvasHeight: canvasHeight, zoomToPage: zoomToPage, clampOnly: clampOnly,
                              waitsForCanvasSize: false)
          }
          return
        }
      }
      if !isPreviewMode {
        if sheet.isFloating, isWindowSheetPresented {
          return
        }
        // `.canvasGeometryChanged` derives `zoomToPage` from `previousEditMode`, so entering text mode still asks
        // for a page zoom, and there the cursor owns the camera.
        let shouldZoomToPage = zoomToPage && editMode != .text
        let zoomLevel: Float? = if shouldZoomToPage {
          try engine?.zoomToPage(page, insets, zoomModel: zoomModel)
        } else {
          try engine?.updateZoom(
            with: insets,
            and: canvasHeight,
            clampOnly: clampOnly,
            pageIndex: page,
            zoomModel: zoomModel,
          )
        }
        if let zoomLevel {
          rememberDefaultZoom(zoomLevel)
        }
        if editMode == .text {
          try engine?.zoomToSelectedText(insets, canvasHeight: canvasHeight)
        }
      } else {
        guard let engine else { return }
        let newViewModeState = OnChanged.ViewModeState(
          editorViewMode: .preview,
          pageIndex: page,
          insets: insets,
          verticalSizeClass: verticalSizeClass,
        )
        try config.callbacks.onChanged(
          .viewMode(oldValue: viewModeState, newValue: newViewModeState),
          .init(engine: engine, eventHandler: self),
        )
        viewModeState = newViewModeState
      }
      revealCanvasIfCreating()
    } catch {
      handleError(error)
    }
  }

  private var currentPageSize: CGSize? {
    guard let engine, let pageBlock = try? engine.getPage(page),
          let width = try? engine.block.getWidth(pageBlock),
          let height = try? engine.block.getHeight(pageBlock) else {
      return nil
    }
    return CGSize(width: CGFloat(width), height: CGFloat(height))
  }

  /// Whether the page changed size since the zoom was fitted to it.
  ///
  /// Undo and redo resize the page without going through the resize actions, and they move the camera off the
  /// remembered zoom level, which is the only thing that makes `Engine.updateZoom` fit the page again while a
  /// block stays selected. So nothing would fit the restored page. An unreadable size means unknown, not
  /// changed, otherwise a transient read failure moves the camera.
  private var isPageResizedSinceZoom: Bool {
    guard let fitted = defaultZoomPageSize, let current = currentPageSize else {
      return false
    }
    return current != fitted
  }

  /// A zoom level only fits the page it was measured against, so the two are remembered together.
  private func rememberDefaultZoom(_ zoomLevel: Float) {
    zoomModel.defaultZoomLevel = zoomLevel
    defaultZoomPageSize = currentPageSize
  }

  /// The canvas stays hidden until the first zoom lands, otherwise it appears at the pre-zoom camera. Rearmed by
  /// every zoom that arrives while creating, so the reveal follows the last one.
  private func revealCanvasIfCreating() {
    guard isCreating else {
      return
    }
    canvasRevealTask?.cancel()
    canvasRevealTask = Task {
      // Give the engine a frame to render the intended camera even on low-end devices (iPhone X).
      try? await Task.sleep(for: .milliseconds(100))
      guard !Task.isCancelled else {
        return
      }
      onLoaded()
    }
  }

  func zoomToText(with insets: EdgeInsets?, canvasHeight: CGFloat, cursorPosition: CGPoint?) {
    guard editMode == .text, let cursorPosition, cursorPosition != .zero else {
      return
    }
    do {
      try engine?.zoomToSelectedText(insets, canvasHeight: canvasHeight)
    } catch {
      handleError(error)
    }
  }

  func updateCanvasChrome(_ update: (inout CanvasChromeState) -> Void) {
    var updated = canvasChrome
    update(&updated)
    guard updated != canvasChrome else {
      return
    }
    canvasChrome = updated
  }

  /// What the bars and panels below the canvas occupy when the keyboard is down. In side by side they sit in the
  /// trailing column, so none do.
  private func canvasChromeHeight(isSideBySide: Bool) -> CGFloat {
    guard !isSideBySide else {
      return 0
    }
    let isPanelMinimized = canvasChrome.isBottomPanelMinimized || !allowsExpandedBottomPanelWithSheet

    return canvasChrome.bottomBar + canvasChrome.pageNavigation
      + (isPanelMinimized ? canvasChrome.minimizedBottomPanel : canvasChrome.fullBottomPanel)
  }

  /// What the canvas reserves at the bottom in layout. SwiftUI adds the keyboard to the safe area itself, so
  /// text mode reserves only the toolbar that sits above it and not the panel the keyboard hides.
  ///
  /// - Parameter isSideBySide: The layout the canvas lays out. `Canvas` reads it before ``isSideBySideLayout``
  ///   follows a switch.
  func canvasBottomInset(isSideBySide: Bool) -> CGFloat {
    editMode == .text ? canvasChrome.keyboardToolbar : canvasChromeHeight(isSideBySide: isSideBySide)
  }

  /// What the zoom keeps clear at the bottom, given what the canvas measured.
  ///
  /// Text mode and a closing sheet are the cases the measurement cannot describe on its own. The device puts the
  /// keyboard in the safe area before it announces it, so an entering frame carries both the keyboard and the
  /// bars it replaces; a dismissal starts the zoom, so the canvas still reports the layout under the sheet.
  /// ``CanvasZoomInset`` composes those from the heights the editor already knows.
  func zoomBottomInset(measured: CGFloat, zoomPadding: CGFloat, isSheetClosing: Bool) -> CGFloat {
    CanvasZoomInset.resolve(
      measured: measured,
      isTextMode: editMode == .text,
      keyboard: canvasChrome.keyboard,
      chrome: zoomPadding + canvasChromeHeight(isSideBySide: isSideBySideLayout) + canvasChrome.deviceSafeArea,
      keyboardChrome: zoomPadding + canvasChrome.keyboard + canvasChrome.keyboardToolbar,
      isSheetPresented: sheet.isPresented,
      isSheetClosing: isSheetClosing,
    )
  }

  /// The canvas insets, split into the zoom `insets` and the `safeAreaInsets` that the engine owns.
  ///
  /// The page carousel snaps the page to the center of the engine's safe area, and zoom padding does not move that
  /// center. So the horizontal insets beyond `zoomPadding`, such as the closed iPhone Duo's status strip, go to the
  /// engine. The engine adds them back to every zoom and clamp, so the totals do not change.
  func zoomParameters(
    zoomPadding: CGFloat,
    canvasGeometry: Geometry?,
    sheetGeometry: Geometry?,
    layoutDirection: LayoutDirection = .leftToRight,
    isSheetClosing: Bool = false,
    // swiftlint:disable:next large_tuple
  ) -> (insets: EdgeInsets?, canvasHeight: CGFloat, padding: CGFloat, safeAreaInsets: EdgeInsets) {
    let canvasHeight = canvasGeometry?.size.height ?? 0

    var insets = canvasGeometry?.safeAreaInsets
    if let measured = canvasGeometry?.safeAreaInsets.bottom {
      insets?.bottom = zoomBottomInset(
        measured: measured,
        zoomPadding: zoomPadding,
        isSheetClosing: isSheetClosing,
      )
    }

    // In side by side the window sheets are the asset library and custom sheets. The page keeps its fit under the
    // library, as under a column sheet, but a custom sheet that does not float moves it up, as `SheetStyle` promises.
    let sheetReachesZoom = !isSideBySideLayout || (sheet.type is SheetTypes.Custom && !sheet.isFloating)
    if let sheetGeometry, let canvasGeometry, sheetReachesZoom, var sheetInsets = insets {
      let height = canvasGeometry.size.height
      let sheetMinY = sheetGeometry.frame.minY - sheetGeometry.safeAreaInsets.top
      sheetInsets.bottom = max(sheetInsets.bottom, zoomPadding + height - sheetMinY)
      sheetInsets.bottom = min(sheetInsets.bottom, height * CanvasZoomInset.maxSheetCanvasShare)
      insets = sheetInsets
    }

    // The engine works in screen edges, so `leading` is the left edge from here on.
    if layoutDirection == .rightToLeft, var rtl = insets {
      swap(&rtl.leading, &rtl.trailing)
      insets = rtl
    }

    guard var insets else {
      return (nil, canvasHeight, zoomPadding, EdgeInsets())
    }
    let safeAreaInsets = EdgeInsets(
      top: 0,
      leading: max(insets.leading - zoomPadding, 0),
      bottom: 0,
      trailing: max(insets.trailing - zoomPadding, 0),
    )
    insets.leading -= safeAreaInsets.leading
    insets.trailing -= safeAreaInsets.trailing
    return (insets, canvasHeight, zoomPadding, safeAreaInsets)
  }

  private func applySafeAreaInsets(_ engine: Engine) throws {
    let left = Float(safeAreaInsets.leading)
    let right = Float(safeAreaInsets.trailing)
    // Every write wakes the engine's layout, hit-test and render systems, even with equal values, so skip no-ops.
    let current = engine.editor.getSafeAreaInsets()
    guard current.left != left || current.right != right else {
      return
    }
    try engine.editor.setSafeAreaInsets(left: left, right: right)
  }
}

// MARK: - Private implementation

extension Interactor {
  var engine: Engine? {
    guard let engine = _engine else {
      return nil
    }
    return engine
  }

  func handleError(_ error: Swift.Error) {
    self.error = .init(error, dismiss: false)
  }

  func handleErrorWithTask(_ error: Swift.Error) {
    // Only show most recent error once.
    if error.localizedDescription != self.error.errorKey {
      Task {
        handleError(error)
      }
    }
  }

  func handleErrorAndDismiss(_ error: Swift.Error, _ onDismiss: @escaping () -> Void) {
    self.error = .init(error, dismiss: true, onDismiss: onDismiss)
  }

  func get<T: MappedType>(_ id: DesignBlockID, _ propertyBlock: PropertyBlock? = nil,
                          property: Property,
                          getter: PropertyGetter<T> = Getter.get()) -> T? {
    guard let engine, engine.block.isValid(id) else {
      return nil
    }
    do {
      return try getter(engine, id, propertyBlock, property)
    } catch {
      handleErrorWithTask(error)
      return nil
    }
  }

  func get<T>(_ id: DesignBlockID,
              getter: RawGetter<T>) -> T? {
    guard let engine, engine.block.isValid(id) else {
      return nil
    }
    do {
      return try getter(engine, id)
    } catch {
      handleErrorWithTask(error)
      return nil
    }
  }

  func set<T: MappedType>(_ ids: [DesignBlockID], _ propertyBlock: PropertyBlock? = nil,
                          property: Property, value: T,
                          setter: PropertySetter<T> = Setter.set(),
                          completion: PropertyCompletion?) -> Bool {
    guard let engine else {
      return false
    }
    do {
      let valid = ids.filter {
        engine.block.isValid($0)
      }
      return try setter(engine, valid, propertyBlock, property, value, completion)
    } catch {
      handleErrorWithTask(error)
      return false
    }
  }

  func set<T>(_ ids: [DesignBlockID],
              value: T,
              setter: RawSetter<T>,
              completion: PropertyCompletion?) -> Bool {
    guard let engine else {
      return false
    }
    do {
      let valid = ids.filter {
        engine.block.isValid($0)
      }
      return try setter(engine, valid, value, completion)
    } catch {
      handleErrorWithTask(error)
      return false
    }
  }

  func enablePreviewMode() throws {
    // Call engine?.enablePreviewMode() in updateZoom to avoid page fill flickering.
    viewMode = .preview
    sheet.isPresented = false
    setEditMode(.transform)
  }

  func enableEditMode() throws {
    guard let engine else { return }
    if viewMode == .preview {
      let newViewModeState = OnChanged.ViewModeState(
        editorViewMode: .edit,
        pageIndex: page,
        insets: nil,
        verticalSizeClass: verticalSizeClass,
      )
      try config.callbacks.onChanged(
        .viewMode(oldValue: viewModeState, newValue: newViewModeState),
        .init(engine: engine, eventHandler: self),
      )
      viewModeState = newViewModeState
    }
    refitsAfterPreview = viewMode == .preview
    viewMode = .edit
    sheet.isPresented = false
  }

  func enablePagesMode() throws {
    try engine?.block.deselectAll()
    viewMode = .pages
    sheet.isPresented = false
  }

  /// Called when sheet dismissal is complete - presents next sheet if queued
  /// If no next sheet is queued, resets to a clean `SheetState` to avoid retain cycles.
  func onSheetDismissed() {
    if let nextSheet {
      sheet = nextSheet
      self.nextSheet = nil
      return
    }
    // SwiftUI reports the end of a dismissal after it, so a sheet that opened meanwhile, such as from a dock button
    // tapped right after a library choice, is the current sheet and stays.
    if sheet.isPresented {
      return
    }
    sheet = SheetState()
  }

  func onClose() {
    guard let engine else { return }

    config.callbacks.onClose(engine, self)
  }

  func showCloseConfirmationAlert() {
    isCloseConfirmationAlertPresented = true
  }

  func confirmClose() {
    send(.closeEditor)
  }

  func showErrorAlert(_ error: Swift.Error, _ onDismiss: @escaping () -> Void) {
    handleErrorAndDismiss(error, onDismiss)
  }

  func showVideoMinLengthAlert(minimumDuration: TimeInterval) {
    let durationString = CMTime(seconds: minimumDuration).imgly.formattedDurationStringForClip()
    let title = String(localized: .imgly.localized("ly_img_editor_dialog_video_min_length_title"))
    let message = String(
      localized: .imgly.localized("ly_img_editor_dialog_video_min_length_text \(durationString)"),
    )
    let buttonTitle = String(localized: .imgly.localized("ly_img_editor_dialog_video_min_length_button"))
    error = AlertState(title, message: message, dismiss: false, dismissTitle: buttonTitle)
  }

  func exportScene() {
    pause()
    let lastTask = exportTask
    lastTask?.cancel()
    isExporting = true
    exportGeneration += 1
    let generation = exportGeneration
    exportTask = Task(priority: .userInitiated) {
      // Only the newest export ends the exporting state: a replaced export ends while the next one still runs, and
      // one that is cancelled before it starts returns early.
      defer {
        if exportGeneration == generation {
          isExporting = false
        }
      }
      _ = await lastTask?.result
      if Task.isCancelled {
        return
      }
      guard let engine else {
        return
      }
      do {
        try await config.callbacks.onExport(engine, self)
      } catch is CancellationError {
        hideExportSheet()
      } catch {
        if export.isPresented {
          showExportSheet(.error(error) { [weak self] in
            self?.hideExportSheet()
          })
        } else {
          handleError(error)
        }
      }
    }
  }

  // swiftlint:disable:next cyclomatic_complexity
  func sheetContent(for designBlockType: String, with fillType: String? = nil,
                    and kind: BlockKind? = nil) -> SheetContent? {
    switch designBlockType {
    case BlockType.text.rawValue: return .text
    case BlockType.caption.rawValue: return .caption
    case BlockType.group.rawValue: return .group
    case BlockType.page.rawValue: return .page
    case BlockType.audio.rawValue:
      if kind == .key(.voiceover) {
        return .voiceover
      }
      return .audio
    case BlockType.graphic.rawValue:
      guard let fillType else { return nil }
      switch fillType {
      case FillType.image.rawValue:
        if kind == .key(.sticker) {
          return .sticker
        }
        return .image
      case FillType.video.rawValue:
        if kind == .key(.animatedSticker) {
          return .sticker
        }
        return .video
      case FillType.color.rawValue,
           FillType.linearGradient.rawValue,
           FillType.conicalGradient.rawValue,
           FillType.radialGradient.rawValue:
        return .shape
      default:
        if kind == .key(.shape) {
          return .shape
        }
        return nil
      }
    default: return nil
    }
  }

  func sheetContent(for selection: Selection?) -> SheetContent? {
    if let selection, selection.blocks.count == 1,
       let block = selection.blocks.first,
       let content = sheetContent(block) {
      return content
    }
    // Several blocks show the bar of the lead block, which hides the buttons that edit one block.
    if selection != nil, let lead = editedBlocks.first {
      return sheetContent(lead)
    }
    return nil
  }

  func placeholderContent(for selection: Selection?) -> SheetContent? {
    guard let engine,
          let selection, selection.blocks.count == 1,
          let block = selection.blocks.first,
          let content = sheetContent(block) else {
      return nil
    }
    do {
      guard try engine.editor.getRole() == "Adopter",
            try engine.block.supportsPlaceholderControls(block) else {
        return nil
      }
      let isPlaceholder = try engine.block.isPlaceholderEnabled(block)
      let showsPlaceholderButton = try engine.block.isPlaceholderControlsButtonEnabled(block)
      let showsPlaceholderOverlay = try engine.block.isPlaceholderControlsOverlayEnabled(block)

      guard isPlaceholder, showsPlaceholderButton || showsPlaceholderOverlay else {
        return nil
      }
      // A page holds its replaceable media in its fill, not the block type, so for a page
      // placeholder resolve the library from the fill type (mirrors the graphic case in
      // `sheetContent(for:with:and:)`). Non-media fills (color/gradient) have nothing to
      // replace, so no sheet opens.
      guard case .page = content else {
        return content
      }
      guard let fill = try engine.block.getFill(block) else {
        return nil
      }
      switch try engine.block.getType(fill) {
      case FillType.image.rawValue: return .image
      case FillType.video.rawValue: return .video
      default: return nil
      }
    } catch {
      handleError(error)
      return nil
    }
  }

  private func updateGradientEditState(_ engine: Engine) {
    let editHandleTarget = engine.editor.getEditHandleTarget()
    if self.editHandleTarget != editHandleTarget {
      self.editHandleTarget = editHandleTarget
    }
    let selectedGradientStop = engine.editor.getSelectedGradientStop()
    if self.selectedGradientStop != selectedGradientStop {
      self.selectedGradientStop = selectedGradientStop
    }
  }

  func updateState(_ events: [BlockEvent] = []) {
    guard let engine else {
      return
    }

    let editMode = engine.editor.getEditMode()
    if self.editMode != editMode {
      self.editMode = editMode
    }
    updateGradientEditState(engine)

    let textCursorPosition = CGPoint(x: CGFloat(engine.editor.getTextCursorPositionInScreenSpaceX()),
                                     y: CGFloat(engine.editor.getTextCursorPositionInScreenSpaceY()))

    if self.textCursorPosition != textCursorPosition {
      self.textCursorPosition = textCursorPosition
    }

    let selected = engine.block.findAllSelected()
    let selection: Selection? = if selected.isEmpty {
      nil
    } else {
      .init(blocks: selected)
    }
    let box = selected.isEmpty ? nil : try? engine.block.getScreenSpaceBoundingBox(containing: selected)
    let selectedBlockChanged = events.contains { event in
      event.type == .updated && selected.contains { $0 == event.block }
    }

    selectionBox.update(box ?? .zero)
    selectedBlockState.update(selectedBlockChanged: selectedBlockChanged)

    publish(selection, selectedBlockChanged: selectedBlockChanged)

    if let currentPage = timelineProperties.currentPage {
      let isSelectionVisibleAtPlayhead = isVisibleAtCurrentPlaybackTime(selection?.blocks.first)
      let resolvedSelectionVisibility =
        (isVoiceOverRecordModeActive && voiceOverRecordModeSelectionHidden)
          ? false
          : isSelectionVisibleAtPlayhead
      if isSelectionVisible != resolvedSelectionVisibility {
        isSelectionVisible = resolvedSelectionVisibility
      }
      // Read the playhead from the engine rather than the player: this runs before the player is
      // refreshed for this tick, so its value is still the previous one.
      let splittable = isSplittableAtCurrentPlaybackTime(selection?.blocks.first, page: currentPage)
      if isSelectionSplittable != splittable {
        isSelectionSplittable = splittable
      }
      // The saved page can be stale, for the reason at `isCurrentPageAPage()`.
      if let isLoopingPlaybackEnabled = try? engine.block.isLooping(currentPage),
         self.isLoopingPlaybackEnabled != isLoopingPlaybackEnabled {
        self.isLoopingPlaybackEnabled = isLoopingPlaybackEnabled
      }
    }
  }

  func observeState() -> Task<Void, Never> {
    Task {
      guard let engine else {
        return
      }
      for await _ in engine.editor.onStateChanged {
        updateState()
      }
    }
  }

  /// Whether `id` can be divided where the playhead currently is. The margin matches web's, and is far
  /// below the timeline's `minClipDuration` because captions routinely run shorter than that.
  private func isSplittableAtCurrentPlaybackTime(_ id: BlockID?, page: BlockID) -> Bool {
    guard let engine, let id, engine.block.isValid(id) else { return false }
    let margin = 0.1
    do {
      let playhead = try engine.block.getPlaybackTime(page)
      let start = try engine.block.getTimeOffset(id)
      let duration = try engine.block.getDuration(id)
      return playhead > start + margin && playhead < start + duration - margin
    } catch {
      return false
    }
  }

  func observeEvent() -> Task<Void, Never> {
    Task {
      guard let engine else {
        return
      }
      for await events in engine.event.subscribe(to: []) {
        updateState(events)
        updateTimeline(events)
        updatePlaybackState()
      }
    }
  }

  /// Updates the loading state of timeline clips whose blocks change their state, for example an audio clip that a
  /// plugin marks as pending while it processes the audio.
  func observeBlockStates() -> Task<Void, Never> {
    Task {
      guard let engine else {
        return
      }
      for await ids in engine.block.onStateChanged([]) {
        updateClipLoadingStates(ids)
      }
    }
  }

  func observeClicked() -> Task<Void, Never> {
    Task {
      guard let engine else {
        return
      }
      for await _ in engine.block.onClicked {
        openPlaceholderSheetIfNeeded()
      }
    }
  }

  private func observeTextDesignSources(_ asset: AssetAPI) {
    let ids = AssetLibrarySection.textDesignSourceIDs
    registeredTextDesignSources = ids.intersection(asset.findAllSources())
    asset.onAssetSourceAddedPublisher
      .map { ($0, true) }
      .merge(with: asset.onAssetSourceRemovedPublisher.map { ($0, false) })
      .sink { [weak self] id, added in
        guard let self, ids.contains(id) else { return }
        if added {
          registeredTextDesignSources.insert(id)
        } else {
          registeredTextDesignSources.remove(id)
        }
      }
      .store(in: &cancellables)
  }

  /// Bridges engine asset-source changes to the asset library. When
  /// `engine.asset.assetSourceContentsChanged(sourceID:)` fires — whether from
  /// an `addAsset`/`removeAsset` call or an explicit notification — the open
  /// library re-queries the affected source via the `.AssetSourceDidChange`
  /// signal it already listens for.
  func observeAssetSourceUpdated() -> Task<Void, Never> {
    Task {
      guard let engine else {
        return
      }
      for await sourceID in engine.asset.onAssetSourceUpdated {
        NotificationCenter.default.post(
          name: .AssetSourceDidChange,
          object: nil,
          userInfo: ["sourceID": sourceID],
        )
      }
    }
  }

  private func openPlaceholderSheetIfNeeded() {
    guard let content = placeholderContent(for: selection) else { return }

    let replaceSheet = SheetState(.libraryReplace {
      AssetLibrarySheet(content: content)
    }, content)

    if sheet.isPresented, !sheet.isReplacing, sheet.content != content {
      nextSheet = replaceSheet
    } else {
      sheet = replaceSheet
    }
  }

  func observeZoomLevel() -> Task<Void, Never> {
    Task {
      guard let engine else {
        return
      }
      var lastZoomLevel: Float?
      for await camera in engine.scene.onCameraChanged where camera.zoomLevel != lastZoomLevel {
        lastZoomLevel = camera.zoomLevel
        zoomLevelChanged()
      }
    }
  }

  func observeHistory() -> Task<Void, Never> {
    Task {
      guard let engine else {
        return
      }
      await pageThumbnails.observeHistory(of: engine) {
        historyChanged()
        DispatchQueue.main.async { [weak self] in
          // Transition blocks update independently of their owning clips. Rebuild
          // the timeline from the committed history state so transition-derived
          // clip trims and seams do not wait for a later clip interaction.
          self?.refreshTimelineAfterHistoryChange()
          self?.refreshThumbnails()
        }
      }
    }
  }

  func observePage() -> Task<Void, Never> {
    Task {
      guard let engine else {
        return
      }
      for await page in engine.scene.onCarouselPageChanged {
        let pageIndex = try? engine.getPageIndex(page)
        // Ignore carousel events while the Resize sheet is open — would dismiss the sheet via pageChanged().
        let isPageResize = sheet.isPresented && sheet.type is SheetTypes.Resize
        if !isCreating, !isPagesMode, !isPageResize, let pageIndex, pageIndex != self.page {
          self.page = pageIndex
        }
      }
    }
  }

  func setEditMode(_ newValue: EditMode) {
    guard newValue != editMode else {
      return
    }
    previousEditMode = editMode
    engine?.editor.setEditMode(newValue)
  }

  func setPage(_ newValue: Int) throws {
    guard newValue != page, let engine else {
      return
    }
    let pages = try engine.getSortedPages()
    if (0 ..< pages.endIndex).contains(newValue) {
      page = newValue
    }
  }

  // MARK: - State changes

  func pageChanged(_ oldValue: Int) {
    guard let engine, oldValue != page else {
      return
    }
    do {
      let currentPage = try engine.getPage(page)
      if pageOverview.currentPage != currentPage {
        pageOverview.currentPage = currentPage
      }
      try config.callbacks.onChanged(
        .page(oldValue: oldValue, newValue: page),
        .init(engine: engine, eventHandler: self),
      )
      if isPagesMode {
        try showPagesOfViewMode(engine)
      }
      sheet.isPresented = false
    } catch {
      handleError(error)
    }
  }

  func viewModeChanged(_ oldValue: EditorViewMode) {
    guard let engine, oldValue != viewMode, oldValue == .pages || isPagesMode, !isPreviewMode else {
      return
    }
    do {
      try showPagesOfViewMode(engine)
    } catch {
      handleError(error)
    }
  }

  /// Without the page carousel, edit mode shows only the current page, so the page overview shows every page and
  /// leaving it shows the current page alone again. The `.viewMode` callback does not run for the page overview.
  private func showPagesOfViewMode(_ engine: Engine) throws {
    guard try !engine.editor.getSettingBool("features/pageCarouselEnabled") else {
      return
    }
    if isPagesMode {
      try engine.showAllPages()
    } else {
      try engine.showPage(page, deselectAll: false)
    }
  }

  /// A step saved in the page overview holds every page visible, and a step saved in edit mode holds one page visible,
  /// so an undo or a redo can bring back the page visibility of the other view mode.
  private func showPagesOfViewModeAfterHistoryChange(_ engine: Engine) throws {
    guard !isPreviewMode, try !engine.editor.getSettingBool("features/pageCarouselEnabled") else {
      return
    }
    let pages = try engine.getSortedPages()
    let visiblePageCount = try pages.filter { try engine.block.isVisible($0) }.count
    if isPagesMode ? visiblePageCount < pages.count : visiblePageCount > 1 {
      try showPagesOfViewMode(engine)
    }
  }

  func pageOverviewChanged(_ oldValue: PageOverviewState) {
    guard let engine, oldValue != pageOverview, isPagesMode else {
      return
    }
    do {
      // Apply new page ordering to engine
      let currentPages = pageOverview.pages.map(\.block)
      if oldValue.pages.map(\.block) != currentPages,
         try engine.getSortedPages() != currentPages,
         let firstPage = currentPages.first,
         let parent = try engine.block.getParent(firstPage) {
        for (index, page) in currentPages.enumerated() {
          try engine.block.insertChild(into: parent, child: page, at: index)
        }
        // Make sure that current page stays selected
        if let currentPage = pageOverview.currentPage {
          page = try engine.getPageIndex(currentPage)
        }
      } else if oldValue.currentPage != pageOverview.currentPage,
                let currentPage = pageOverview.currentPage {
        page = try engine.getPageIndex(currentPage)
      }
    } catch {
      handleError(error)
    }
  }

  func sheetChanged(_ oldValue: SheetState) {
    guard oldValue != sheet else {
      return
    }
    // A crop sheet that opens starts a new crop. Not at its close, because a sheet that replaces an open crop sheet
    // does not close it.
    let isCrop = sheet.isPresented && sheet.type is SheetTypes.Crop
    if isCrop, !(oldValue.isPresented && oldValue.type is SheetTypes.Crop) {
      cropMinScaleRatio = nil
      cropResetTranslation = nil
    }
    // Everything below reacts to a sheet *closing*.
    guard !sheet.isPresented, oldValue.isPresented else { return }
    // A page template tapped later from another library goes through `assetTapped` like any other asset.
    pageTemplateInsertIndex = nil
    // The canvas handles edit the gradient of the closed sheet, so they leave with it.
    if oldValue.associatedEditMode == .crop || editMode == .handles {
      setEditMode(.transform)
    }
    if (try? engine?.editor.getSettingBool("softwareKeyboardSuspended")) == true {
      // A sheet that suspended the keyboard closed; clear the flag so the IME can resume.
      try? engine?.editor.setSettingBool("softwareKeyboardSuspended", value: false)
    }
    if oldValue.type is SheetTypes.Voiceover {
      if ignoresNextVoiceOverSheetDismiss {
        ignoresNextVoiceOverSheetDismiss = false
        if let target = pendingVoiceOverRevealTarget {
          pendingVoiceOverRevealTarget = nil
          revealInTimeline(target, selecting: true)
        }
      } else if isVoiceOverRecordModeActive {
        Task { [weak self] in
          await self?.cancelVoiceOverRecordMode()
        }
      }
    }
    revealCaptionLaneIfNeeded(after: oldValue)
  }

  /// Reveals `blockID`'s row in the timeline, optionally selecting it. Hopped off the current runloop
  /// turn because `sheetChanged` runs from a `@Published didSet` that SwiftUI may execute inside its own
  /// update pass (the sheet's `isPresented` binding writes back on dismissal), where publishing is not
  /// allowed.
  private func revealInTimeline(_ blockID: DesignBlockID, verticalOnly: Bool = false, selecting: Bool = false) {
    DispatchQueue.main.async { [weak self] in
      guard let self, engine?.block.isValid(blockID) == true else { return }
      timelineProperties.requestScroll(to: blockID, verticalOnly: verticalOnly)
      if selecting {
        select(id: blockID)
      }
    }
  }

  /// Unlike the floating voiceover sheet, both captions sheets unmount the timeline — so it comes back
  /// scrolled to where it was before the caption lane existed. The edited caption is already the canvas
  /// selection, hence no `selecting:`. Every caption shares the single caption lane, so the first one
  /// resolves to the same row as any other. Vertical only because scrubbing the time axis to that first
  /// caption would yank the timeline back to 0:00.
  ///
  /// Only meaningful for a sheet that just closed — `sheetChanged` has already established that.
  private func revealCaptionLaneIfNeeded(after oldValue: SheetState) {
    let wasCaptionsSheet = oldValue.type is SheetTypes.Captions || oldValue.type is SheetTypes.CaptionStyle
    guard wasCaptionsSheet,
          let target = timelineProperties.dataSource.captionTrack.clips.first else { return }

    revealInTimeline(target.id, verticalOnly: true)
  }

  func selectionChanged(_ oldValue: Selection?) {
    guard !isCreating, oldValue != selection else {
      return
    }
    // Redo of a page deletion clears the selection before `historyChanged()` moves `page` off the deleted page, so a
    // clamp on that stale index would throw "Invalid page index".
    if selection?.blocks.isEmpty ?? true, !isPreviewMode,
       (try? engine?.getSortedPages().count).map({ page < $0 }) ?? true {
      updateZoom(clampOnly: true)
    }

    if sheet.isPresented, let type = sheet.type,
       SeveralBlocks.keepsSheet(type, oldLead: oldValue?.blocks.first, newLead: leadBlock) {
      updateTimelineSelectionFromCanvas()
      return
    }

    if let sheetForBlock = sheet.type as? SheetTypeForDesignBlock,
       selection?.blocks == [sheetForBlock.id] {
      updateTimelineSelectionFromCanvas()
      return
    }

    if sheet.isPresented {
      let isVoiceOverRecordSheet = sheet.type is SheetTypes.Voiceover && isVoiceOverRecordModeActive
      if isVoiceOverRecordSheet {
        let isTargetSelection = voiceOverRecordModeTarget.map { selection?.blocks == [$0] } ?? false
        if !isTargetSelection, oldValue?.blocks != selection?.blocks {
          sheet.isPresented = false
        }
      } else {
        if !(sheet.type is SheetTypes.LibraryAdd),
           // Don't close a replace sheet when the new selection is also a placeholder —
           // onClicked will update its content in place for a seamless transition.
           !(sheet.isReplacing && placeholderContent(for: selection) != nil),
           // The captions sheet drives the selection itself: it selects the row being edited (matching
           // web) and clears it whenever a merge or delete destroys that caption. None of those are the
           // user picking a different block, so they must not close the sheet — it has its own dismiss.
           !(sheet.type is SheetTypes.Captions),
           oldValue?.blocks != selection?.blocks {
          sheet.isPresented = false
        }
        if sheet.type is SheetTypes.LibraryAdd, selection != nil {
          sheet.isPresented = false
        }
      }
    }
    updateTimelineSelectionFromCanvas()
  }

  func editModeChanged(_ oldValue: EditMode) {
    guard oldValue != editMode else {
      return
    }

    if editMode == .crop {
      // Remember the pinchAction setting …
      defaultPinchAction = (try? engine?.editor.getSettingEnum("touch/pinchAction")) ?? "Zoom"
      try? engine?.editor.setSettingEnum("touch/pinchAction", value: "Scale")
    } else if oldValue == .crop {
      // … to restore it correctly when leaving crop mode.
      try? engine?.editor.setSettingEnum("touch/pinchAction", value: defaultPinchAction)
    }

    if sheet.isPresented {
      if editMode == .text || oldValue == .crop {
        sheet.isPresented = false
      }
    }
    if editMode == .crop, !(sheet.isPresented && sheet.associatedEditMode == .crop) {
      do {
        let sheetType: SheetType = try .crop(id: nonNil(selection?.blocks.first))
        let doubleClickCropSheet = SheetState(sheetType, .image)

        if sheet.isPresented {
          nextSheet = doubleClickCropSheet
        } else {
          sheet = doubleClickCropSheet
        }
      } catch {
        handleError(error)
      }
    }

    if let engine {
      try? config.callbacks.onChanged(
        .editMode(oldValue: oldValue, newValue: editMode),
        .init(engine: engine, eventHandler: self),
      )
    }
  }

  func zoomLevelChanged(_ zoom: Float? = nil, forceUpdate: Bool = false) {
    guard !isCreating || forceUpdate else { return }
    if let engine, let zoomLevel = try? engine.scene.getZoom() {
      // Zoom now applies per frame of the canvas resize, and assigning an equal value still publishes.
      let newValue = if let zoom {
        ZoomModel.isSameZoomLevel(zoom, zoomLevel)
      } else {
        zoomModel.defaultZoomLevel == nil || zoomModel.isAtDefaultZoomLevel(zoomLevel)
      }
      if isDefaultZoomLevel != newValue {
        isDefaultZoomLevel = newValue
      }
    }
  }

  func historyChanged() {
    historyChanges += 1
    guard let engine else { return }

    let isPageResize = sheet.isPresented && sheet.type is SheetTypes.Resize
    do {
      // If in page crop/resize mode, zoom to page again.
      let isPageCrop: Bool = {
        guard editMode == .crop,
              let blockID = selection?.blocks.first,
              let type = try? engine.block.getType(blockID) else { return false }
        return type != DesignBlockType.graphic.rawValue
      }()
      if isPageCrop || isPageResize || isPageResizedSinceZoom {
        updateZoom(for: .pageSizeChanged, with: (zoomModel.defaultInsets, zoomModel.canvasHeight, zoomModel.padding))
      }
      if isPagesMode {
        try pageOverview.update(from: engine)
      } else {
        pageOverview = try .init(from: engine)
      }
    } catch {
      handleError(error)
    }
    guard !isCreating else { return }
    syncPageAfterHistoryChange(engine, isPageResize: isPageResize)
    do {
      try showPagesOfViewModeAfterHistoryChange(engine)
    } catch {
      handleError(error)
    }
    updateUndoRedo(engine)
  }

  private func updateUndoRedo(_ engine: Engine) {
    let canUndo = (try? engine.editor.canUndo()) ?? false
    if self.canUndo != canUndo {
      self.canUndo = canUndo
    }
    let canRedo = (try? engine.editor.canRedo()) ?? false
    if self.canRedo != canRedo {
      self.canRedo = canRedo
    }
    // Each history change refreshes the interactor's observers through this, also when canUndo and canRedo keep
    // their values.
    historyVersion &+= 1
  }

  private func syncPageAfterHistoryChange(_ engine: Engine, isPageResize: Bool) {
    if isPagesMode {
      if let currentPage = pageOverview.currentPage,
         let pageIndex = try? engine.getPageIndex(currentPage) {
        page = pageIndex
      }
      return
    }
    // Mirrors isResizingPages: suppress page-index sync while the Resize sheet is open.
    if isResizingPages || isPageResize {
      isResizingPages = false
      return
    }
    // Preview shows every page, so the page nearest the viewport is not the one edit mode returns to.
    guard !isPreviewMode else {
      return
    }
    let pageIndex = try? engine.getCurrentPageIndex()
    if let pageIndex, pageIndex != page {
      page = pageIndex
    }
  }

  private func publish(_ selection: Selection?, selectedBlockChanged: Bool) {
    if self.selection != selection {
      self.selection = selection
    } else if selectedBlockChanged {
      // A change of a selected block refreshes every view that observes the interactor, such as the hosts of the
      // `isVisible` and `isEnabled` closures. While a gesture runs, only the observers of `selectedBlockState`
      // refresh, and the gesture end refreshes the rest once.
      if isGestureRunning {
        selectedBlockChangedDuringGesture = true
      } else {
        objectWillChange.send()
      }
    }
  }

  func openImagePicker(_ assetSourceIDs: [MediaType: String], addToBackgroundTrack: Bool = false) {
    pause()
    uploadAssetSourceIDs = assetSourceIDs
    isImagePickerShown = true
    sheet.content = addToBackgroundTrack ? .clip : .image
  }

  func openPhotoRoll(addToBackgroundTrack: Bool = false) {
    pause()
    let content: SheetContent = addToBackgroundTrack ? .clip : .image
    if isPhotoRollFullLibraryAccessEnabled {
      Task { @MainActor in
        if PhotoLibraryAuthorizationManager.shared.authorizationStatus == .notDetermined {
          await PhotoLibraryAuthorizationManager.shared.requestPermission()
        }
        do {
          try engine?.block.deselectAll()
          // Ensure that the deselect event comes before opening the sheet, otherwise the sheet closes immediately.
          try await Task.sleep(for: .milliseconds(100))
          sheet = .init(.libraryAdd { self.assetLibrary.photoRollTab }, content)
        } catch {
          handleError(error)
        }
      }
    } else {
      pause()
      uploadAssetSourceIDs = [
        .image: PhotoRollAssetSource.id,
        .movie: PhotoRollAssetSource.id,
      ]
      isImagePickerShown = true
      sheet.content = content
    }
  }
}

// Keep extension private or move to IMGLYCore(UI) with all dependencies.
// IMGLYUI engine extensions should always require `@_spi(Internal) import IMGLYCore(UI)`
// to easily separate them from "official" IMGLYEngine code.
private extension Engine {
  func set(_ ids: [DesignBlockID], _ propertyBlock: PropertyBlock? = nil,
           property: Property, value: some MappedType,
           completion: Interactor.PropertyCompletion? = Interactor.Completion.addUndoStep) throws -> Bool {
    let valid = ids.filter {
      block.isValid($0)
    }
    let didChange = try block.set(valid, propertyBlock, property: property, value: value)
    return try (completion?(self, valid, didChange) ?? false) || didChange
  }
}

@MainActor
extension PageOverviewState {
  init(from engine: Engine) throws {
    currentPage = try engine.scene.getCurrentPage()
    pages = try engine.getSortedPages().map {
      .init(uuid: try engine.block.getUUID($0),
            block: $0,
            width: CGFloat(try engine.block.getFrameWidth($0)),
            height: CGFloat(try engine.block.getFrameHeight($0)),
            // When engine exposes the page(s) changed for `onHistoryUpdatedWithKind` we can selectively refresh pages
            // instead of all.
            refresh: UUID())
    }
  }

  mutating func update(from engine: Engine) throws {
    let new = try Self(from: engine)
    let nextPage = nextPage
    let previousPage = previousPage
    // 1. Pick any new page first
    // 2. If no new page, pick same page as before
    // 3. If that page is gone, try to pick the next page
    // 4. If next page is not available, pick the previous page (guaranteed to exist)
    // 5. Just pick new first page
    let newSelectedPage = new.pages.first { newPage in pages.allSatisfy { $0.block != newPage.block } }
      ?? new.pages.first { $0.block == currentPage }
      ?? new.pages.first { $0.block == nextPage?.block }
      ?? new.pages.first { $0.block == previousPage?.block }
      ?? new.pages.first
    self = .init(currentPage: newSelectedPage?.block, pages: new.pages)
  }

  private var currentPageIndex: Int? {
    pages.firstIndex { $0.block == currentPage }
  }

  private func getPage(_ index: Int) -> Page? {
    guard pages.indices.contains(index) else {
      return nil
    }
    return pages[index]
  }

  private var nextPage: Page? {
    guard let currentPageIndex else {
      return nil
    }
    return getPage(currentPageIndex + 1)
  }

  private var previousPage: Page? {
    guard let currentPageIndex else {
      return nil
    }
    return getPage(currentPageIndex - 1)
  }
}

extension Interactor: VideoDurationConstraintsProviding {
  var videoDurationConstraints: VideoDurationConstraints {
    timelineProperties.videoDurationConstraints
  }
}

private extension AssetResult {
  func isTextDesign(sourceID: String) -> Bool {
    guard !id.isEmpty, let json = payload?.stylePreset,
          let preset = try? JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any],
          let properties = preset["properties"] as? [String: Any],
          properties["text/designPreset"] as? String == id else { return false }

    if let target = preset["blockType"] as? String, !target.isEmpty, target != DesignBlockType.text.rawValue {
      return false
    }
    // The engine validates the rules. Older catalogs reference built-in rules by ID.
    return preset["textDesignRules"] != nil ||
      (id.hasPrefix("imgly_text_design_") && (sourceID == "ly.img.text.designs" || sourceID == "ly.img.text.styles"))
  }
}

@MainActor
extension Engine {
  /// The page overview resizes all pages at once, and the engine refuses that when any page is transform-locked.
  func canResizeAllPages() throws -> Bool {
    try getSortedPages().allSatisfy { try !block.isTransformLocked($0) }
  }
}
