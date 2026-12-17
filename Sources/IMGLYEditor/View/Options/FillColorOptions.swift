@_spi(Internal) import IMGLYCore
@_spi(Internal) import IMGLYCoreUI
import SwiftUI

struct FillColorOptions: View {
  /// Observed, so that a change of a selected block refreshes this view.
  @EnvironmentObject private var selectedBlockState: SelectedBlockState
  @EnvironmentObject private var interactor: Interactor
  @Environment(\.imglySelection) private var id

  @Binding var fillType: ColorFillType?

  var body: some View {
    if interactor.supportsFill(id) {
      MenuPicker<[ColorFillType]>(
        title: .imgly.localized("ly_img_editor_sheet_fill_stroke_label_type"),
        data: ColorFillType.offered,
        selection: $fillType,
      )
      // Captions sync only the solid color across the track, so they keep a solid fill.
      .disabled(interactor.sheet.content == .caption)
      .accessibilityLabel("Fill Type")

      if interactor.isGradientFill(id), fillType?.isGradient == true {
        GradientOptions()
      } else if interactor.isSolidFill(id) {
        let colorsBinding = interactor.bind(
          id,
          property: .key(.fillSolidColor),
          default: [CGColor.imgly.black],
          getter: colorsGetter,
          setter: colorsSetter,
          completion: Interactor.Completion.set(property: .key(.fillEnabled), value: true),
        )
        ColorOptions(title: .imgly.localized("ly_img_editor_sheet_fill_stroke_color_picker_title_fill"),
                     isEnabled: interactor.bind(id, property: .key(.fillEnabled), default: false),
                     colors: colorsBinding,
                     addUndoStep: interactor.addUndoStep)
          .accessibilityElement(children: .contain)
          .accessibilityLabel(Text(.imgly.localized("ly_img_editor_sheet_fill_stroke_color_picker_title_fill")))
      }
    }
  }

  /// The distinct colours across the effective text range (or the solid fill colour for non-text
  /// blocks). A single colour marks the matching preset as selected; several mark none.
  /// - Note: Reading the text colours instead of the fill property is also a workaround for an
  ///         engine issue where the state is not consistent when switching between solid and
  ///         gradient color fill mode.
  let colorsGetter: Interactor.PropertyGetter<[CGColor]> = { engine, id, _, property in
    do {
      // A caption's visible colour is a run colour (like text), not `fill/solid/color`, so read it via the
      // text-colour API. Captions use the whole-block range: the engine only registers the caption-track
      // colour sync for a whole-block `setTextColor` (from<0 && to<0). Text uses `textStyleTarget`.
      let type = try engine.block.getType(id)
      let isCaption = type == Interactor.BlockType.caption.rawValue
      if type == Interactor.BlockType.text.rawValue || isCaption {
        let (target, range) = try engine.block.textStyleTarget(id)
        var distinct: [Interactor.Color] = []
        for color in try engine.block.getTextColors(target, in: range) where !distinct.contains(color) {
          distinct.append(color)
        }
        let cgColors = distinct.compactMap(\.cgColor)
        if !cgColors.isEmpty {
          return cgColors
        }
      }
      return [try engine.block.get(id, property: property)]
    } catch {
      return [.imgly.black]
    }
  }

  /// Applies the first colour uniformly — to the effective text range for text blocks, or to the
  /// fill property otherwise.
  let colorsSetter: Interactor.PropertySetter<[CGColor]> = { engine, blocks, _, property, value, completion in
    var didChange = false

    if let newColor = value.first, let color = Interactor.Color(cgColor: newColor) {
      try blocks.forEach {
        let blockType = try engine.block.getType($0)

        let isCaption = blockType == Interactor.BlockType.caption.rawValue
        if blockType == Interactor.BlockType.text.rawValue || isCaption {
          // Whole-block range for captions: the engine only registers the caption-track colour sync for a
          // whole-block `setTextColor` (from<0 && to<0). Text uses `textStyleTarget`.
          let (target, range) = try engine.block.textStyleTarget($0)
          let originalColors = try engine.block.getTextColors(target, in: range)
          let keepsColors = !originalColors.isEmpty && originalColors.allSatisfy {
            isUnchanged($0, color: color, cgColor: newColor)
          }
          if !keepsColors {
            didChange = true
            try engine.block.setTextColor(target, color: color, in: range)
          }
        } else {
          let originalColor: Interactor.Color = try engine.block.get($0, property: property)
          if !isUnchanged(originalColor, color: color, cgColor: newColor) {
            didChange = true
            try engine.block.set($0, property: property, value: newColor)
          }
        }
      }
    }
    return try (completion?(engine, blocks, didChange) ?? false) || didChange
  }
}

