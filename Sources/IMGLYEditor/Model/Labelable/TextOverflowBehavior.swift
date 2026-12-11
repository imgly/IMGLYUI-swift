import Foundation
@_spi(Internal) import IMGLYCoreUI

/// How a fixed-height text frame shows the lines that do not fit.
enum TextOverflowBehavior: Labelable, CaseIterable {
  case show, clip, ellipsis

  var localizationValue: String.LocalizationValue {
    switch self {
    case .show: "ly_img_editor_sheet_format_text_overflow_option_show"
    case .clip: "ly_img_editor_sheet_format_text_overflow_option_clip"
    case .ellipsis: "ly_img_editor_sheet_format_text_overflow_option_ellipsis"
    }
  }

  var imageName: String? {
    nil
  }
}
