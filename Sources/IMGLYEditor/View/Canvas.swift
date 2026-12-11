import IMGLYCamera
@_spi(Internal) import IMGLYCoreUI
@_spi(Internal) import IMGLYCore
import SwiftUI

struct Canvas: View {
  @EnvironmentObject private var interactor: Interactor
  @Environment(\.imglySelection) private var id
  @Environment(\.colorScheme) private var colorScheme
  @Environment(\.imglyIsPageNavigationEnabled) private var isPageNavigationEnabled: Bool
  @Environment(\.imglyEditorEnvironment) private var editorEnvironment

  let zoomPadding: CGFloat
  /// Receives the canvas geometry inside its safe area on every layout change.
  let onGeometryChange: (Geometry) -> Void

  static let safeCoordinateSpaceName = "safeCanvas"
  static let safeCoordinateSpace = CoordinateSpace.named(safeCoordinateSpaceName)

  @Environment(\.verticalSizeClass) private var verticalSizeClass
  @Environment(\.layoutDirection) private var layoutDirection

  @Feature(.photosPickerMultiSelect) private var isPhotosPickerMultiSelectEnabled: Bool

  private let viewDebugging = false

  private var bottomBarHeight: CGFloat {
    let safeAreaInsetHeight: CGFloat = verticalSizeClass == .compact ? 33 : BottomBarLabelStyle.size.height
    let paddingTop: CGFloat = 8 + (barContentGeometry?.safeAreaInsets.top ?? 0)
    let paddingBottom: CGFloat = 22

    return safeAreaInsetHeight + paddingTop + paddingBottom
  }

  private var pageNavigationHeight: CGFloat {
    isPageNavigationEnabled && interactor.pageCount > 1 ? 32 : 0
  }

  private var isPageNavigationHidden: Bool {
    !isPageNavigationEnabled || interactor.selection?.blocks.isEmpty != nil || !interactor
      .isDefaultZoomLevel || interactor.pageCount < 2 || interactor.isPreviewMode || interactor.isPagesMode
  }

  @State private var barContentGeometry: Geometry?
  @State private var topSafeAreaInset: CGFloat = 0
  @State private var bottomSafeAreaInset: CGFloat = 0
  @State private var trailingSafeAreaInset: CGFloat = 0
  @State private var isBottomPanelAnimating = false
  @State private var animatedSafeAreaInsetHeight: CGFloat = 0
  @State private var wasInTextMode = false
  @State private var hasCompletedInitialSetup = false
  @State private var wasSheetPresented = false
  @State private var clipboardMenuLocation: CGPoint?
  @State private var layoutGeometry: LayoutGeometry?
  @State private var editorGeometry: EditorGeometry?
  /// The resolved layout. A state, so the size callbacks read the current value: they capture the environment of an
  /// earlier render.
  @State private var isSideBySide = false
  /// Counts hinge reports. The system reports the hinge after the editor appears (about 1.5 s on the iPhone Duo
  /// simulator), and a reserved region change does not redraw a view, so the hinge reader is rebuilt on each report.
  @State private var hingeChangeCount = 0
  /// Set when the editor opens in the column, which records no stacked panel height.
  @State private var needsStackedPanelHeight = false

  private var layout: EditorLayout {
    editorEnvironment.layout ?? .stacked
  }

  private var resolvedIsSideBySide: Bool {
    layout.isSideBySide(
      in: editorGeometry?.size,
      hasBottomPanel: editorEnvironment.bottomPanel != nil,
      division: editorGeometry?.division,
    )
  }

  /// The vertical hinge in the coordinates of the overlays, which keep the safe area.
  private var localDivision: CGRect? {
    guard let layoutGeometry, let editorGeometry, let division = editorGeometry.division,
          division.height >= division.width else { return nil }
    return division.offsetBy(dx: editorGeometry.minX - layoutGeometry.minX, dy: 0)
  }

  /// The width of the trailing column and the canvas inset on the trailing side, so the page centers on the leading
  /// side of the hinge.
  private var column: (width: CGFloat, canvasTrailingInset: CGFloat) {
    guard isSideBySide, let layoutGeometry else { return (0, 0) }
    return EditorLayout.column(width: layoutGeometry.width, division: localDivision, layoutDirection: layoutDirection)
  }