/// `Color(cgColor:)` reads a Gray `CGColor` as RGB. Treat an identical `CGColor` as unchanged to preserve the original
/// engine color space.
func isUnchanged(_ original: Interactor.Color, color: Interactor.Color, cgColor: CGColor) -> Bool {
  original == color || original.cgColor == cgColor
}

/// The colors of a gradient, and the angle of a linear or conical one: the fill of the selected block, or with
/// `.strokeFill` the fill that paints its stroke.
struct GradientOptions: View {
  @EnvironmentObject private var interactor: Interactor
  @Environment(\.imglySelection) private var id

  var propertyBlock: PropertyBlock = .fill

  /// The stroke's labels differ from the fill's, so a sheet that shows both gradients names each control once.
  private var labelPrefix: String {
    propertyBlock == .strokeFill ? "Stroke " : ""
  }

  private var style: ColorPropertyButtonStyle {
    propertyBlock == .strokeFill ? .stroke : .fill
  }

  var body: some View {
    if interactor.isGradientFill(id, propertyBlock) {
      let stops = colorStops()
      ColorOptions(title: .imgly.localized("ly_img_editor_sheet_gradient_color_picker_title_start"),
                   color: gradientBinding(0, defaultValue: .imgly.black),
                   addUndoStep: interactor.addUndoStep,
                   style: style)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(labelPrefix)Gradient Start Color")
      // A radial gradient has no angle.
      if let angle = angleBinding() {
        MeasurementScalePicker(value: angle, unit: UnitAngle.degrees, in: -180 ... 180,
                               tickStep: 3, tickSpacing: 10) { started in
          if !started {
            interactor.addUndoStep()
          }
        }
        .accessibilityLabel("\(labelPrefix)Gradient Angle")
      }
      // The canvas can add stops between the two ends, so the end is the last stop, not the second.
      ColorOptions(title: .imgly.localized("ly_img_editor_sheet_gradient_color_picker_title_end"),
                   color: gradientBinding(max(stops.count - 1, 1), defaultValue: .imgly.black),
                   addUndoStep: interactor.addUndoStep,
                   style: style)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(labelPrefix)Gradient End Color")
        // An empty view never appears, so the handles start here. Both gradients of a sheet appear at once, so the
        // first one takes the handles.
        .onAppear {
          if interactor.editMode != .handles {
            interactor.editGradientOnCanvas(id, propertyBlock)
          }
        }
      canvasEditOptions(stops: stops)
    }
  }

