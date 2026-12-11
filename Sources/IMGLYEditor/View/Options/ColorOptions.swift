import SwiftUI
@_spi(Internal) import IMGLYCoreUI

struct ColorOptions: View {
  private let title: LocalizedStringResource?
  private let isEnabledBinding: Binding<Bool>?
  /// Whether the color is on for only part of the selection, so neither None nor a preset shows as selected.
  private let isPartlyEnabled: Bool
  /// The distinct colours of the bound selection. A single colour marks the matching preset as
  /// selected; several (a mixed text selection) mark none. Setting always writes one uniform colour.
  @Binding private var colors: [CGColor]
  private let addUndoStep: @MainActor () -> Void
  private let style: ColorPropertyButtonStyle

  init(title: LocalizedStringResource? = nil,
       isEnabled: Binding<Bool>? = nil,
       isPartlyEnabled: Bool = false,
       colors: Binding<[CGColor]>,
       addUndoStep: @escaping @MainActor () -> Void = {},
       style: ColorPropertyButtonStyle = .fill) {
    self.title = title
    isEnabledBinding = isEnabled
    self.isPartlyEnabled = isPartlyEnabled
    _colors = colors
    self.addUndoStep = addUndoStep
    self.style = style
  }

  /// Convenience for call sites bound to a single colour.
  init(title: LocalizedStringResource? = nil,
       isEnabled: Binding<Bool>? = nil,
       color: Binding<CGColor>,
       addUndoStep: @escaping @MainActor () -> Void = {},
       style: ColorPropertyButtonStyle = .fill) {
    let colors = Binding<[CGColor]> {
      [color.wrappedValue]
    } set: { newValue in
      guard let newColor = newValue.first else { return }
      color.wrappedValue = newColor
    }
    self.init(title: title, isEnabled: isEnabled, colors: colors, addUndoStep: addUndoStep, style: style)
  }

  @State private var showColorPicker = false
  @Environment(\.imglyEditorEnvironment) private var editorEnvironment
  @Environment(\.imglyDisplayColor) private var displayColor

  private var colorPalette: [NamedColor] {
    editorEnvironment.colorPalette ?? ColorPalette.defaultValue
  }

  private var presetColors: [NamedColor] {
    let maxColorCount = isEnabledBinding != nil ? 6 : 7
    if colorPalette.count > maxColorCount {
      return colorPalette.dropLast(colorPalette.count - maxColorCount)
    } else {
      return colorPalette
    }
  }

  private var isEnabled: Bool {
    isEnabledBinding?.wrappedValue ?? true
  }

  /// Single-colour view onto `colors` for the colour pickers; a mixed selection shows its first colour.
  private var color: Binding<CGColor> {
    .init {
      colors.first ?? .imgly.black
    } set: { newValue in
      colors = [newValue]
    }
  }

  /// Turns the color on before the picker opens, so the picker starts at the color that the selection then shows. A
  /// selection whose color is on only in part gets the color that the well shows everywhere instead, otherwise its
  /// other part turns on with a color of its own.
  private var isColorPickerPresented: Binding<Bool> {
    .init {
      showColorPicker
    } set: { newValue in
      if newValue, !isEnabled {
        if isPartlyEnabled, let first = colors.first {
          colors = [first]
          // The picker adds an undo step only for a pick, so the turn-on gets its own.
          addUndoStep()
        } else {
          isEnabledBinding?.wrappedValue = true
        }
      }
      showColorPicker = newValue
    }
  }

  var body: some View {
    let colorsWithUndo: Binding<[CGColor]> = .init {
      colors
    } set: { newValue in
      let wasEnabled = isEnabled
      let oldValue = colors
      colors = newValue
      if oldValue != newValue || !wasEnabled {
        addUndoStep()
      }
    }

    HStack {
      if let isEnabledBinding {
        NoColorButton(isEnabled: isEnabledBinding, isPartlyEnabled: isPartlyEnabled)
        Spacer()
      }
      ForEach(presetColors) {
        ColorPropertyButton(
          name: $0.name,
          color: $0.color,
          isEnabled: isEnabled,
          selection: colorsWithUndo,
          style: style,
        )
        Spacer()
      }

      ColorWell(color: displayColor(color.wrappedValue), isPresented: isColorPickerPresented) {
        EmptyView()
      }
      .labelsHidden()
      .accessibilityLabel(Text(.imgly.localized("ly_img_editor_sheet_color_picker_title")))
      .imgly.colorPicker(title, isPresented: $showColorPicker, selection: color) { started in
        if !started {
          addUndoStep()
        }
      }
      .onChange(of: showColorPicker) { newValue in
        if newValue {
          colorsWithUndo.wrappedValue = colors
        }
      }
    }
  }
}

struct ColorOptions_Previews: PreviewProvider {
  @State static var color: CGColor = .imgly.blue

  static var previews: some View {
    VStack {
      ColorOptions(isEnabled: .constant(true), color: $color)
      ColorOptions(isEnabled: .constant(false), color: $color)
    }
    .labelStyle(.iconOnly)
  }
}
