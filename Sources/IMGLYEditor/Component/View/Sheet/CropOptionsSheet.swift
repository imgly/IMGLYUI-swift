import SwiftUI
@_spi(Internal) import IMGLYCoreUI

struct CropOptionsSheet: View {
  /// Observed, so that a change of a selected block refreshes this view.
  @EnvironmentObject private var selectedBlockState: SelectedBlockState
  @EnvironmentObject private var interactor: Interactor
  @Environment(\.imglySelection) private var id

  let sources: [String]

  private var resetTranslation: CropResetTranslation? {
    interactor.cropResetTranslation.flatMap { $0.id == id ? $0 : nil }
  }

  var body: some View {
    CustomizableTitledSheet(.imgly.localized("ly_img_editor_sheet_crop_title")) {
      CropOptions(sources: sources)
    } leading: {
      // Do not use ActionButton here as placing it inside toolbar
      // will hide the title of the label.
      let action = Action.resetCrop
      Button {
        interactor.actionButtonTapped(for: action)
        captureInitialCropTranslation()
      } label: {
        HStack {
          if let imageName = action.imageName {
            if action.isSystemImage {
              Image(systemName: imageName)
            } else {
              Image(imageName, bundle: .module)
            }
          }
          Text(action.localizedStringResource)
        }
      }
      .disabled(!interactor.canResetCrop(
        id,
        initialCropTranslationX: resetTranslation?.x ?? 0,
        initialCropTranslationY: resetTranslation?.y ?? 0,
      ))
      .tint(.primary)
    }
    .ignoresSafeArea(.keyboard)
    .task(id: id) {
      if resetTranslation == nil {
        captureInitialCropTranslation()
      }
    }
  }

  /// Also runs after Reset, because the engine computes the crop translation from the block frame on every
  /// `resetCrop`.
  private func captureInitialCropTranslation() {
    guard let id, let engine = interactor.engine, engine.block.isValid(id) else { return }
    do {
      interactor.cropResetTranslation = try CropResetTranslation(
        id: id,
        x: engine.block.getCropTranslationX(id),
        y: engine.block.getCropTranslationY(id),
      )
    } catch {}
  }
}

/// The crop translation of the block `id` when its crop started.
struct CropResetTranslation {
  let id: Interactor.BlockID
  let x: Float
  let y: Float
}
