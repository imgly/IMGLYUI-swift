import SwiftUI

/// Custom view that looks like `.pickerStyle(.navigationLink)` but allows to keep the picker open and explore different
/// selections.
struct NavigationLinkPicker<Data: RandomAccessCollection, ElementLabel: View>: View where
  Data.Element: RandomAccessCollection & Hashable,
  Data.Element.Element: Identifiable {
  let title: LocalizedStringResource
  /// A page in a column sheet calls it on each draw, so it must read the current options and not return a copy.
  let data: () -> Data
  var inlineTitle = true
  @Binding var selection: Data.Element.Element.ID?
  var sectionTitle: (_ section: Data.Element) -> LocalizedStringResource? = { _ in nil }
  var topRow: AnyView?

  @ViewBuilder let elementLabel: (_ element: Data.Element.Element, _ isSelected: Bool) -> ElementLabel
  /// The selection's name, which VoiceOver also reads as the row's value.
  let linkLabel: (_ selection: Data.Element.Element?) -> Text

  @Environment(\.imglyColumnSheetNavigation) private var columnSheetNavigation

  private func isSelecetd(_ element: Data.Element.Element) -> Bool {
    selection == element.id
  }

  var body: some View {
    let data = data()
    let selected = data.flatMap(\.self).first(where: isSelecetd)
    if let columnSheetNavigation {
      Button {
        let page = ColumnPickerPage(selection: $selection) { pickerPage(data: self.data(), selection: $0) }
        columnSheetNavigation.page = ColumnPage(title: title, content: AnyView(page))
      } label: {
        HStack {
          label(selected)
          Image(systemName: "chevron.forward")
            .font(.footnote.weight(.semibold))
            .foregroundColor(Color(.tertiaryLabel))
        }
        // A button tints its label, and a navigation link does not.
        .foregroundColor(.primary)
      }
      .accessibilityLabel(Text(title))
      .accessibilityValue(linkLabel(selected))
    } else {
      NavigationLink {
        pickerPage(data: data, selection: $selection)
      } label: {
        label(selected)
      }
      .accessibilityLabel(Text(title))
      .accessibilityValue(linkLabel(selected))
    }
  }

  private func pickerPage(data: Data, selection: Binding<Data.Element.Element.ID?>) -> some View {
    ListPicker(
      data: data,
      selection: selection,
      sectionTitle: sectionTitle,
      topRow: topRow,
      elementLabel: elementLabel,
    )
    .toolbarBackground(.visible, for: .navigationBar)
    .navigationTitle(Text(title))
    .toolbar {
      ToolbarItem(placement: .navigationBarTrailing) {
        SheetDismissButton()
          .sheetDismissButtonStyle()
      }
    }
  }

  private func label(_ selected: Data.Element.Element?) -> some View {
    HStack {
      if inlineTitle {
        Text(title)
      }
      Spacer()
      linkLabel(selected)
        .foregroundColor(.accentColor)
        .lineLimit(1)
    }
  }
}

/// The picker's page in a column sheet. The sheet shows the page instead of its content, so the picker's owner is out
/// of the view tree. The page observes the interactor instead, so a change such as an Undo or a font upload builds
/// `content` with the current options and selection.
private struct ColumnPickerPage<Value, Content: View>: View {
  @Binding var selection: Value
  @ViewBuilder let content: (Binding<Value>) -> Content
  @EnvironmentObject private var interactor: Interactor

  var body: some View {
    content($selection)
  }
}

struct NavigationLinkPicker_Previews: PreviewProvider {
  static var previews: some View {
    defaultPreviews(sheet: .init(.layer(), .text))
  }
}
