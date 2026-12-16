@_spi(Internal) import IMGLYCoreUI
import SwiftUI

struct Sheet: View {
  @EnvironmentObject private var interactor: Interactor
  private var sheet: SheetState {
    interactor.sheet
  }

  @ViewBuilder func sheet(_ mode: SheetMode) -> some View {
    switch mode {
    case .resize: ResizeOptionsSheet()
    default: EmptyView()
    }
  }

  // swiftlint:disable:next cyclomatic_complexity
  @ViewBuilder func sheet(_ type: SheetType) -> some View {
    switch type {
    case let sheet as SheetTypes.Custom:
      AnyView(erasing: sheet.content())
    case let sheet as SheetTypes.LibraryAdd:
      AnyView(erasing: sheet.content())
    case let sheet as SheetTypes.LibraryReplace:
      AnyView(erasing: sheet.content())
        .imgly.assetLibrary(titleDisplayMode: .inline)
    case let sheet as SheetTypes.GreetingColors:
      ColorSheet()
        .imgly.selection(sheet.id)
        .imgly.colorPalette(sheet.colorPalette)
    case let sheet as SheetTypes.GreetingFont:
      FontSheet()
        .imgly.selection(sheet.id)
        .imgly.fontFamilies(sheet.fontFamilies)
    case let sheet as SheetTypes.Crop:
      CropOptionsSheet(sources: sheet.assetSourceIDs)
    case is SheetTypes.Voiceover: VoiceOverSheet()
    case is SheetTypes.Reorder: ReorderOptionsSheet()
    case is SheetTypes.Captions: CaptionsSheet()
    case is SheetTypes.Adjustments: AdjustmentsOptionsSheet()
    case is SheetTypes.Filter: FilterOptionsSheet()
    case is SheetTypes.Effect: EffectOptionsSheet()
    case is SheetTypes.Blur: BlurOptionsSheet()
    case is SheetTypes.CaptionStyle: CaptionStyleOptionsSheet()
    case is SheetTypes.Layer: LayerOptionsSheet()
    case is SheetTypes.FormatText: FormatTextOptionsSheet()
    case is SheetTypes.TextOnPath: TextOnPathOptionsSheet()
    case is SheetTypes.Shape: ShapeOptionsSheet()
    case let sheet as SheetTypes.FillStroke: FillStrokeOptionsSheet(fillOnly: sheet.fillOnly)
    case is SheetTypes.TextHighlight: TextHighlightOptionsSheet()
    case is SheetTypes.TextBackground: BackgroundOptionsSheet()
    case is SheetTypes.Volume: VolumeOptionsSheet()
    case is SheetTypes.ClipSpeed: ClipSpeedOptionsSheet()
    case is SheetTypes.Animation: AnimationOptionsSheet()
    case is SheetTypes.Transition: TransitionOptionsSheet()
    case is SheetTypes.Resize: ResizeOptionsSheet()
    case is SheetTypes.DesignColors: SelectionColorsSheet()
    case is SheetTypes.GreetingSize: FontSizeSheet()
    default: EmptyView()
    }
  }

  var body: some View {
    Group {
      if let type = sheet.type {
        if let type = type as? SheetTypeForDesignBlock {
          sheet(type).imgly.selection(type.id)
        } else {
          sheet(type)
        }
      } else if let mode = sheet.mode {
        sheet(mode)
      }
    }
    .imgly.assetLibrary(interactor: interactor, registeredSources: interactor.registeredTextDesignSources)
    .imgly.assetLibraryDismissButton {
      SheetDismissButton()
      // Don't apply .buttonStyle(.borderless)! It breaks asset library search and dismiss button on iOS 17.
    }
    .pickerStyle(.menu)
  }
}

/// The detents, the drag indicator, the background interaction and the interactive dismissal of the system sheet.
/// `Sheet` and its contents do not apply them: in the trailing column the sheet has no presentation, and these
/// modifiers would configure the presentation of an app that shows the editor in a sheet.
struct SystemSheetPresentation: ViewModifier {
  @EnvironmentObject private var interactor: Interactor
  @Environment(\.verticalSizeClass) private var verticalSizeClass

  @State private var hidePresentationDragIndicator = false

  private var sheet: SheetState {
    interactor.sheet
  }

  private var dragIndicatorVisibility: Visibility {
    if hidePresentationDragIndicator {
      return .hidden
    }
    if verticalSizeClass == .compact {
      // Landscape keeps the indicator only when the sheet is actually resizable.
      return sheet.style.detents.count > 1 ? .visible : .hidden
    }
    return .visible
  }

  func body(content: Content) -> some View {
    content
      .onPreferenceChange(PresentationDragIndicatorHiddenKey.self) { newValue in
        hidePresentationDragIndicator = newValue
      }
      .imgly.presentationConfiguration(sheet.style.largestUndimmedDetent)
      .presentationDetents(sheet.style.detents, selection: $interactor.sheet.style.detent)
      .presentationDragIndicator(dragIndicatorVisibility)
      .modifier(VoiceoverDismissal(isVoiceover: sheet.type is SheetTypes.Voiceover))
  }
}

/// A swipe would cancel a voiceover recording, so the voiceover sheet cannot be dismissed interactively. Other sheets
/// get no modifier, because `interactiveDismissDisabled(false)` would override one that their content sets.
private struct VoiceoverDismissal: ViewModifier {
  let isVoiceover: Bool

  func body(content: Content) -> some View {
    if isVoiceover {
      content.interactiveDismissDisabled()
    } else {
      content
    }
  }
}

struct Sheet_Previews: PreviewProvider {
  static var previews: some View {
    defaultPreviews(sheet: .init(.libraryAdd {
      AssetLibrarySheet(content: .image)
    }, .image))
  }
}
