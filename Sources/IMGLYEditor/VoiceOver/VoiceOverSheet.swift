import CoreMedia
import SwiftUI
@_spi(Internal) import IMGLYCore
@_spi(Internal) import IMGLYCoreUI

private enum VoiceOverSheetLocalization {
  static let cancel: LocalizedStringResource = .imgly.localized("ly_img_editor_sheet_voiceover_button_dismiss")
  static let mute: LocalizedStringResource = .imgly.localized("ly_img_editor_sheet_voiceover_button_mute")
  static let unmute: LocalizedStringResource = .imgly.localized("ly_img_editor_sheet_voiceover_button_unmute")
  static let record: LocalizedStringResource = .imgly.localized("ly_img_editor_sheet_voiceover_button_record")
}

private enum VoiceOverSheetLayout {
  static let leadingPadding: CGFloat = 24
  static let trailingPadding: CGFloat = 16
  static let topPadding: CGFloat = 4
  static let controlsHeight: CGFloat = 64
  static let sideButtonSlotWidth: CGFloat = 92
  static let sideButtonSecondarySlotWidth: CGFloat = 112
  static let sideButtonPrimaryWidth: CGFloat = 72
  static let sideButtonSecondaryWidth: CGFloat = 112
  static let sideButtonVerticalOffset: CGFloat = 4
  static let sideButtonSpacing: CGFloat = 4
  static let sideButtonHeight: CGFloat = 56
  static let sideButtonLabelHeight: CGFloat = 13
  static let sideButtonLabelMinimumScale: CGFloat = 0.8
  static let sideButtonIconHeight: CGFloat = 24
  static let sideButtonIconSize: CGFloat = 17
  static let recordOuterIdleWidth: CGFloat = 109
  static let recordOuterRecordingWidth: CGFloat = 134
  static let recordOuterHeight: CGFloat = 64
  static let recordInnerIdleWidth: CGFloat = 101
  static let recordInnerRecordingWidth: CGFloat = 126
  static let recordInnerHeight: CGFloat = 56
  static let recordLabelSpacing: CGFloat = 2
  static let recordIconSize: CGFloat = 18
  static let stopIconSize: CGFloat = 11
  /// The width the regular arrangement was designed for: the iPhone SE. Below it the side buttons would overlap the
  /// record button, as in the trailing column of ``EditorLayout/sideBySide``.
  static let compactThresholdWidth: CGFloat = 375
  static let compactHorizontalPadding: CGFloat = 8
  static let compactSideButtonWidth: CGFloat = 60
}

/// Accessibility identifiers of the voiceover controls, for UI tests.
enum VoiceOverSheetIdentifier {
  static let cancel = "ly.img.editor.voiceover.cancel"
  static let mute = "ly.img.editor.voiceover.mute"
  static let record = "ly.img.editor.voiceover.record"
}

struct VoiceOverSheet: View {
  @EnvironmentObject private var interactor: Interactor
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  @State private var width: CGFloat = 0

  /// Narrower than the regular arrangement allows. `0` until measured, which keeps the regular arrangement.
  private var isCompact: Bool {
    width > 0 && width < VoiceOverSheetLayout.compactThresholdWidth
  }

  private var sideButtonForegroundColor: Color {
    Color(uiColor: .label)
  }

  var body: some View {
    Group {
      if isCompact {
        compactControls
      } else {
        regularControls
      }
    }
    .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { newWidth in
      width = newWidth
    }
    .padding(.top, VoiceOverSheetLayout.topPadding)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    .ignoresSafeArea(.container, edges: .bottom)
    .modifier(HorizontalSheetToolbar())
    .preference(key: PresentationDragIndicatorHiddenKey.self, value: true)
  }