  /// The canvas ignores the safe area, so the canvas menu keeps out of the column and of the safe area beside it.
  private var canvasMenuTrailingInset: CGFloat {
    isSideBySide ? column.canvasTrailingInset + trailingSafeAreaInset : 0
  }

  private var safeAreaInsetHeight: CGFloat {
    safeAreaInsetHeight(isSideBySide: isSideBySide)
  }

  private func safeAreaInsetHeight(isSideBySide: Bool) -> CGFloat {
    interactor.canvasBottomInset(isSideBySide: isSideBySide)
  }

  private var bottomPanelBottomInset: CGFloat {
    // In compact height and in the trailing column the voiceover record bar would overlay the pinned background lane,
    // so lift the panel above the sheet instead of only above the dock.
    if verticalSizeClass == .compact || isSideBySide, interactor.sheet.isPresented,
       interactor.sheet.content == .voiceover {
      return max(bottomBarHeight, interactor.presentedSheetHeight)
    }
    return bottomBarHeight
  }

  func bottomBar(content: SheetContent?) -> some View {
    BottomBar(content: content, id: id, height: bottomBarHeight, bottomSafeAreaInset: bottomSafeAreaInset)
  }

  private var canvasMenuItems: CanvasMenu.Items? {
    editorEnvironment.canvasMenuItems
  }

  private var assetLibrary: some AssetLibrary {
    let categories = AssetLibraryCategory.defaultCategories
    return AnyAssetLibrary(erasing: editorEnvironment.makeAssetLibrary(defaultCategories: categories))
  }

  private var canvasMenuContext: CanvasMenu.Context? {
    guard let engine = interactor.engine, let id, engine.block.isValid(id) else {
      return nil
    }
    do {
      return try .init(engine: engine, eventHandler: interactor, assetLibrary: assetLibrary,
                       selection: .init(block: id, engine: engine))
    } catch {
      let error = EditorError(
        "Could not create CanvasMenu.Context.\nReason:\n\(error.localizedDescription)",
      )
      interactor.handleErrorWithTask(error)
      return nil
    }
  }

  private var inspectorBarContext: InspectorBar.Context? {
    // Use the current page as selection when in the page overview.
    let selectedBlockId = interactor.viewMode == .pages ? (try? interactor.engine?.getPage(interactor.page)) : id
    guard let engine = interactor.engine, let selectedBlockId, engine.block.isValid(selectedBlockId) else { return nil }

    do {
      return try .init(engine: engine, eventHandler: interactor, assetLibrary: assetLibrary,
                       selection: .init(block: selectedBlockId, engine: engine))
    } catch {
      let error = EditorError(
        "Could not create InspectorBar.Context.\nReason:\n\(error.localizedDescription)",
      )
      interactor.handleErrorWithTask(error)
      return nil
    }
  }

  private var bottomPanelContext: BottomPanel.Context? {
    guard let engine = interactor.engine else { return nil }
    return BottomPanel.Context(
      engine: engine,
      eventHandler: interactor,
      state: BottomPanel.State(
        isCreating: interactor.isCreating,
        isExporting: interactor.isExporting,
        viewMode: interactor.viewMode,
        layout: interactor.shownLayout,
      ),
    )
  }

