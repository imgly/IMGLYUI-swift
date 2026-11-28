import SwiftUI

struct SelectableItem<Content: View>: View {
  let title: String
  let selected: Bool
  @ViewBuilder let content: Content

  var body: some View {
    VStack(spacing: 3) {
      content
        .cornerRadius(8)
        .padding(4)
        .overlay {
          RoundedRectangle(cornerRadius: 10)
            .inset(by: 1)
            .stroke(Color.accentColor, lineWidth: 2)
            .opacity(selected ? 1 : 0)
        }
      Text(title)
        .font(.caption2)
        .lineLimit(1)
        // Keep a long title from widening the item beyond its thumbnail (matches the 80pt thumbnail).
        .frame(maxWidth: 80)
        // The label below also reaches the caption, so VoiceOver would read the title twice.
        .accessibilityHidden(true)
    }
    .accessibilityLabel(title)
    .accessibilityAddTraits(selected ? .isSelected : [])
  }
}