  /// The record button centred on the sheet, with the side buttons in fixed slots at the edges.
  private var regularControls: some View {
    ZStack(alignment: .top) {
      HStack(alignment: .top, spacing: 0) {
        cancelButton(width: VoiceOverSheetLayout.sideButtonPrimaryWidth)
          .frame(width: VoiceOverSheetLayout.sideButtonSlotWidth, alignment: .leading)

        Spacer(minLength: 0)

        muteButton(width: VoiceOverSheetLayout.sideButtonSecondaryWidth)
          .frame(width: VoiceOverSheetLayout.sideButtonSecondarySlotWidth, alignment: .trailing)
      }
      .padding(.leading, VoiceOverSheetLayout.leadingPadding)
      .padding(.trailing, VoiceOverSheetLayout.trailingPadding)

      recordButton
    }
  }

  /// One row with narrow side buttons, which wrap their labels, and the record button between them.
  private var compactControls: some View {
    HStack(alignment: .top, spacing: 0) {
      cancelButton(width: VoiceOverSheetLayout.compactSideButtonWidth)
      Spacer(minLength: 0)
      recordButton
      Spacer(minLength: 0)
      muteButton(width: VoiceOverSheetLayout.compactSideButtonWidth)
    }
    .padding(.horizontal, VoiceOverSheetLayout.compactHorizontalPadding)
  }

  private func cancelButton(width: CGFloat) -> some View {
    sideButton(title: VoiceOverSheetLocalization.cancel, systemImage: "xmark", width: width) {
      Task {
        await interactor.cancelVoiceOverRecordMode()
      }
    }
    .accessibilityIdentifier(VoiceOverSheetIdentifier.cancel)
  }

  private func muteButton(width: CGFloat) -> some View {
    sideButton(
      title: interactor.isVoiceOverRecordModeMuteOtherAudio ? VoiceOverSheetLocalization.unmute :
        VoiceOverSheetLocalization.mute,
      systemImage: interactor.isVoiceOverRecordModeMuteOtherAudio ? "speaker.slash.fill" : "speaker.wave.2.fill",
      width: width,
    ) {
      interactor.toggleVoiceOverRecordModeMuteOtherAudio()
    }
    .accessibilityIdentifier(VoiceOverSheetIdentifier.mute)
  }

  private var recordButton: some View {
    VoiceOverRecordButton(
      isRecording: interactor.isVoiceOverRecordModeRecording,
      elapsedDuration: interactor.voiceOverRecordModeElapsedDuration,
    ) {
      Task {
        if interactor.isVoiceOverRecordModeRecording {
          await interactor.finishVoiceOverRecordMode()
        } else {
          await interactor.toggleVoiceOverRecordModeRecording()
        }
      }
    }
    .accessibilityIdentifier(VoiceOverSheetIdentifier.record)
  }

  private func sideButton(
    title: LocalizedStringResource,
    systemImage: String,
    width: CGFloat,
    action: @escaping () -> Void,
  ) -> some View {
    Button(action: action) {
      VStack(spacing: VoiceOverSheetLayout.sideButtonSpacing) {
        Image(systemName: systemImage)
          .font(.system(size: VoiceOverSheetLayout.sideButtonIconSize, weight: .semibold))
          .frame(height: VoiceOverSheetLayout.sideButtonIconHeight)
        // A label that fits keeps the one-line layout. A longer one wraps to a second line below
        // the fixed frame, so the icons stay aligned with each other.
        ViewThatFits(in: .horizontal) {
          sideButtonLabel(title, font: .caption2.weight(.semibold))
            .lineLimit(1)
          sideButtonLabel(title, font: .system(size: wrappedLabelFontSize, weight: .semibold))
            .lineLimit(2)
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(height: VoiceOverSheetLayout.sideButtonLabelHeight, alignment: .top)
      }
      .frame(width: width, height: VoiceOverSheetLayout.sideButtonHeight)
      .offset(y: VoiceOverSheetLayout.sideButtonVerticalOffset)
      .frame(width: width, height: VoiceOverSheetLayout.controlsHeight, alignment: .top)
    }
    .buttonStyle(.plain)
    .foregroundStyle(sideButtonForegroundColor)
  }

  /// The size a one-line label ends up with, so a wrapped label matches it. The one-line label
  /// shrinks to fit its frame height, but not below the minimum scale. A wrapped label has no
  /// height limit, so it would otherwise keep the full text size.
  private var wrappedLabelFontSize: CGFloat {
    let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(dynamicTypeSize))
    let font = UIFont.preferredFont(forTextStyle: .caption2, compatibleWith: traits)
    let fitScale = VoiceOverSheetLayout.sideButtonLabelHeight / font.lineHeight
    return font.pointSize * min(1, max(VoiceOverSheetLayout.sideButtonLabelMinimumScale, fitScale))
  }

