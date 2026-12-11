import Foundation
@_spi(Internal) import IMGLYCore
@_spi(Internal) import IMGLYCoreUI
import IMGLYEngine
import SwiftUI

struct EffectProperty: Identifiable {
  struct EnumOption: Identifiable {
    let id: String
    let label: LocalizedStringResource
  }

  struct AssetContext {
    let sourceID: String
    let assetResult: AssetResult
    var assetProperty: AssetProperty
  }

  enum Value {
    case float(range: ClosedRange<Float>, defaultValue: Float?)
    case double(range: ClosedRange<Double>, defaultValue: Double?)
    case color(supportsOpacity: Bool, defaultValue: CGColor?)
    case boolean(defaultValue: Bool)
    case `enum`(options: [EnumOption], defaultValue: String?)
    /// Chips that pick one of eight hue ranges, and a slider per entry for that range.
    case hspRanges(sliders: [HSPRangeSlider])
  }

  /// How a `.float`/`.double` value renders. Declared with the property
  /// instead of guessed from its range in the view, so the same range can
  /// be a slider for one property and a stepper for another.
  enum ControlKind {
    /// A drag control. `nil` steps by 1% of the range. The default for
    /// every property.
    case slider(step: Float?)
    /// Buttons that move the value by a fixed amount, for a value users
    /// know the number for.
    case stepper(step: Float)
  }

  let label: LocalizedStringResource
  let value: Value
  let property: Property
  let id: Interactor.BlockID?
  var assetContext: AssetContext?
  var controlKind: ControlKind = .slider(step: nil)

  static func properties(for filter: Filter, and selection: Interactor.BlockID?) -> [EffectProperty] {
    let isLUT = filter == .lut
    let property = isLUT ? "lut_filter" : "duotone_filter"
    let intensity = EffectProperty(
      label: .imgly.localized("ly_img_editor_sheet_filter_label_intensity"),
      value: .float(range: isLUT ? 0 ... 1 : -1 ... 1, defaultValue: 1),
      property: .raw("effect/\(property)/intensity"),
      id: selection,
    )
    return [intensity]
  }

