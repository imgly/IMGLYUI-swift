import SwiftUI
@_spi(Internal) import IMGLYCore

struct ClipSpeedOptions: View {
  @Environment(\.imglySelection) private var id
  @StateObject private var viewModel: ViewModel

  init(interactor: Interactor, timelineConfiguration: TimelineConfiguration) {
    _viewModel = StateObject(wrappedValue: ViewModel(
      interactor: interactor,
      timelineConfiguration: timelineConfiguration,
    ))
  }

  var body: some View {
    let state = viewModel.state
    let durationEnabled = viewModel.durationEnabled(for: state)
    let isOverAudioCutoff = viewModel.isOverAudioCutoff(for: state)

    ZStack(alignment: .bottom) {
      // A `List`, so the system draws the rows: grouped on the legacy design and in the glass of the iOS 26 design.
      List {
        Section {
          ClipSpeedRow(
            title: .imgly.localized("ly_img_editor_sheet_clip_speed_speed_label"),
            value: viewModel.speedBinding,
            bounds: ClipSpeedDefaults.minSpeed ... state.maxSpeed,
            step: ClipSpeedDefaults.step,
            unit: String(localized: .imgly.localized("ly_img_editor_sheet_clip_speed_speed_suffix")),
            decimals: ClipSpeedDefaults.speedInputDecimals,
            isEnabled: state.isEnabled,
            showsButtons: true,
            onEditingChanged: { isEditing in
              if !isEditing {
                viewModel.addUndoStep()
              }
            },
          )

          ClipSpeedRow(
            title: .imgly.localized("ly_img_editor_sheet_clip_speed_duration_label"),
            value: viewModel.durationBinding,
            bounds: viewModel.durationBounds,
            step: ClipSpeedDefaults.durationStep,
            unit: String(localized: .imgly.localized("ly_img_editor_sheet_clip_speed_duration_suffix")),
            decimals: ClipSpeedDefaults.durationInputDecimals,
            isEnabled: durationEnabled,
            showsButtons: false,
            onEditingChanged: { isEditing in
              if !isEditing {
                viewModel.addUndoStep()
              }
            },
          )

          if let reversePlaybackBlock = state.reversePlaybackBlock {
            PropertyToggle(
              label: .imgly.localized("ly_img_editor_sheet_clip_speed_reverse_label"),
              property: .key(.playbackReversed),
              selection: reversePlaybackBlock,
              defaultValue: false,
            )
            .disabled(!state.isEnabled)
          }
        } header: {
          // Replaces the default top margin of a `List`, which pushes the last row out of the detent.
          Color.clear.frame(height: 8)
        }
        .compactRowInsets()
      }
      .environment(\.defaultMinListHeaderHeight, 0)
      if viewModel.showNoAudioToast {
        ToastView(
          message: .imgly.localized("ly_img_editor_notification_speed_no_audio_at_speed"),
          onDismiss: viewModel.dismissToast,
        )
        .padding(.horizontal, 8)
        .padding(.bottom, 8)
        .transition(.opacity)
        .zIndex(1)
      }
    }
    .animation(.easeInOut(duration: 0.2), value: viewModel.showNoAudioToast)
    .onAppear {
      viewModel.updateSelection(id)
    }
    .onChange(of: id) { newID in
      viewModel.updateSelection(newID)
    }
    .onChange(of: isOverAudioCutoff) { isOver in
      viewModel.handleAudioCutoffChange(isOver: isOver)
    }
  }
}

private extension View {
  /// Drops the vertical padding of a row around the stepper, so the rows fit the detent.
  @ViewBuilder func compactRowInsets() -> some View {
    if #available(iOS 26.0, *) {
      listRowInsets(.vertical, 0)
    } else {
      // Before iOS 26 the insets are set whole, so the sides repeat the 16 pt of an inset grouped row.
      listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
    }
  }
}