  private func sideButtonLabel(_ title: LocalizedStringResource, font: Font) -> some View {
    Text(title)
      .font(font)
      .foregroundStyle(sideButtonForegroundColor)
      .multilineTextAlignment(.center)
      .allowsTightening(true)
      .minimumScaleFactor(VoiceOverSheetLayout.sideButtonLabelMinimumScale)
  }
}

private struct VoiceOverRecordButton: View {
  let isRecording: Bool
  let elapsedDuration: TimeInterval
  let action: () -> Void

  private var borderColor: Color {
    isRecording ? Color(uiColor: .systemPink) : Color(uiColor: .separator)
  }

  private var containerColor: Color {
    isRecording ? Color(uiColor: .systemPink).opacity(0.16) : Color(uiColor: .systemPink)
  }

  private var contentColor: Color {
    isRecording ? Color(uiColor: .systemPink) : .white
  }

  private var outerWidth: CGFloat {
    isRecording ? VoiceOverSheetLayout.recordOuterRecordingWidth : VoiceOverSheetLayout.recordOuterIdleWidth
  }

  private var innerWidth: CGFloat {
    isRecording ? VoiceOverSheetLayout.recordInnerRecordingWidth : VoiceOverSheetLayout.recordInnerIdleWidth
  }

  @ViewBuilder
  private var label: some View {
    if isRecording {
      Text(formattedDuration)
    } else {
      Text(VoiceOverSheetLocalization.record)
    }
  }

  private var formattedDuration: String {
    CMTime(seconds: max(0, elapsedDuration)).imgly.formattedDurationMillisecondsStringForPlayer()
  }

  var body: some View {
    Button(action: action) {
      Capsule(style: .continuous)
        .stroke(borderColor, lineWidth: 2)
        .frame(width: outerWidth, height: VoiceOverSheetLayout.recordOuterHeight)
        .overlay {
          Capsule(style: .continuous)
            .fill(containerColor)
            .frame(width: innerWidth, height: VoiceOverSheetLayout.recordInnerHeight)
            .overlay {
              VStack(spacing: VoiceOverSheetLayout.recordLabelSpacing) {
                Image(systemName: isRecording ? "stop.fill" : "mic.fill")
                  .font(.system(
                    size: isRecording ? VoiceOverSheetLayout.stopIconSize : VoiceOverSheetLayout.recordIconSize,
                    weight: .semibold,
                  ))
                  .foregroundStyle(contentColor)
                  .frame(height: VoiceOverSheetLayout.sideButtonIconHeight)
                label
                  .font(.caption2.weight(.semibold))
                  .foregroundStyle(contentColor)
              }
            }
        }
        .animation(.easeInOut(duration: 0.22), value: isRecording)
    }
    .buttonStyle(.plain)
  }
}

/// The voiceover sheet has no toolbar. Where the system reserves a strip of a sheet for a vertical bar, as on the
/// closed iPhone Duo, that strip would stay empty and move the controls off the middle of the system's bar, so the
/// sheet turns the vertical bar off.
private struct HorizontalSheetToolbar: ViewModifier {
  func body(content: Content) -> some View {
    // `toolbarVerticalBehavior` exists from the iOS 27.1 SDK on, gated for the reason at `AdaptiveNavigationBar`.
    #if canImport(SwiftUI, _version: 8.0.85)
      if #available(iOS 27.1, *) {
        content.toolbarVerticalBehavior(.disabled)
      } else {
        content
      }
    #else
      content
    #endif
  }
}