  var canvas: some View {
    ZStack {
      if viewDebugging {
        Color.red.opacity(0.2).border(.red).padding(5)
      }
      interactor.canvas
        .overlay {
          ClipboardResponder(
            interactor: interactor,
            isActive: interactor.canvasTakesClipboardCommands,
            menuLocation: $clipboardMenuLocation,
          )
          // `ResponderView.hitTest` returns nil, but the view that hosts it does not, and below iOS 18 that host
          // answers for the canvas and the engine sees no touch at all. The menu and the key commands need the
          // responder in the hierarchy, not hit testing, so refusing it here costs them nothing.
          .allowsHitTesting(false)
        }
        // Files dragged from another app, such as Files or Photos, are added as a paste adds them.
        .onDrop(of: [.item], delegate: CanvasDropDelegate(interactor: interactor))
        // The engine's touch input keeps the press, so the long press runs beside it. The drag reports where it was.
        .simultaneousGesture(
          LongPressGesture(minimumDuration: 0.5)
            .sequenced(before: DragGesture(minimumDistance: 0, coordinateSpace: .local))
            .onEnded { value in
              // A finger at rest still moves a few points.
              if case let .second(true, drag?) = value, abs(drag.translation.width) < 10,
                 abs(drag.translation.height) < 10 {
                clipboardMenuLocation = drag.location
              }
            },
        )
        // The long press and the keys have no VoiceOver or Switch Control gesture, so the canvas offers the commands.
        .accessibilityAction(named: Text(.imgly.localized("ly_img_editor_canvas_accessibility_action_copy"))) {
          interactor.copySelection()
        }
        .accessibilityAction(named: Text(.imgly.localized("ly_img_editor_canvas_accessibility_action_cut"))) {
          interactor.copySelection(cut: true)
        }
        .accessibilityAction(named: Text(.imgly.localized("ly_img_editor_canvas_accessibility_action_paste"))) {
          interactor.paste()
        }
        .imgly.canvasAction(anchor: .top,
                            topSafeAreaInset: topSafeAreaInset,
                            bottomSafeAreaInset: animatedSafeAreaInsetHeight,
                            trailingInset: canvasMenuTrailingInset,
                            isVisible: !isBottomPanelAnimating) {
          if let canvasMenuItems, let canvasMenuContext {
            CanvasMenuView(items: canvasMenuItems, context: canvasMenuContext)
          }
        }
    }
  }

  var measureGeometry: some View {
    ZStack {
      if viewDebugging {
        Color.blue.opacity(0.2).border(.blue).allowsHitTesting(false)
      } else {
        Color.clear
      }
    }
    .coordinateSpace(name: Self.safeCoordinateSpaceName)
    // A geometry change instead of a preference, because in a pushed navigation stack destination the preference
    // handler in EditorUI misses the navigation bar inset that arrives after the push (iOS 26.5), so it never zooms.
    .onGeometryChange(for: Geometry.self) { Geometry($0, .local) } action: { onGeometryChange($0) }
  }

  private func isInspectorBarEnabled(_ context: InspectorBar.Context) -> Bool {
    if let enabled = editorEnvironment.inspectorBarEnabled, let result = try? enabled(context) {
      return result
    }
    return true
  }

  @ViewBuilder var inspectorBar: some View {
    if let content = interactor.sheetContentForBottomBar, let inspectorBarContext,
       isInspectorBarEnabled(inspectorBarContext) {
      Group {
        bottomBar(content: content)
          .zIndex(1)
          .transition(.move(edge: .bottom))
      }
      .animation(.easeInOut(duration: 0.2), value: interactor.sheetContentForBottomBar)
    }
  }

