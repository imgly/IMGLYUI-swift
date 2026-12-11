import Foundation
import struct SwiftUI.LocalizedStringKey
@_spi(Internal) import IMGLYCoreUI
#if os(iOS)
  import UIKit
#endif

final class ExportSheetState: ObservableObject {
  @Published var isPresented: Bool
  @Published var state: ExportView.State? {
    didSet { updateIdleTimer() }
  }

  /// The idle timer setting from before the export, or `nil` while no export runs.
  private var idleTimerDisabledBeforeExport: Bool?

  #if os(iOS)
    /// Reads and writes `UIApplication.isIdleTimerDisabled`. A test without an app host replaces it, because there
    /// the application ignores the setting.
    struct IdleTimer: Sendable {
      var isDisabled: @MainActor @Sendable () -> Bool
      var setDisabled: @MainActor @Sendable (Bool) -> Void

      static let application = IdleTimer(
        isDisabled: { UIApplication.shared.isIdleTimerDisabled },
        setDisabled: { UIApplication.shared.isIdleTimerDisabled = $0 },
      )
    }

    private let idleTimer: IdleTimer

    /// Hide sheet.
    init(idleTimer: IdleTimer = .application) {
      self.idleTimer = idleTimer
      isPresented = false
      state = nil
    }
  #else
    /// Hide sheet.
    init() {
      isPresented = false
      state = nil
    }
  #endif

  func show(_ state: ExportView.State) {
    self.state = state
    isPresented = true
  }

  func hide() {
    state = nil
    isPresented = false
  }

  // An editor that closes during an export ends no state change, so the host's setting comes back here.
  deinit {
    #if os(iOS)
      if let wasDisabled = idleTimerDisabledBeforeExport {
        let idleTimer = idleTimer
        Task { @MainActor in idleTimer.setDisabled(wasDisabled) }
      }
    #endif
  }

  // iOS stops GPU work when the device locks, so an export that runs into auto-lock stalls. The idle timer stays
  // off while the export runs, and the host's setting comes back after it.
  private func updateIdleTimer() {
    #if os(iOS)
      var isExporting = false
      if case .exporting = state {
        isExporting = true
      }
      if isExporting, idleTimerDisabledBeforeExport == nil {
        let idleTimer = idleTimer
        idleTimerDisabledBeforeExport = MainActor.assumeIsolated {
          let wasDisabled = idleTimer.isDisabled()
          idleTimer.setDisabled(true)
          return wasDisabled
        }
      } else if !isExporting, let wasDisabled = idleTimerDisabledBeforeExport {
        let idleTimer = idleTimer
        MainActor.assumeIsolated { idleTimer.setDisabled(wasDisabled) }
        idleTimerDisabledBeforeExport = nil
      }
    #endif
  }
}