  /// While the canvas shows this gradient's handles: the stops to select, the color of the selected stop and its
  /// removal. The engine sizes the handles' touch targets.
  @ViewBuilder private func canvasEditOptions(stops: [GradientColorStop]) -> some View {
    if interactor.isEditingGradientOnCanvas(id, propertyBlock) {
      let selected = interactor.selectedGradientStop
      HStack(spacing: 12) {
        ForEach(Array(stops.enumerated()), id: \.offset) { index, stop in
          Button {
            interactor.selectGradientStop(index)
          } label: {
            Circle()
              .fill(Color(cgColor: stop.color.cgColor ?? .imgly.black))
              .overlay(Circle().strokeBorder(Color.accentColor, lineWidth: index == selected ? 3 : 0))
              .frame(width: 32, height: 32)
              .frame(minWidth: 44, minHeight: 44)
          }
          .accessibilityLabel("\(labelPrefix)Gradient Stop \(index + 1)")
          .accessibilityAddTraits(index == selected ? .isSelected : [])
        }
        Spacer()
        Button {
          interactor.removeSelectedGradientStop()
        } label: {
          Label { Text(.imgly.localized("ly_img_editor_sheet_gradient_button_remove_stop")) } icon: {
            Image(systemName: "trash")
          }
          .labelStyle(.iconOnly)
          .frame(minWidth: 44, minHeight: 44)
        }
        // The engine keeps at least two stops.
        .disabled(!stops.indices.contains(selected) || stops.count <= 2)
        .accessibilityLabel("\(labelPrefix)Remove Gradient Stop")
      }
      if stops.indices.contains(selected) {
        ColorOptions(title: .imgly.localized("ly_img_editor_sheet_gradient_color_picker_title_selected_stop"),
                     color: gradientBinding(selected, defaultValue: .imgly.black),
                     addUndoStep: interactor.addUndoStep,
                     style: style)
          .accessibilityElement(children: .contain)
          .accessibilityLabel("\(labelPrefix)Selected Gradient Stop Color")
      }
    }
  }

  private func colorStops() -> [GradientColorStop] {
    guard let id, let engine = interactor.engine else { return [] }
    return (try? engine.block.get(id, propertyBlock, property: .key(.fillGradientColors))) ?? []
  }
}

// MARK: - Helpers

extension GradientOptions {
  typealias GradientColorStop = Interactor.GradientColorStop

  private func gradientBinding(_ index: Int, defaultValue: CGColor) -> Binding<CGColor> {
    let propertyBlock = propertyBlock
    let getter: Interactor.PropertyGetter<CGColor> = { engine, id, _, _ in
      do {
        let colorStops: [GradientColorStop] = try engine.block
          .get(id, propertyBlock, property: .key(.fillGradientColors))
        // A gradient from the API can have one stop, so the end stop can be missing.
        guard colorStops.indices.contains(index) else { return defaultValue }
        return colorStops[index].color.cgColor ?? defaultValue
      } catch {
        return defaultValue
      }
    }

    let setter: Interactor.PropertySetter<CGColor> = { engine, blocks, _, _, value, completion in
      var didChange = false

      try blocks.forEach {
        guard let color = Interactor.Color(cgColor: value) else { return }
        var colorStops: [GradientColorStop] = try engine.block
          .get($0, propertyBlock, property: .key(.fillGradientColors))
        guard colorStops.indices.contains(index) else { return }

        let original = colorStops[index]
        if !isUnchanged(original.color, color: color, cgColor: value) {
          didChange = true
          let modified = GradientColorStop(color: color, stop: original.stop)
          colorStops[index] = modified

          try engine.block.set($0, propertyBlock, property: .key(.fillGradientColors), value: colorStops)
        }
      }

      return try (completion?(engine, blocks, didChange) ?? false) || didChange
    }

    return interactor.bind(
      id,
      propertyBlock,
      property: .key(.fillGradientColors),
      default: defaultValue,
      getter: getter,
      setter: setter,
    )
  }

  private func angleBinding() -> Binding<Double>? {
    if interactor.isLinearGradientFill(id, propertyBlock) {
      return gradientAngleBinding()
    }
    if interactor.isConicalGradientFill(id, propertyBlock) {
      return conicalAngleBinding()
    }
    return nil
  }