  var body: some View {
    VStack {
      ZStack {
        canvas
          .ignoresSafeArea()
        measureGeometry
      }
      .safeAreaInset(edge: .leading, spacing: 0) { Color.clear.frame(width: zoomPadding) }
      .safeAreaInset(edge: .trailing, spacing: 0) { Color.clear.frame(width: zoomPadding) }
    }
    .safeAreaInset(edge: .trailing, spacing: 0) { Color.clear.frame(width: column.canvasTrailingInset) }
    .onAppear {
      // onChange does not fire on first appearance, so seed the size class here — otherwise a
      // launch directly into landscape leaves it nil until the first rotation.
      interactor.verticalSizeClass = verticalSizeClass
      interactor.updateCanvasChrome {
        $0.bottomBar = bottomBarHeight
        $0.pageNavigation = pageNavigationHeight
      }
      let resolvedIsSideBySide = resolvedIsSideBySide
      isSideBySide = resolvedIsSideBySide
      if resolvedIsSideBySide {
        interactor.isSideBySideLayout = true
      }
      needsStackedPanelHeight = resolvedIsSideBySide
      animatedSafeAreaInsetHeight = safeAreaInsetHeight(isSideBySide: resolvedIsSideBySide)
    }
    .onChange(of: bottomBarHeight) { newValue in
      interactor.updateCanvasChrome { $0.bottomBar = newValue }
    }
    .onChange(of: pageNavigationHeight) { newValue in
      interactor.updateCanvasChrome { $0.pageNavigation = newValue }
    }
    .onChange(of: editorEnvironment.bottomPanel == nil) { hasNoBottomPanel in
      // The panel writes its heights only while it is in the view tree, so a configuration without one clears them.
      guard hasNoBottomPanel else { return }
      interactor.updateCanvasChrome {
        $0.minimizedBottomPanel = 0
        $0.fullBottomPanel = 0
      }
    }
    .safeAreaInset(edge: .top, spacing: 0) { Color.clear.frame(height: zoomPadding) }
    .safeAreaInset(edge: .bottom, spacing: 0) { Color.clear.frame(height: zoomPadding) }
    .safeAreaInset(edge: .bottom, spacing: 0) {
      if !interactor.isPreviewMode {
        ZStack {
          if viewDebugging {
            Color.green.opacity(0.2).border(.green).ignoresSafeArea()
          } else {
            Color.clear
          }
        }
        .modifier(HeightAnimationModifier(targetHeight: animatedSafeAreaInsetHeight))
        .transition(.move(edge: .bottom))
      }
    }
    .overlay {
      if !interactor.isCreating, interactor.isPagesMode {
        PageOverview()
          .safeAreaInset(edge: .bottom, spacing: 0) { Color.clear.frame(height: bottomBarHeight) }
      }
    }
    .overlay(alignment: .bottom) {
      // Keep bottom panel visible during text editing (like Android).
      // The keyboard appears on top of it rather than replacing it.
      if !interactor.isCreating, let bottomPanel = editorEnvironment.bottomPanel, let bottomPanelContext,
         let panel = try? bottomPanel(bottomPanelContext) {
        VStack(spacing: 0) {
          // The panel fills the trailing column, so a spacer would take half of it.
          if !isSideBySide {
            Spacer()
          }
          AnyView(panel)
            .modifier(EndsAtVerticalToolbar())
            .background {
              GeometryReader { geometry in
                let currentHeight = geometry.size.height
                // Record stacked heights only, otherwise `stacked` reserves the column height after a switch.
                Color.clear
                  .task {
                    guard !isSideBySide else { return }
                    interactor.updateCanvasChrome {
                      if $0.minimizedBottomPanel == 0 {
                        $0.fullBottomPanel = currentHeight
                        $0.minimizedBottomPanel = currentHeight
                      }
                    }
                  }
                  .onChange(of: geometry.size.height) { newHeight in
                    guard !isSideBySide else { return }
                    interactor.updateCanvasChrome {
                      // Save full height when no sheet is presented. After a launch in the column the first stacked
                      // height can come under a floating sheet, whose close changes no height, so it counts too.
                      if !interactor.sheet.isPresented || $0.fullBottomPanel == 0, !$0.isBottomPanelMinimized {
                        $0.fullBottomPanel = newHeight
                      }
                      $0.minimizedBottomPanel = newHeight
                    }
                  }
              }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { Color.clear.frame(height: bottomPanelBottomInset) }
        .frame(width: isSideBySide ? column.width : nil)
        .frame(maxWidth: .infinity, alignment: isSideBySide ? .trailing : .center)
        .onPreferenceChange(BottomPanelIsMinimizedKey.self) { newValue in
          // No panel is in the hierarchy to report, so keep the state it had. The panel is also absent for the
          // frames between text mode ending and the timeline coming back, and a default there would leave the
          // canvas holding the full panel height under a minimized timeline.
          guard let newValue else {
            return
          }
          interactor.updateCanvasChrome { $0.isBottomPanelMinimized = newValue }
        }
        .ignoresSafeArea(.keyboard)
      }
    }
    .overlay(alignment: .bottom) {
      VStack {
        Spacer()
        if !interactor.isCreating, !interactor.isPreviewMode {
          ZStack {
            bottomBar(content: nil)
              .disabled(interactor.sheet.isPresented)
              .onPreferenceChange(BottomBarContentGeometryKey.self) { newValue in
                barContentGeometry = newValue
              }
            inspectorBar
          }
          .frame(width: isSideBySide ? column.width : nil)
          .transition(.move(edge: .bottom))
        }
      }
      .frame(maxWidth: .infinity, alignment: isSideBySide ? .trailing : .center)
      .animation(.default, value: interactor.isPreviewMode)
      .ignoresSafeArea(.keyboard)
    }
    .overlay(alignment: .bottom) {
      if isPageNavigationEnabled {
        HStack(alignment: .top) {
          PageNavigation()
            .opacity(isPageNavigationHidden ? 0 : 1)
            .transition(.opacity)
        }
        .frame(height: pageNavigationHeight + 12)
        .animation(.linear(duration: 0.15), value: isPageNavigationHidden)
        .padding(.bottom, isSideBySide ? 0 : bottomBarHeight)
        .padding(.trailing, column.canvasTrailingInset)
      }
    }
    .overlay(alignment: .bottom) {
      KeyboardToolbar()
        .onPreferenceChange(KeyboardToolbarSafeAreaInsetsKey.self) { newValue in
          // The toolbar only exists in text mode, so leaving it reports nil. Keeping the last height means
          // the next entry reserves the toolbar right away, rather than reserving nothing for a frame and
          // zooming the canvas twice.
          if let top = newValue?.top, top != 0 {
            interactor.updateCanvasChrome { $0.keyboardToolbar = top }
          }
        }
    }
    .background {
      GeometryReader { geo in
        Color.clear
          .preference(key: CanvasSafeAreaInsetsKey.self, value: geo.safeAreaInsets)
      }
      .ignoresSafeArea(.keyboard)
    }
    .onPreferenceChange(CanvasSafeAreaInsetsKey.self) { newValue in
      topSafeAreaInset = newValue?.top ?? 0
      bottomSafeAreaInset = newValue?.bottom ?? 0
      trailingSafeAreaInset = newValue?.trailing ?? 0
      interactor.updateCanvasChrome { $0.deviceSafeArea = newValue?.bottom ?? 0 }
    }
    .background {
      if layout != .stacked {
        GeometryReader { geo in
          Color.clear
            .preference(
              key: LayoutGeometryKey.self,
              value: LayoutGeometry(width: geo.size.width, minX: geo.frame(in: .global).minX),
            )
        }
        // The whole editor, with the navigation bar and the system bars, decides the layout. The hinge is reported
        // here only, not to a view inside the safe area.
        GeometryReader { geo in
          Color.clear
            .preference(
              key: EditorGeometryKey.self,
              value: EditorGeometry(size: geo.size, minX: geo.frame(in: .global).minX, division: division(in: geo)),
            )
        }
        .ignoresSafeArea()
        .id(hingeChangeCount)
      }
    }
    .modifier(HingeChangeCounter(count: $hingeChangeCount, isEnabled: layout != .stacked))
    .onPreferenceChange(LayoutGeometryKey.self) { newValue in
      layoutGeometry = newValue
    }
    .onPreferenceChange(EditorGeometryKey.self) { newValue in
      editorGeometry = newValue
    }
    .onChange(of: resolvedIsSideBySide) { newValue in
      // The bottom inset changes in the same update as the trailing inset and without the minimize animation, so a
      // switch moves the canvas once and the engine zooms once.
      isSideBySide = newValue
      if interactor.isSideBySideLayout != newValue {
        interactor.isSideBySideLayout = newValue
      }
      animatedSafeAreaInsetHeight = safeAreaInsetHeight(isSideBySide: newValue)
    }
    .environment(\.imglyIsSideBySideLayout, isSideBySide)
    .preference(key: ColumnWidthKey.self, value: column.width)
    .onChange(of: verticalSizeClass) { newValue in
      interactor.verticalSizeClass = newValue
    }
    // The inset of the resolved layout, so a layout switch and this change report the same value in one update.
    .onChange(of: safeAreaInsetHeight(isSideBySide: resolvedIsSideBySide)) { newValue in
      // Skip animation during initial setup
      if !hasCompletedInitialSetup {
        hasCompletedInitialSetup = true
        animatedSafeAreaInsetHeight = newValue
        // After a launch in the column the first change is a layout switch, so it records the sheet as the switch
        // below does, otherwise the close of a sheet carried into stacked animates the inset.
        wasSheetPresented = interactor.sheet.isPresented && !interactor.allowsExpandedBottomPanelWithSheet
        return
      }

      // A layout switch already set the inset. The sheet check below does not run, so its state is recorded here,
      // otherwise the close of a sheet that was open during the switch animates the inset. Only a sheet that
      // collapses the bottom panel counts: the close of another one changes no inset, so nothing clears its state.
      if newValue == animatedSafeAreaInsetHeight {
        wasSheetPresented = interactor.sheet.isPresented && !interactor.allowsExpandedBottomPanelWithSheet
        return
      }
      // The first stacked panel height after a launch in the column applies at once, as a layout switch does. The
      // current value, because this change can report a height from before the panel was measured.
      if needsStackedPanelHeight, interactor.canvasChrome.minimizedBottomPanel > 0 {
        needsStackedPanelHeight = false
        animatedSafeAreaInsetHeight = safeAreaInsetHeight
        return
      }

      // Check if we're entering or exiting text mode
      let isInTextMode = interactor.editMode == .text
      let isTextModeTransition = wasInTextMode != isInTextMode
      wasInTextMode = isInTextMode

      // Never animate when transitioning to/from text mode to avoid glitches
      // with keyboard appearance. The bottom panel stays visible but the
      // canvas safe area adjusts instantly.
      if isTextModeTransition || isInTextMode {
        animatedSafeAreaInsetHeight = newValue
        return
      }

      // Check if sheet presentation state is changing (opening or closing).
      // When sheet opens, the timeline hides. When sheet closes, the timeline returns.
      // In both cases, skip the canvas animation to avoid visual glitches.
      let isSheetPresented = interactor.sheet.isPresented
      let isSheetStateChanging = wasSheetPresented != isSheetPresented
      wasSheetPresented = isSheetPresented

      if isSheetStateChanging {
        animatedSafeAreaInsetHeight = newValue
        return
      }

      // Animate height changes when not in text mode (bottom panel minimize/expand)
      isBottomPanelAnimating = true
      if #available(iOS 17.0, *) {
        withAnimation(editorEnvironment.bottomPanelAnimation ?? .imgly.timelineMinimizeMaximize) {
          animatedSafeAreaInsetHeight = newValue
        } completion: {
          isBottomPanelAnimating = false
        }
      } else {
        withAnimation(editorEnvironment.bottomPanelAnimation ?? .imgly.timelineMinimizeMaximize) {
          animatedSafeAreaInsetHeight = newValue
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
          isBottomPanelAnimating = false
        }
      }
    }
    .fullScreenCover(isPresented: $interactor.isCameraSheetShown) {
      Camera(
        interactor.config.settings,
        config: editorEnvironment.acceptsVideoCapture
          ? .init(captureType: .mixed, captureCount: .multi)
          : .init(captureType: .photo, captureCount: .single),
      ) { result in
        interactor.isCameraSheetShown = false
        switch result {
        case .success(.reaction):
          // Reaction case not handled here.
          break
        case let .success(.capture(captures)):
          interactor.addCameraCaptures(captures, addToBackgroundTrack: editorEnvironment.acceptsVideoCapture)
        case let .failure(error):
          print(error)
        }
      }
    }
    .imgly.camera(isPresented: $interactor.isSystemCameraShown, media: media, onComplete: mediaCompletion)
    .imgly.photoRoll(isPresented: $interactor.isImagePickerShown, media: media,
                     maxSelectionCount: maxSelectionCount, onComplete: mediaCompletion)
    .imgly.photoRollImportOverlay(onError: interactor.handleError)
    .fileImporter(isPresented: $interactor.isSceneFileImporterShown,
                  allowedContentTypes: SceneFileImport.contentTypes) {
      interactor.mergeSceneFile($0)
    }
  }

  private var media: [MediaType] {
    let media: [MediaType] = editorEnvironment.acceptsVideoCapture ? [.image, .movie] : [.image]
    return media.filter {
      interactor.uploadAssetSourceIDs[$0] != nil
    }
  }

  private var maxSelectionCount: Int? {
    isPhotosPickerMultiSelectEnabled ? nil : 1
  }

  private var mediaCompletion: MediaCompletion {
    { result in
      do {
        let assets = try result.get()
        interactor.addAssetsFromImagePicker(assets)
      } catch {
        interactor.handleError(error)
      }
    }
  }
}

/// The hinge of an open foldable, vertical or horizontal.
private func division(in geometry: GeometryProxy) -> CGRect? {
  // The reserved region APIs exist from the iOS 27.1 SDK on, gated for the reason at `AdaptiveNavigationBar`.
  #if canImport(SwiftUI, _version: 8.0.85)
    guard #available(iOS 27.1, *) else { return nil }
    // The open iPhone Duo simulator reports its hinge as inactive.
    return geometry.reservedRegions(kind: .division, options: .includeInactive).first?.frame
  #else
    return nil
  #endif
}

private struct HingeChangeCounter: ViewModifier {
  @Binding var count: Int
  let isEnabled: Bool

