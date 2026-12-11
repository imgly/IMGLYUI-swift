@testable import IMGLYEditor
import XCTest

final class ExportSheetStateTests: XCTestCase {
  @MainActor
  func testKeepsTheDeviceAwakeWhileExportingAndRestoresTheHostSetting() {
    let device = FakeIdleTimer(isDisabled: false)
    let sheet = ExportSheetState(idleTimer: device.idleTimer)

    sheet.state = .exporting(.spinner, cancelAction: {})
    XCTAssertTrue(device.isDisabled, "auto-lock is off while the export runs")
    sheet.state = .exporting(.relative(0.5), cancelAction: {})
    XCTAssertTrue(device.isDisabled, "auto-lock stays off while the progress changes")
    sheet.state = .error(CancellationError(), closeAction: {})
    XCTAssertFalse(device.isDisabled, "the host setting comes back after the export")
  }

  @MainActor
  func testKeepsAHostThatDisabledTheIdleTimerAwakeAfterTheExport() {
    let device = FakeIdleTimer(isDisabled: true)
    let sheet = ExportSheetState(idleTimer: device.idleTimer)

    sheet.state = .exporting(.spinner, cancelAction: {})
    sheet.hide()
    XCTAssertTrue(device.isDisabled, "the host had auto-lock off before the export")
  }
}

@MainActor
private final class FakeIdleTimer {
  var isDisabled: Bool

  init(isDisabled: Bool) {
    self.isDisabled = isDisabled
  }

  var idleTimer: ExportSheetState.IdleTimer {
    .init(isDisabled: { self.isDisabled }, setDisabled: { self.isDisabled = $0 })
  }
}
