import SwiftUI

struct ListPicker<Data: RandomAccessCollection, ElementLabel: View>: View where
  Data.Element: RandomAccessCollection & Hashable,
  Data.Element.Element: Identifiable {
  let data: Data
  @Binding var selection: Data.Element.Element.ID?

  /// The title of a section, or `nil` for a section without a header.
  var sectionTitle: (_ section: Data.Element) -> LocalizedStringResource? = { _ in nil }
  /// A row above the sections, such as an upload button.
  var topRow: AnyView?
  @ViewBuilder let elementLabel: (_ element: Data.Element.Element, _ isSelected: Bool) -> ElementLabel

  private func isSelecetd(_ element: Data.Element.Element) -> Bool {
    selection == element.id
  }

  var body: some View {
    ScrollViewReader { proxy in
      List {
        if let topRow {
          Section { topRow }
        }
        ForEach(data, id: \.sectionId) { element in
          Section {
            ForEach(element) { item in
              Button {
                selection = item.id
              } label: {
                let isSelected = isSelecetd(item)
                elementLabel(item, isSelected)
                  .foregroundColor(isSelected ? .accentColor : .primary)
              }
              // The checkmark of the selected row is the only mark, and VoiceOver skips a hidden icon.
              .accessibilityAddTraits(isSelecetd(item) ? .isSelected : [])
              .id(item.id)
            }
          } header: {
            if let title = sectionTitle(element) {
              Text(title)
            }
          }
        }
      }
      .safeAreaInset(edge: .top) { Color.clear.frame(height: 15) }
      .safeAreaInset(edge: .bottom) { Color.clear.frame(height: 15) }
      .task {
        proxy.scrollTo(selection, anchor: .center)
      }
      .onChange(of: selection) { newValue in
        withAnimation {
          proxy.scrollTo(newValue)
        }
      }
    }
  }
}

private extension RandomAccessCollection where Self: Hashable, Element: Identifiable {
  var sectionId: Int {
    map(\.id).hashValue
  }
}
