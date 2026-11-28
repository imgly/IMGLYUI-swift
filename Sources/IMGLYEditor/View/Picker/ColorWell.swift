import SwiftUI

/// A `ColorPicker` that draws `color`, and whose well sets `isPresented` for the editor's color picker,
/// `View.imgly.colorPicker`, instead of opening UIKit's picker.
struct ColorWell<Label: View>: View {
  let color: CGColor
  @Binding var isPresented: Bool
  @ViewBuilder var label: () -> Label

  var body: some View {
    Button {
      isPresented = true
    } label: {
      // The `ColorPicker` only draws. Its well takes a touch before a tap gesture does, and opens UIKit's picker, which
      // takes its title from the well's label and adds no undo step for the pick.
      ColorPicker(selection: .constant(color), label: label)
        .allowsHitTesting(false)
        // A plain button takes a touch only where its label does, and the label takes none without a shape.
        .contentShape(Rectangle())
    }
    // Plain, so that the label keeps its color and a list row does not take the tap of the whole row.
    .buttonStyle(.plain)
    // One element that VoiceOver activates as the button and that reads the well's color.
    .accessibilityElement(children: .combine)
  }
}
