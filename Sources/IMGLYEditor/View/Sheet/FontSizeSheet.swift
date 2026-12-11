@_spi(Internal) import IMGLYCore
@_spi(Internal) import IMGLYCoreUI
import SwiftUI

struct FontSizeSheet: View {
  /// Observed, so that a change of a selected block refreshes this view.
  @EnvironmentObject private var selectedBlockState: SelectedBlockState
  @EnvironmentObject private var interactor: Interactor
  @Environment(\.imglySelection) private var id

  var fontSizeLetter: Binding<SizeLetter?> {
    let fontSize: Binding<Float?> = interactor.bind(id, property: .key(.textFontSize),
                                                    getter: Interactor.Getter.textFontSize(),
                                                    setter: Interactor.Setter.textFontSize())
    return .init {
      guard let fontSize = fontSize.wrappedValue else {
        return nil
      }
      return SizeLetter(fontSize)
    } set: { sizeLetter in
      fontSize.wrappedValue = sizeLetter?.fontSize
    }
  }

  /// The presets inside `text/minFontSize` and `text/maxFontSize`. All presets when both are 0.
  private var availableSizes: [SizeLetter] {
    let fontUnit: Interactor.FontUnit = (try? interactor.engine?.scene.getFontSizeUnit()) ?? .pt
    let range = TextFormatOptions.fontSizeRange(interactor, isPixel: fontUnit == .px)
    return FontLimits.filterPresets([.small, .medium, .large], in: range) { $0.fontSize }
  }

  func propertyButton(property: SizeLetter) -> some View {
    GenericPropertyButton(property: property, selection: fontSizeLetter) {
      Label {
        Text(property.localizedStringResource)
      } icon: {
        property.icon
          .font(.system(.headline, design: .rounded))
      }
    }
  }

  var body: some View {
    DismissableTitledSheet(.imgly.localized("ly_img_editor_postcard_sheet_size_title")) {
      List {
        PropertyStack(.imgly.localized("ly_img_editor_postcard_sheet_size_label_message")) {
          ForEach(availableSizes, id: \.self) { propertyButton(property: $0) }
        }
      }
    }
  }
}
