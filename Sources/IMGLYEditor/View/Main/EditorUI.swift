@_spi(Internal) import IMGLYCoreUI
import SwiftUI
@_spi(Advanced) import SwiftUIIntrospect

@_spi(Internal) public struct EditorUI: View {
  @EnvironmentObject private var interactor: Interactor

  @Environment(\.layoutDirection) private var layoutDirection
  @Environment(\.imglyEditorEnvironment) private var editorEnvironment
  @Environment(\.colorScheme) private var colorScheme
  @Environment(\.displayScale) private var displayScale

  @State private var canvasGeometry: Geometry?
  @State private var sheetGeometry: Geometry?
  @State private var columnWidth: CGFloat = 0
  private var sheetGeometryIfPresented: Geometry? {
    interactor.isWindowSheetPresented ? sheetGeometry : nil
  }

  /// In side by side the sheet stays presented while it moves between the window and the column, so the window
  /// binding follows the layout and does not close the sheet.
  private var isWindowSheetPresented: Binding<Bool> {
    Binding {
      interactor.isWindowSheetPresented
    } set: { isPresented in
      if !isPresented, !interactor.isColumnSheetPresented {
        interactor.sheet.isPresented = false
      }
    }
  }

  /// Whether this presentation of the sheet has reported a height the zoom can use. Not read from
  /// `sheetGeometry`: a sheet still animating up has a frame that is not `.zero` and overlaps nothing, and
  /// `onPreferenceChange` sets that frame without the handler that acts on it having run.
  private var hasMeasuredSheet: Bool {
    interactor.presentedSheetHeight > 0
  }

  private var zoomPadding: CGFloat {
    editorEnvironment.zoomPadding ?? 0
  }

  @State private var interactivePopGestureRecognizer: UIGestureRecognizer?

  @_spi(Internal) public var body: some View {
    // The column sheet is a sibling of the canvas and not its overlay: inside an overlay or a background, a
    // `ScrollView` without a stack of its own lays its rows on top of each other.
    ZStack(alignment: .bottomTrailing) {
      Canvas(zoomPadding: zoomPadding) { canvasGeometry = $0 }
        .background {
          Color(uiColor: .systemGroupedBackground)
            .ignoresSafeArea()
        }
        .allowsHitTesting(interactor.isCanvasHitTestingEnabled)
      // Outside the hit-testing switch, because voiceover recording disables the canvas while its sheet is open.
      if interactor.isColumnSheetPresented {
        ColumnSheet()
          .frame(width: columnWidth)
          .transition(.move(edge: .bottom).animation(.easeInOut(duration: ColumnSheet.animationDuration)))
      }
    }
    .onPreferenceChange(ColumnWidthKey.self) { newValue in
      columnWidth = newValue
    }
    // The zoom starts with the dismissal rather than waiting for it, so the canvas travels with the sheet
    // instead of snapping once it has gone. `onDismiss` below still runs at the end, where the interactor
    // needs the sheet to be actually gone.
    .onChange(of: interactor.sheet.isPresented) { isPresented in
      if !isPresented {
        // The state outlives the presentation, so the next sheet would be measured as the one before it. Both
        // resets sit here, where the dismissal starts: `onDismiss` presents a replace path's queued sheet, so
        // zeroing the height there holds only while it stays ahead of that call.
        sheetGeometry = nil
        interactor.presentedSheetHeight = 0
        updateZoom(for: .sheetClosed)
        // The column sheet has no presentation that reports its dismissal.
        if interactor.isSideBySideLayout, !interactor.opensAsSystemSheet {
          interactor.onSheetDismissed()
        }
      }
    }
    .navigationBarTitleDisplayMode(.inline)
    .navigationBarBackButtonHidden(true)
    .introspect(.navigationStack, on: .iOS(.v16...), scope: .ancestor) { navigationController in
      // Delay mutation until the next runloop.
      // https://github.com/siteline/SwiftUI-Introspect/issues/212#issuecomment-1590130815
      DispatchQueue.main.async {
        // Disable swipe-back gesture and restore `onDisappear`
        interactivePopGestureRecognizer = navigationController.interactivePopGestureRecognizer
        interactivePopGestureRecognizer?.isEnabled = false
      }
    }
    .toolbarBackground(.visible, for: .navigationBar)
    .onChange(of: canvasGeometry) { newValue in
      updateZoom(for: .canvasGeometryChanged, canvasGeometry: newValue)
    }
    .onChange(of: interactor.page) { _ in
      updateZoom(for: .pageChanged)
    }
    .onChange(of: interactor.isPagesMode) { newValue in
      if !newValue {
        updateZoom(for: .pageOverviewClosed)
      }
    }
    .onChange(of: interactor.textCursorPosition) { newValue in
      updateZoom(for: .textCursorChanged(newValue))
    }
    .sheet(isPresented: isWindowSheetPresented) {
      // The sheet moved into the trailing column and is still open.
      if interactor.isColumnSheetPresented {
        return
      }
      interactor.onSheetDismissed()
    } content: {
      Sheet()
        .modifier(SystemSheetPresentation())
        .background {
          GeometryReader { geo in
            Color.clear
              .preference(key: SheetGeometryKey.self, value: Geometry(geo, Canvas.safeCoordinateSpace))
          }
        }
        .onPreferenceChange(SheetGeometryKey.self) { newValue in
          sheetGeometry = newValue
        }
        .onChange(of: sheetGeometry) { newValue in
          // A sheet that moved into the trailing column still reports its geometry while it goes away, and the
          // column sheet publishes its own height.
          if newValue?.frame == .zero || interactor.isColumnSheetPresented {
            return
          }
          // The geometry changes on every frame of a presentation or a drag, so only publish real changes.
          let sheetHeight = newValue?.size.height ?? 0
          if interactor.presentedSheetHeight != sheetHeight {
            interactor.presentedSheetHeight = sheetHeight
          }
          updateZoom(for: .sheetGeometryChanged, sheetGeometry: newValue)
        }
        .imgly.errorAlert(isSheet: true)
        // We're setting color scheme and interactor environment object here inside sheet
        // because they are sometimes ignored on iOS 18
        .preferredColorScheme(colorScheme)
        .environmentObject(interactor)
        .environmentObject(interactor.selectedBlockState)
        .environmentObject(interactor.selectionBox)
    }
    .imgly.errorAlert(isSheet: false)
    .modifier(ExportSheet(exportState: interactor.export))
    .modifier(ShareSheet())
    .modifier(CloseConfirmationAlert())
    .onChange(of: displayScale) { newValue in
      interactor.displayScale = newValue
    }
    .onAppear {
      interactor.displayScale = displayScale
      let zoom = interactor.zoomParameters(
        zoomPadding: zoomPadding,
        canvasGeometry: canvasGeometry,
        sheetGeometry: sheetGeometryIfPresented,
        layoutDirection: layoutDirection,
      )
      interactor.loadScene(with: zoom.insets, safeAreaInsets: zoom.safeAreaInsets)
    }
    .imgly.onWillDisappear {
      interactor.onWillDisappear()
    }
    .onDisappear {
      interactivePopGestureRecognizer?.isEnabled = true
    }
    .imgly.onDismiss {
      interactor.onDismiss()
    }
    .modifier(NavigationBarView(items: navigationBarItems ?? { @MainActor _ in [] }, context: navigationBarContext))
  }

