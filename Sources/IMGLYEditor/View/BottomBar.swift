import SwiftUI
@_spi(Internal) import IMGLYCoreUI

struct BottomBar: View {
  let content: SheetContent?
  let id: Interactor.BlockID?
  let height: CGFloat
  let bottomSafeAreaInset: CGFloat

  @EnvironmentObject private var interactor: Interactor
  @Environment(\.colorScheme) private var colorScheme
  @Environment(\.imglyIsSideBySideLayout) private var isSideBySideLayout

  private let leadingPadding: CGFloat = 60

  private var isCloseButtonEnabled: Bool {
    content != .pageOverview
  }

  private var isRoot: Bool {
    content == nil
  }

  func button(_ mode: SheetMode) -> some View {
    Button {
      interactor.bottomBarButtonTapped(for: mode)
    } label: {
      mode.label
    }
    .foregroundColor(mode == .delete ? .red : nil)
    .disabled(!isButtonEnabled(mode))
  }

  func isButtonEnabled(_ mode: SheetMode) -> Bool {
    switch mode {
    case .moveUp:
      if content == .pageOverview {
        interactor.canMovePage(interactor.pageOverview.currentPage, .moveUp)
      } else {
        interactor.canBringForward(id)
      }
    case .moveDown:
      if content == .pageOverview {
        interactor.canMovePage(interactor.pageOverview.currentPage, .moveDown)
      } else {
        interactor.canBringBackward(id)
      }
    default:
      true
    }
  }

  func modes(for content: SheetContent?) -> [SheetMode] {
    guard content == .pageOverview else {
      return []
    }

    var modes: [SheetMode] = [.editPage, .addPage]
    if interactor.pageCount > 1 {
      modes += [.moveUp, .moveDown]
    }
    modes.append(.duplicate)
    // Hide resize option when force crop is active to maintain forced dimensions
    if !interactor.isForceCropActive(for: id) {
      modes.append(.resize)
    }
    if interactor.pageCount > 1 {
      modes += [.delete]
    }
    return modes.filter { interactor.isAllowed(interactor.pageOverview.currentPage, $0) }
  }

  @Environment(\.imglyEditorEnvironment) private var editorEnvironment

  private var inspectorBarItems: InspectorBar.Items? {
    editorEnvironment.inspectorBarItems
  }

  private var assetLibrary: some AssetLibrary {
    let categories = AssetLibraryCategory.defaultCategories
    return AnyAssetLibrary(erasing: editorEnvironment.makeAssetLibrary(defaultCategories: categories))
  }

  private var inspectorBarContext: InspectorBar.Context? {
    guard let engine = interactor.engine, let id, engine.block.isValid(id) else {
      return nil
    }
    do {
      return try .init(engine: engine, eventHandler: interactor, assetLibrary: assetLibrary,
                       selection: .init(block: id, engine: engine))
    } catch {
      let error = EditorError(
        "Could not create InspectorBar.Context.\nReason:\n\(error.localizedDescription)",
      )
      interactor.handleErrorWithTask(error)
      return nil
    }
  }

  @State var bottomBarWidth: CGFloat?

  var barItems: some View {
    ScrollView(.horizontal, showsIndicators: false) {
      HStack(spacing: 0) {
        Group {
          if content != .pageOverview, let inspectorBarItems, let inspectorBarContext {
            InspectorBarView(items: inspectorBarItems, context: inspectorBarContext)
              .symbolRenderingMode(.monochrome)
          } else {
            ForEach(modes(for: content)) {
              button($0)
            }
          }
        }
        .fixedSize()
        Spacer()
      }
      .buttonStyle(.bottomBar)
      .labelStyle(.bottomBar)
      .padding(.leading, isCloseButtonEnabled ? leadingPadding : nil)
      .padding([.top, .bottom], 8)
      .frame(minWidth: bottomBarWidth)
      .animation(nil, value: bottomBarWidth)
    }
    .mask {
      // Mask the scroll view so that the fade-out gradients work on a blurred background material.
      Rectangle()
        .overlay {
          HStack {
            LinearGradient(
              gradient: Gradient(
                colors: [.black, .clear],
              ),
              startPoint: UnitPoint(x: 0.8, y: 0.5),
              endPoint: .trailing,
            )
            .frame(width: isCloseButtonEnabled ? leadingPadding : 0)
            Spacer()
            LinearGradient(
              gradient: Gradient(
                colors: [.clear, .black],
              ),
              startPoint: UnitPoint(x: 0.3, y: 0.5),
              endPoint: .trailing,
            )
            .frame(width: 30)
          }
          .frame(maxWidth: .infinity, maxHeight: .infinity)
          .drawingGroup()
          .blendMode(.destinationOut)
        }
        // The scroll view draws under a side safe area, as the timeline does, so the mask reaches there too. Only on
        // the trailing side, otherwise the leading fade moves away from the close button, which the buttons pass under.
        .modifier(IgnoresSafeAreaBesideVerticalToolbar(edges: .trailing))
    }
    .overlay(alignment: .leading) {
      if isCloseButtonEnabled {
        BottomBarCloseButton()
          .padding()
          .buttonStyle(.bottomBar)
      }
    }
    .background {
      GeometryReader { geo in
        Color.clear
          .preference(key: BottomBarWidthKey.self, value: geo.size.width)
      }
    }
    .onPreferenceChange(BottomBarWidthKey.self) { newValue in
      bottomBarWidth = newValue
    }
    .animation(nil, value: content)
  }

