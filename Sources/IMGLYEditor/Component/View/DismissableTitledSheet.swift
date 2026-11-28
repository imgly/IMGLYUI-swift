import SwiftUI
@_spi(Advanced) import SwiftUIIntrospect

@_spi(Internal) public struct DismissableTitledSheet<Content: View>: View {
  let title: LocalizedStringResource
  let content: () -> Content

  @_spi(Internal) public init(_ title: LocalizedStringResource, @ViewBuilder content: @escaping () -> Content) {
    self.title = title
    self.content = content
  }

  @_spi(Internal) public var body: some View {
    TitledSheet(title) {
      content()
        .toolbar {
          ToolbarItem(placement: .navigationBarTrailing) {
            SheetDismissButton()
              .sheetDismissButtonStyle()
          }
        }
    }
  }
}

@_spi(Internal) public struct TitledSheet<Content: View>: View {
  let title: LocalizedStringResource
  let content: () -> Content

  @Environment(\.imglyIsColumnSheet) private var isColumnSheet
  /// Owned here, so a page closes when the sheet's type changes.
  @StateObject private var navigation = ColumnSheetNavigation()

  @_spi(Internal) public init(_ title: LocalizedStringResource, @ViewBuilder content: @escaping () -> Content) {
    self.title = title
    self.content = content
  }

  @_spi(Internal) public var body: some View {
    NavigationView {
      if isColumnSheet, let page = navigation.page {
        ColumnPageView(page: page) { navigation.page = nil }
      } else {
        content()
          .navigationBarTitleDisplayMode(.inline)
          .navigationTitle(Text(title))
          .environment(\.imglyColumnSheetNavigation, isColumnSheet ? navigation : nil)
      }
    }
    .navigationViewStyle(.stack)
    .introspect(.navigationStack, on: .iOS(.v16...)) { navigationController in
      let navigationBar = navigationController.navigationBar
      // Fix cases when `.navigationBarTitleDisplayMode(.inline)` does not work.
      navigationBar.prefersLargeTitles = false
    }
  }
}