  private func updateZoom(for event: ZoomEvent, canvasGeometry: Geometry? = nil, sheetGeometry: Geometry? = nil) {
    // The panel under a sheet reports gone a frame or more before the sheet reports its own height, and fitting
    // the page in between zooms the canvas out into the space the sheet is about to cover and straight back.
    // Only the canvas event waits: it is re-emitted, where a page or cursor change is not, and the sheet's own
    // geometry event ends the wait.
    if case .canvasGeometryChanged = event, interactor.sheet.isPresented, !hasMeasuredSheet {
      return
    }
    let zoom = (
      zoomPadding,
      canvasGeometry ?? self.canvasGeometry,
      sheetGeometry ?? sheetGeometryIfPresented,
      layoutDirection,
    )
    interactor.updateZoom(for: event, with: zoom)
  }

  private var navigationBarItems: NavigationBar.Items? {
    editorEnvironment.navigationBarItems
  }

  private var assetLibrary: some AssetLibrary {
    let categories = AssetLibraryCategory.defaultCategories
    return AnyAssetLibrary(erasing: editorEnvironment.makeAssetLibrary(defaultCategories: categories))
  }

  private var navigationBarContext: NavigationBar.Context {
    .init(engine: interactor.engine,
          eventHandler: interactor,
          state: NavigationBar.State(
            isCreating: interactor.isCreating,
            isExporting: interactor.isExporting,
            viewMode: interactor.viewMode,
            layout: interactor.shownLayout,
          ),
          assetLibrary: assetLibrary)
  }
}

private struct SheetGeometryKey: PreferenceKey {
  static let defaultValue: Geometry? = nil
  static func reduce(value: inout Geometry?, nextValue: () -> Geometry?) {
    value = value ?? nextValue()
  }
}

struct EditorUI_Previews: PreviewProvider {
  static var previews: some View {
    defaultPreviews
  }
}