  func body(content: Content) -> some View {
    // iOS 27.1 SDK only, for the reason at `AdaptiveNavigationBar`.
    #if canImport(SwiftUI, _version: 8.0.85)
      if #available(iOS 27.1, *) {
        content.onHingeChange(isEnabled: isEnabled) { _, _ in
          count += 1
        }
      } else {
        content
      }
    #else
      content
    #endif
  }
}

/// The width and the global position of the overlays, which keep the safe area.
private struct LayoutGeometry: Equatable {
  let width: CGFloat
  let minX: CGFloat
}

private struct EditorGeometryKey: PreferenceKey {
  static let defaultValue: EditorGeometry? = nil
  static func reduce(value: inout EditorGeometry?, nextValue: () -> EditorGeometry?) {
    value = value ?? nextValue()
  }
}

private struct LayoutGeometryKey: PreferenceKey {
  static let defaultValue: LayoutGeometry? = nil
  static func reduce(value: inout LayoutGeometry?, nextValue: () -> LayoutGeometry?) {
    value = value ?? nextValue()
  }
}

private struct EditorGeometry: Equatable {
  let size: CGSize
  let minX: CGFloat
  let division: CGRect?
}

/// The width of the trailing column, for the sheet that `EditorUI` draws in it.
struct ColumnWidthKey: PreferenceKey {
  static let defaultValue: CGFloat = 0
  static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
    value = max(value, nextValue())
  }
}