  /// In the trailing column the bar's top corner beside the canvas is round, as the corners of a column sheet are.
  private var backgroundShape: UnevenRoundedRectangle {
    UnevenRoundedRectangle(topLeadingRadius: isSideBySideLayout ? ColumnSheet.cornerRadius : 0)
  }

  var bottomBar: some View {
    ZStack {
      BottomToolbar {
        ZStack {
          backgroundShape
            .fill(colorScheme == .dark
              ? Color(uiColor: .secondarySystemBackground)
              : Color(uiColor: .systemBackground))
            .modifier(IgnoresSafeAreaBesideVerticalToolbar(edges: .all))
          barItems
        }
      }
      .background {
        // Apply shadow in background modifier to fix non-touchable bottom bar items
        // on iPhone 8 Plus, iPad Pro 9.7", and potentially other devices.
        backgroundShape
          .inset(by: 1)
          .shadow(color: .black.opacity(0.15), radius: 7, y: 2)
      }
      .opacity(isRoot ? 0 : 1)
      if isRoot {
        RootBottomBar()
      }
    }
  }

  var body: some View {
    VStack(spacing: 0) {
      Color.clear // Fix abrupt view (dis)appearance in safe area during transitions.
        .frame(height: max(0, bottomSafeAreaInset))
      bottomBar
        .frame(height: height)
    }
    .disabled(interactor.isCreating || interactor.sheet.isPresented)
    .imgly.selection(id)
  }
}

private struct BottomBarWidthKey: PreferenceKey {
  static let defaultValue: CGFloat? = nil
  static func reduce(value: inout CGFloat?, nextValue: () -> CGFloat?) {
    value = value ?? nextValue()
  }
}

struct BottomBar_Previews: PreviewProvider {
  static var previews: some View {
    defaultPreviews
  }
}

/// Extends the content into the safe areas of `regions` at `edges`, except on the edge where the system shows a
/// vertical toolbar, such as the closed iPhone Duo's status strip, whose buttons cover what lies under them.
struct IgnoresSafeAreaBesideVerticalToolbar: ViewModifier {
  var regions = SafeAreaRegions.all
  let edges: Edge.Set

  func body(content: Content) -> some View {
    #if canImport(SwiftUI, _version: 8.0.85)
      if #available(iOS 27.1, *) {
        content.modifier(BesideVerticalToolbar(regions: regions, edges: edges))
      } else {
        content.ignoresSafeArea(regions, edges: edges)
      }
    #else
      content.ignoresSafeArea(regions, edges: edges)
    #endif
  }
}

#if canImport(SwiftUI, _version: 8.0.85)
  @available(iOS 27.1, *)
  private struct BesideVerticalToolbar: ViewModifier {
    let regions: SafeAreaRegions
    let edges: Edge.Set
    @Environment(\.toolbarVerticalEdge) private var toolbarVerticalEdge

    func body(content: Content) -> some View {
      var edges = edges
      if toolbarVerticalEdge == .leading {
        edges.remove(.leading)
      } else if toolbarVerticalEdge == .trailing {
        edges.remove(.trailing)
      }
      return content.ignoresSafeArea(regions, edges: edges)
    }
  }
#endif