  static func properties(for blur: Interactor.BlurType, and selection: Interactor.BlockID?) -> [EffectProperty] {
    switch blur {
    case .radial:
      [EffectProperty(
        label: .imgly.localized("ly_img_editor_sheet_blur_label_intensity"),
        value: .float(range: 0 ... 100, defaultValue: 30),
        property: .key(.blurRadialBlurRadius),
        id: selection,
      ),
      EffectProperty(
        label: .imgly.localized("ly_img_editor_sheet_blur_label_gradient_size"),
        value: .float(range: 0 ... 1000, defaultValue: 50),
        property: .key(.blurRadialGradientRadius),
        id: selection,
      ),
      EffectProperty(
        label: .imgly.localized("ly_img_editor_sheet_blur_label_non_blurred_size"),
        value: .float(range: 0 ... 1000, defaultValue: 75),
        property: .key(.blurRadialRadius),
        id: selection,
      ),
      EffectProperty(
        label: .imgly.localized("ly_img_editor_sheet_blur_label_point_x"),
        value: .float(range: 0 ... 1, defaultValue: 0.5),
        property: .key(.blurRadialX),
        id: selection,
      ),
      EffectProperty(
        label: .imgly.localized("ly_img_editor_sheet_blur_label_point_y"),
        value: .float(range: 0 ... 1, defaultValue: 0.5),
        property: .key(.blurRadialY),
        id: selection,
      )]
    case .mirrored:
      [EffectProperty(
        label: .imgly.localized("ly_img_editor_sheet_blur_label_intensity"),
        value: .float(range: 0 ... 100, defaultValue: 30),
        property: .key(.blurMirroredBlurRadius),
        id: selection,
      ),
      EffectProperty(
        label: .imgly.localized("ly_img_editor_sheet_blur_label_gradient_size"),
        value: .float(range: 0 ... 1000, defaultValue: 50),
        property: .key(.blurMirroredGradientSize),
        id: selection,
      ),
      EffectProperty(
        label: .imgly.localized("ly_img_editor_sheet_blur_label_non_blurred_size"),
        value: .float(range: 0 ... 1000, defaultValue: 75),
        property: .key(.blurMirroredSize),
        id: selection,
      ),
      EffectProperty(
        label: .imgly.localized("ly_img_editor_sheet_blur_label_point_x1"),
        value: .float(range: 0 ... 1, defaultValue: 0),
        property: .key(.blurMirroredX1),
        id: selection,
      ),
      EffectProperty(
        label: .imgly.localized("ly_img_editor_sheet_blur_label_point_y1"),
        value: .float(range: 0 ... 1, defaultValue: 0.5),
        property: .key(.blurMirroredY1),
        id: selection,
      ),
      EffectProperty(
        label: .imgly.localized("ly_img_editor_sheet_blur_label_point_x2"),
        value: .float(range: 0 ... 1, defaultValue: 1),
        property: .key(.blurMirroredX2),
        id: selection,
      ),
      EffectProperty(
        label: .imgly.localized("ly_img_editor_sheet_blur_label_point_y2"),
        value: .float(range: 0 ... 1, defaultValue: 0.5),
        property: .key(.blurMirroredY2),
        id: selection,
      )]
    case .uniform:
      [EffectProperty(
        label: .imgly.localized("ly_img_editor_sheet_blur_label_intensity"),
        value: .float(range: 0 ... 1, defaultValue: 0.2),
        property: .key(.blurUniformIntensity),
        id: selection,
      )]
    case .linear:
      [EffectProperty(
        label: .imgly.localized("ly_img_editor_sheet_blur_label_intensity"),
        value: .float(range: 0 ... 100, defaultValue: 30),
        property: .key(.blurLinearBlurRadius),
        id: selection,
      ),
      EffectProperty(
        label: .imgly.localized("ly_img_editor_sheet_blur_label_point_x1"),
        value: .float(range: 0 ... 1, defaultValue: 0.5),
        property: .key(.blurLinearX1),
        id: selection,
      ),
      EffectProperty(
        label: .imgly.localized("ly_img_editor_sheet_blur_label_point_y1"),
        value: .float(range: 0 ... 1, defaultValue: 0.5),
        property: .key(.blurLinearY1),
        id: selection,
      ),
      EffectProperty(
        label: .imgly.localized("ly_img_editor_sheet_blur_label_point_x2"),
        value: .float(range: 0 ... 1, defaultValue: 1),
        property: .key(.blurLinearX2),
        id: selection,
      ),
      EffectProperty(
        label: .imgly.localized("ly_img_editor_sheet_blur_label_point_y2"),
        value: .float(range: 0 ... 1, defaultValue: 1),
        property: .key(.blurLinearY2),
        id: selection,
      )]
    default:
      []
    }
  }

  /// The controls of the parameters that the program of a custom_shader effect declares. A label is the localization of
  /// `ly_img_editor_sheet_effect_label_custom_shader_<name>`, or `..._<name>_option_<value>` for an option, when the
  /// app has one. Otherwise it is the label of the definition in the language of `locale`, then in English, then the
  /// parameter name.
  @MainActor
  static func customShaderProperties(
    engine: Engine,
    effect: Interactor.BlockID,
    locale: Foundation.Locale = .current,
  ) -> [EffectProperty] {
    guard let id = try? engine.block.getCustomShaderProgramId(effect), !id.isEmpty,
          let program = try? engine.block.getCustomShaderProgram(id) else { return [] }
    return customShaderProperties(
      program: program,
      block: effect,
      propertyPrefix: "effect/custom_shader/parameter/",
      labelKeyPrefix: "ly_img_editor_sheet_effect_label_custom_shader_",
      locale: locale,
    )
  }

