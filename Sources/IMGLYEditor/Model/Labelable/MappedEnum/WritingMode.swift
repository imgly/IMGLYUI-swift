import Foundation
@_spi(Internal) import IMGLYCoreUI

enum WritingMode: String, MappedEnum, Labelable {
  case horizontal = "Horizontal"
  case verticalRightToLeft = "VerticalRightToLeft"
  case verticalLeftToRight = "VerticalLeftToRight"

  var localizationValue: String.LocalizationValue {
    switch self {
    case .horizontal: "ly_img_editor_sheet_format_text_writing_mode_option_horizontal"
    case .verticalRightToLeft: "ly_img_editor_sheet_format_text_writing_mode_option_vertical_right_to_left"
    case .verticalLeftToRight: "ly_img_editor_sheet_format_text_writing_mode_option_vertical_left_to_right"
    }
  }

  var imageName: String? {
    switch self {
    case .horizontal: "custom.text.writing.mode.horizontal"
    case .verticalRightToLeft: "custom.text.writing.mode.vertical.rl"
    case .verticalLeftToRight: "custom.text.writing.mode.vertical.lr"
    }
  }

  var isSystemImage: Bool {
    false
  }
}
