import Foundation
@_spi(Internal) import IMGLYCoreUI

enum TextWrapStyle: String, MappedEnum, Labelable {
  case auto = "Auto"
  case balance = "Balance"
  case pretty = "Pretty"

  var localizationValue: String.LocalizationValue {
    switch self {
    case .auto: "ly_img_editor_sheet_format_text_wrap_style_option_auto"
    case .balance: "ly_img_editor_sheet_format_text_wrap_style_option_balance"
    case .pretty: "ly_img_editor_sheet_format_text_wrap_style_option_pretty"
    }
  }

  var imageName: String? {
    nil
  }
}