  /// The controls of the parameters of `program` on `block`. The property of a parameter is
  /// `<propertyPrefix><type>/<name>`. A label is the localization of `<labelKeyPrefix><name>`, or
  /// `<labelKeyPrefix><name>_option_<value>` for an option, when the app has one. Otherwise it is the label of the
  /// definition in the language of `locale`, then in English, then the parameter name.
  static func customShaderProperties(
    program: CustomShaderProgramDefinition,
    block: Interactor.BlockID,
    propertyPrefix: String,
    labelKeyPrefix: String,
    locale: Foundation.Locale = .current,
  ) -> [EffectProperty] {
    let language = locale.language.languageCode?.identifier ?? "en"
    let pick = { (labels: [String: String], fallback: String, key: String) -> LocalizedStringResource in
      let text = LocalizationTable.imglyCoreUI.localizedStringIfPresent(forKey: key)
        ?? labels[locale.identifier(.bcp47)] ?? labels[language] ?? labels["en"] ?? fallback
      // The label is the customer's own text, so it is no key of a strings table.
      return LocalizedStringResource(stringLiteral: text)
    }
    // The same key as on Android, where a resource name allows only letters, digits and "_".
    let key = { (parts: String...) in
      labelKeyPrefix + parts.map { part in
        String(part.map { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "_") ? $0 : "_" })
      }.joined(separator: "_option_")
    }
    return program.parameters.compactMap { parameter -> EffectProperty? in
      switch parameter {
      case let .float(name, label, defaultValue, minimum, maximum):
        EffectProperty(
          label: pick(label, name, key(name)),
          value: .float(range: minimum ... maximum, defaultValue: defaultValue),
          property: .raw("\(propertyPrefix)float/\(name)"),
          id: block,
        )
      case let .enumeration(name, label, options, defaultValue):
        EffectProperty(
          label: pick(label, name, key(name)),
          value: .enum(
            options: options.map { EnumOption(id: $0.value, label: pick($0.label, $0.value, key(name, $0.value))) },
            defaultValue: defaultValue,
          ),
          property: .raw("\(propertyPrefix)enum/\(name)"),
          id: block,
        )
      case let .color(name, label, red, green, blue, alpha):
        EffectProperty(
          label: pick(label, name, key(name)),
          value: .color(
            supportsOpacity: true,
            defaultValue: CGColor(srgbRed: CGFloat(red), green: CGFloat(green), blue: CGFloat(blue),
                                  alpha: CGFloat(alpha)),
          ),
          property: .raw("\(propertyPrefix)color/\(name)"),
          id: block,
        )
      // A newer engine can declare a parameter type that this editor has no control for, so it shows none.
      @unknown default:
        nil
      }
    }
  }

  // swiftlint:disable cyclomatic_complexity
  static func properties(for effect: Interactor.EffectType, and selection: Interactor.BlockID?) -> [EffectProperty] {
    switch effect {
    case .pixelize:
      [
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_pixelize_horizontal_count"),
          value: .float(range: 5 ... 50, defaultValue: 20),
          property: .key(.effectPixelizeHorizontalPixelSize),
          id: selection,
          controlKind: .slider(step: 1),
        ),
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_pixelize_vertical_count"),
          value: .float(range: 5 ... 50, defaultValue: 20),
          property: .key(.effectPixelizeVerticalPixelSize),
          id: selection,
          controlKind: .slider(step: 1),
        ),
      ]
    case .radialPixel:
      [
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_radial_pixel_row_pixels"),
          value: .float(range: 0.05 ... 1, defaultValue: 0.1),
          property: .key(.effectRadialPixelRadius),
          id: selection,
        ),
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_radial_pixel_row_size"),
          value: .float(range: 0.01 ... 1, defaultValue: 0.01),
          property: .key(.effectRadialPixelSegments),
          id: selection,
        ),
      ]
    case .crossCut:
      [
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_cross_cut_horizontal_cuts"),
          value: .float(range: 1 ... 10, defaultValue: 5),
          property: .key(.effectCrossCutSlices),
          id: selection,
          controlKind: .stepper(step: 1),
        ),
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_cross_cut_horizontal_offset"),
          value: .float(range: 0 ... 1, defaultValue: 0.07),
          property: .key(.effectCrossCutOffset),
          id: selection,
        ),
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_cross_cut_vertical_offset"),
          value: .float(range: 0 ... 1, defaultValue: 0.5),
          property: .key(.effectCrossCutSpeedV),
          id: selection,
        ),
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_cross_cut_variation"),
          value: .float(range: 0 ... 1, defaultValue: 1),
          property: .key(.effectCrossCutTime),
          id: selection,
        ),
      ]
    case .liquid:
      [
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_liquid_intensity"),
          value: .float(range: 0 ... 1, defaultValue: 0.06),
          property: .key(.effectLiquidAmount),
          id: selection,
        ),
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_liquid_scale"),
          value: .float(range: 0 ... 1, defaultValue: 0.62),
          property: .key(.effectLiquidScale),
          id: selection,
        ),
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_liquid_variation"),
          value: .float(range: 0 ... 1, defaultValue: 0.5),
          property: .key(.effectLiquidTime),
          id: selection,
        ),
      ]
    case .outliner:
      [
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_outliner_intensity"),
          value: .float(range: 0 ... 1, defaultValue: 0.5),
          property: .key(.effectOutlinerAmount),
          id: selection,
        ),
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_outliner_blending"),
          value: .float(range: 0 ... 1, defaultValue: 0.5),
          property: .key(.effectOutlinerPassthrough),
          id: selection,
        ),
      ]
    case .dotPattern:
      [
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_dot_pattern_dots"),
          value: .float(range: 1 ... 80, defaultValue: 30),
          property: .key(.effectDotPatternDots),
          id: selection,
          controlKind: .slider(step: 1),
        ),
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_dot_pattern_size"),
          value: .float(range: 0 ... 1, defaultValue: 0.5),
          property: .key(.effectDotPatternSize),
          id: selection,
        ),
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_dot_pattern_blur"),
          value: .float(range: 0 ... 1, defaultValue: 0.3),
          property: .key(.effectDotPatternBlur),
          id: selection,
        ),
      ]
    case .posterize:
      [EffectProperty(
        label: .imgly.localized("ly_img_editor_sheet_effect_label_posterize_levels"),
        value: .float(range: 1 ... 15, defaultValue: 3),
        property: .key(.effectPosterizeLevels),
        id: selection,
        controlKind: .stepper(step: 1),
      )]
    case .tvGlitch:
      [
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_tv_glitch_rough_distortion"),
          value: .float(range: 0 ... 10, defaultValue: 3),
          property: .key(.effectTvGlitchDistortion),
          id: selection,
        ),
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_tv_glitch_fine_distortion"),
          value: .float(range: 0 ... 5, defaultValue: 1),
          property: .key(.effectTvGlitchDistortion2),
          id: selection,
        ),
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_tv_glitch_variance"),
          value: .float(range: 0 ... 5, defaultValue: 2),
          property: .key(.effectTvGlitchSpeed),
          id: selection,
        ),
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_tv_glitch_vertical_offset"),
          value: .float(range: 0 ... 3, defaultValue: 1),
          property: .key(.effectTvGlitchRollSpeed),
          id: selection,
          controlKind: .slider(step: 0.1),
        ),
      ]
    case .halfTone:
      [
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_half_tone_angle"),
          value: .float(range: 0 ... 1, defaultValue: 0),
          property: .key(.effectHalfToneAngle),
          id: selection,
        ),
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_half_tone_scale"),
          value: .float(range: 0 ... 1, defaultValue: 0.5),
          property: .key(.effectHalfToneScale),
          id: selection,
        ),
      ]
    case .linocut:
      [EffectProperty(
        label: .imgly.localized("ly_img_editor_sheet_effect_label_linocut_scale"),
        value: .float(range: 0 ... 1, defaultValue: 0.5),
        property: .key(.effectLinocutScale),
        id: selection,
      )]
    case .shifter:
      [
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_shifter_distance"),
          value: .float(range: 0 ... 1, defaultValue: 0.05),
          property: .key(.effectShifterAmount),
          id: selection,
        ),
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_shifter_direction"),
          value: .float(range: 0 ... 6.3, defaultValue: 0.3),
          property: .key(.effectShifterAngle),
          id: selection,
          controlKind: .slider(step: 0.1),
        ),
      ]
    case .mirror:
      [EffectProperty(
        label: .imgly.localized("ly_img_editor_sheet_effect_label_mirror_side"),
        value: .float(range: 0 ... 3, defaultValue: 1),
        property: .key(.effectMirrorSide),
        id: selection,
        controlKind: .slider(step: 1),
      )]
    case .glow:
      [
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_glow_bloom"),
          value: .float(range: 0 ... 10, defaultValue: 4),
          property: .key(.effectGlowSize),
          id: selection,
        ),
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_glow_intensity"),
          value: .float(range: 0 ... 1, defaultValue: 0.5),
          property: .key(.effectGlowAmount),
          id: selection,
        ),
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_glow_darkening"),
          value: .float(range: 0 ... 1, defaultValue: 0.3),
          property: .key(.effectGlowDarkness),
          id: selection,
        ),
      ]
    case .vignette:
      [
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_vignette_size"),
          value: .float(range: 0 ... 5, defaultValue: 1),
          property: .key(.effectVignetteOffset),
          id: selection,
        ),
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_vignette_color"),
          value: .float(range: 0 ... 1, defaultValue: 1),
          property: .key(.effectVignetteDarkness),
          id: selection,
        ),
      ]
    case .tiltShift:
      [
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_tilt_shift_intensity"),
          value: .float(range: 0 ... 0.02, defaultValue: 0.016),
          property: .key(.effectTiltShiftAmount),
          id: selection,
        ),
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_tilt_shift_position"),
          value: .float(range: 0 ... 1, defaultValue: 0.4),
          property: .key(.effectTiltShiftPosition),
          id: selection,
        ),
      ]
    case .extrudeBlur:
      [EffectProperty(
        label: .imgly.localized("ly_img_editor_sheet_effect_label_extrude_blur_intensity"),
        value: .float(range: 0 ... 1, defaultValue: 0.2),
        property: .key(.effectExtrudeBlurAmount),
        id: selection,
      )]
    case .recolor:
      [
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_recolor_source_color"),
          value: .color(supportsOpacity: false, defaultValue: .imgly.black),
          property: .key(.effectRecolorFromColor),
          id: selection,
        ),
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_recolor_target_color"),
          value: .color(supportsOpacity: false, defaultValue: .imgly.black),
          property: .key(.effectRecolorToColor),
          id: selection,
        ),
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_recolor_color_match"),
          value: .float(range: 0 ... 1, defaultValue: 0.4),
          property: .key(.effectRecolorColorMatch),
          id: selection,
        ),
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_recolor_brightness_match"),
          value: .float(range: 0 ... 1, defaultValue: 1),
          property: .key(.effectRecolorBrightnessMatch),
          id: selection,
        ),
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_recolor_smoothness"),
          value: .float(range: 0 ... 1, defaultValue: 0.08),
          property: .key(.effectRecolorSmoothness),
          id: selection,
        ),
      ]
    case .greenScreen:
      [
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_green_screen_source_color"),
          value: .color(supportsOpacity: false, defaultValue: .imgly.black),
          property: .key(.effectGreenScreenFromColor),
          id: selection,
        ),
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_green_screen_color_match"),
          value: .float(range: 0 ... 1, defaultValue: 0.4),
          property: .key(.effectGreenScreenColorMatch),
          id: selection,
        ),
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_green_screen_smoothness"),
          value: .float(range: 0 ... 1, defaultValue: 0.08),
          property: .key(.effectGreenScreenSmoothness),
          id: selection,
        ),
        EffectProperty(
          label: .imgly.localized("ly_img_editor_sheet_effect_label_green_screen_spill"),
          value: .float(range: 0 ... 1, defaultValue: 0),
          property: .key(.effectGreenScreenSpill),
          id: selection,
        ),
      ]
    case .hspSelectiveAdjustments:
      [EffectProperty(
        label: .imgly.localized("ly_img_editor_sheet_effect_label_hsp_range"),
        value: .hspRanges(sliders: [
          HSPRangeSlider(prefix: "hue", label: .imgly.localized("ly_img_editor_sheet_effect_label_hsp_range_hue")),
          HSPRangeSlider(
            prefix: "saturation",
            label: .imgly.localized("ly_img_editor_sheet_effect_label_hsp_range_saturation"),
          ),
          HSPRangeSlider(
            prefix: "perceivedBrightness",
            label: .imgly.localized("ly_img_editor_sheet_effect_label_hsp_range_brightness"),
          ),
        ]),
        property: .raw("effect/hsp_selective_adjustments"),
        id: selection,
      )]
    case .blackAndWhiteColorMixer:
      [EffectProperty(
        label: .imgly.localized("ly_img_editor_sheet_effect_label_hsp_range"),
        value: .hspRanges(sliders: [HSPRangeSlider(
          prefix: "perceivedBrightness",
          label: .imgly.localized("ly_img_editor_sheet_effect_label_hsp_range_brightness"),
        )]),
        property: .raw("effect/black_and_white_color_mixer"),
        id: selection,
      )]
    default:
      []
    }
  }
  // swiftlint:enable cyclomatic_complexity
}