private struct CanvasSafeAreaInsetsKey: PreferenceKey {
  static let defaultValue: EdgeInsets? = nil
  static func reduce(value: inout EdgeInsets?, nextValue: () -> EdgeInsets?) {
    value = value ?? nextValue()
  }
}

/// Whether the bottom panel is minimized, or nil while no panel is in the hierarchy to say.
///
/// Text mode takes the timeline out, and a `Bool` would report the absent panel as full height.
@_spi(Internal) public struct BottomPanelIsMinimizedKey: PreferenceKey {
  @_spi(Internal) public static let defaultValue: Bool? = nil
  /// Takes the last panel that reported, and keeps the current value when none did.
  @_spi(Internal) public static func reduce(value: inout Bool?, nextValue: () -> Bool?) {
    value = nextValue() ?? value
  }
}

struct Canvas_Previews: PreviewProvider {
  static var previews: some View {
    defaultPreviews
  }
}

/// Refuses a drag that the canvas cannot take while it is over the canvas, so iOS shows no add badge for it.
private struct CanvasDropDelegate: DropDelegate {
  let interactor: Interactor

  func validateDrop(info: DropInfo) -> Bool {
    interactor.canDrop(info.itemProviders(for: [.item]))
  }

  func performDrop(info: DropInfo) -> Bool {
    interactor.drop(info.itemProviders(for: [.item]))
  }
}