  /// The start of the sweep in degrees, clockwise from 3 o'clock, as the linear angle counts its direction.
  private func conicalAngleBinding() -> Binding<Double> {
    let propertyBlock = propertyBlock
    let property: Property = .key(.fillGradientConicalAngle)
    let getter: Interactor.PropertyGetter<Double> = { engine, id, _, _ in
      // A switch to Solid replaces the fill or destroys the stroke fill, so a re-read finds no conical gradient.
      guard let radians: Float = try? engine.block.get(id, propertyBlock, property: property) else {
        return 0
      }
      // An angle from the API can lie outside one turn, and the picker shows −180 ... 180.
      let degrees = (Double(radians) * 180 / .pi).truncatingRemainder(dividingBy: 360)
      if degrees > 180 {
        return degrees - 360
      }
      if degrees < -180 {
        return degrees + 360
      }
      return degrees
    }
    let setter: Interactor.PropertySetter<Double> = { engine, blocks, _, _, value, completion in
      let radians = Float(value * .pi / 180)
      let changed = try blocks.filter { id in
        let current: Float = try engine.block.get(id, propertyBlock, property: property)
        return current != radians
      }
      try changed.forEach { try engine.block.set($0, propertyBlock, property: property, value: radians) }
      let didChange = !changed.isEmpty
      return try (completion?(engine, blocks, didChange) ?? false) || didChange
    }
    return interactor.bind(id, property: .key(.fillGradientColors), default: 0, getter: getter, setter: setter)
  }

  private func gradientAngleBinding() -> Binding<Double> {
    let propertyBlock = propertyBlock
    let properties: [Property] = [
      .key(.fillGradientLinearStartX),
      .key(.fillGradientLinearStartY),
      .key(.fillGradientLinearEndX),
      .key(.fillGradientLinearEndY),
    ]

    let gradientAngleGetter: Interactor.PropertyGetter<Double> = { engine, id, _, _ in
      // A switch to Solid replaces the fill or destroys the stroke fill, so a re-read finds no linear gradient.
      guard let points: [Float] = try? properties.map({ try engine.block.get(id, propertyBlock, property: $0) }) else {
        return 0
      }
      let pointsCG = points.map { Double($0) }
      let start = CGPoint(x: pointsCG[0], y: pointsCG[1])
      let end = CGPoint(x: pointsCG[2], y: pointsCG[3])
      return self.controlPointsToAngle(points: (start, end))
    }

    let gradientAngleSetter: Interactor.PropertySetter<Double> = { engine, blocks, _, _, value, completion in
      let (start, end) = self.angleToControlPoints(angle: CGFloat(value))
      let points = [start.x, start.y, end.x, end.y]

      let changed = try blocks.filter { id in
        try points.enumerated().contains { index, value in
          let currentValue: Float = try engine.block.get(id, propertyBlock, property: properties[index])
          return currentValue != Float(value)
        }
      }

      try changed.forEach { id in
        try points.enumerated().forEach { index, value in
          try engine.block.set(id, propertyBlock, property: properties[index], value: Float(value))
        }
      }

      let didChange = !changed.isEmpty
      return try (completion?(engine, blocks, didChange) ?? false) || didChange
    }

    return interactor.bind(
      id,
      property: .key(.fillGradientColors),
      default: 0,
      getter: gradientAngleGetter,
      setter: gradientAngleSetter,
    )
  }

  private func angleToControlPoints(angle: Double) -> (CGPoint, CGPoint) {
    let absRotationInDegrees = ((angle.truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360))
    let slope = tan(absRotationInDegrees * .pi / 180)

    var startX: Double
    var startY: Double
    var endX: Double
    var endY: Double

    switch absRotationInDegrees {
    case 0 ... 45, 315 ... 360:
      startX = 0
      startY = 0.5 - 0.5 * slope
      endX = 1
      endY = 0.5 + 0.5 * slope
    case 135 ... 225:
      startX = 1
      startY = 0.5 + 0.5 * slope
      endX = 0
      endY = 0.5 - 0.5 * slope
    case 45 ... 135:
      startX = 0.5 - 0.5 / slope
      startY = 0.0
      endX = 0.5 + 0.5 / slope
      endY = 1.0
    default:
      startX = 0.5 + 0.5 / slope
      startY = 1.0
      endX = 0.5 - 0.5 / slope
      endY = 0.0
    }

    let start = CGPoint(x: startX, y: startY)
    let end = CGPoint(x: endX, y: endY)
    return (start, end)
  }

  private func controlPointsToAngle(points: (CGPoint, CGPoint)) -> Double {
    let x = points.1.x - points.0.x
    let y = points.1.y - points.0.y
    return (atan2(y, x) * 180) / Double.pi
  }
}
