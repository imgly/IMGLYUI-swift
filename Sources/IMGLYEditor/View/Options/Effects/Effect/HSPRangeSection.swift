@_spi(Internal) import IMGLYCore
@_spi(Internal) import IMGLYCoreUI
import SwiftUI

/// One slider of a hue range effect: the property prefix in front of the range name, and its label.
struct HSPRangeSlider: Hashable {
  let prefix: String
  let label: LocalizedStringResource

  static func == (lhs: Self, rhs: Self) -> Bool {
    lhs.prefix == rhs.prefix
  }

  func hash(into hasher: inout Hasher) {
    hasher.combine(prefix)
  }
}

/// The engine's eight hue ranges, in the order of its values, with the centre hue of each in degrees.
enum HSPRange: String, CaseIterable, Identifiable {
  case red = "Red", orange = "Orange", yellow = "Yellow", green = "Green"
  case aqua = "Aqua", blue = "Blue", purple = "Purple", magenta = "Magenta"

  var id: String {
    rawValue
  }

  var hue: Double {
    switch self {
    case .red: 0
    case .orange: 30
    case .yellow: 60
    case .green: 120
    case .aqua: 180
    case .blue: 240
    case .purple: 270
    case .magenta: 300
    }
  }

  var label: LocalizedStringResource {
    switch self {
    case .red: .imgly.localized("ly_img_editor_sheet_effect_label_hsp_range_red")
    case .orange: .imgly.localized("ly_img_editor_sheet_effect_label_hsp_range_orange")
    case .yellow: .imgly.localized("ly_img_editor_sheet_effect_label_hsp_range_yellow")
    case .green: .imgly.localized("ly_img_editor_sheet_effect_label_hsp_range_green")
    case .aqua: .imgly.localized("ly_img_editor_sheet_effect_label_hsp_range_aqua")
    case .blue: .imgly.localized("ly_img_editor_sheet_effect_label_hsp_range_blue")
    case .purple: .imgly.localized("ly_img_editor_sheet_effect_label_hsp_range_purple")
    case .magenta: .imgly.localized("ly_img_editor_sheet_effect_label_hsp_range_magenta")
    }
  }
}

/// A row of chips that selects one hue range, and the sliders of that range only.
struct HSPRangeSection: View {
  /// The effect's property path without the value name, such as `effect/hsp_selective_adjustments`.
  let path: String
  let sliders: [HSPRangeSlider]
  let selection: Interactor.BlockID?

  @EnvironmentObject private var interactor: Interactor
  @State private var range: HSPRange = .red

  var body: some View {
    Section {
      ScrollView(.horizontal, showsIndicators: false) {
        HStack(spacing: 12) {
          ForEach(HSPRange.allCases) { candidate in
            Button {
              range = candidate
            } label: {
              Circle()
                .fill(Color(hue: candidate.hue / 360, saturation: 0.85, brightness: 0.9))
                .frame(width: 28, height: 28)
                .overlay(Circle().strokeBorder(.background, lineWidth: 2))
                .overlay(Circle().strokeBorder(range == candidate ? Color.accentColor : .secondary.opacity(0.3),
                                               lineWidth: range == candidate ? 2 : 1).padding(-3))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(candidate.label))
            .accessibilityAddTraits(range == candidate ? .isSelected : [])
          }
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 4)
      }
    } header: {
      Text(range.label)
    }
    ForEach(sliders, id: \.self) { slider in
      Section {
        PropertySlider(
          slider.label,
          in: Float(-1) ... Float(1),
          property: .raw("\(path)/\(slider.prefix)\(range.rawValue)"),
          selection: selection,
          defaultValue: 0,
        )
        .id("\(slider.prefix)\(range.rawValue)")
        Capsule()
          .fill(trackGradient(slider.prefix))
          .frame(height: 4)
          .accessibilityHidden(true)
      } header: {
        Text(slider.label)
      }
    }
    Section {
      Button {
        resetRange()
      } label: {
        Text(.imgly.localized("ly_img_editor_sheet_effect_label_hsp_range_reset"))
      }
    }
  }

  /// What the slider does to the range's colour, as on web: a hue sweep, grey to colour, or dark to light.
  private func trackGradient(_ prefix: String) -> LinearGradient {
    let hue = range.hue
    let colors: [Color] = switch prefix {
    case "hue": [-30.0, 0, 30].map { Color(hue: ((hue + $0 + 360).truncatingRemainder(dividingBy: 360)) / 360,
                                           saturation: 0.9, brightness: 0.95) }
    case "saturation": [Color(white: 0.5), Color(hue: hue / 360, saturation: 1, brightness: 1)]
    default: [0.25, 0.9, 1].enumerated().map { index, brightness in
        Color(hue: hue / 360, saturation: index == 2 ? 0.3 : 0.85, brightness: brightness)
      }
    }
    return LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing)
  }

  private func resetRange() {
    guard let selection else { return }
    for slider in sliders {
      _ = interactor.set([selection], property: .raw("\(path)/\(slider.prefix)\(range.rawValue)"),
                         value: Float(0), completion: nil)
    }
    interactor.addUndoStep()
  }
}
