import Foundation
import IMGLYEngine
@_spi(Internal) import IMGLYCore
@_spi(Internal) import IMGLYCoreUI
import SwiftUI

extension Interactor: EditorEventHandler {
  @_spi(Internal) public func send(_ event: EditorEvent) {
    do {
      try handle(event)
    } catch {
      handleError(error)
    }
  }

  // swiftlint:disable:next cyclomatic_complexity
  @_spi(Internal) public func handle(_ event: EditorEvent) throws {
    switch event {
    case let event as EditorEvents.ShareFile:
      // Fix `.tintAdjustmentMode` to stay `.normal` when export sheet was presented.
      delayIfNecessary(hideExportSheet() || hideSheetWithCloseAnimation()) { [weak self] in
        self?.shareItem = .url([event.url])
      }
    case is EditorEvents.OnClose:
      if #available(iOS 17, *) {
        onClose()
      } else {
        // Always dismiss any open sheet before calling onClose on iOS 16, to avoid iOS presentation conflicts
        delayIfNecessary(hideSheetWithCloseAnimation()) { [weak self] in
          self?.onClose()
        }
      }
    case is EditorEvents.CloseEditor:
      dismiss?()
    case is EditorEvents.ShowCloseConfirmationAlert:
      showCloseConfirmationAlert()
    case let event as EditorEvents.ShowErrorAlert:
      showErrorAlert(event.error, event.onDismiss)
    case let event as EditorEvents.SetViewMode:
      switch event.viewMode {
      case .edit:
        try enableEditMode()
      case .preview:
        try enablePreviewMode()
      case .pages:
        try enablePagesMode()
      }
    case let event as EditorEvents.SetExtraCanvasInsets:
      zoomToPage(withAdditionalPadding: event.insets)
    case let event as EditorEvents.SetVideoDurationConstraints:
      setVideoDurationConstraints(
        minimumDuration: event.minimumVideoDuration,
        maximumDuration: event.maximumVideoDuration,
      )
    case let event as EditorEvents.ShowVideoMinLengthAlert:
      showVideoMinLengthAlert(minimumDuration: event.minimumVideoDuration)

    // MARK: - Export
    case is EditorEvents.Export.Start:
      exportScene()
    case is EditorEvents.Export.Cancel:
      cancelExport()
    case let event as EditorEvents.Export.Progress:
      showExportSheet(.exporting(event.progress) { [weak self] in
        self?.cancelExport()
        self?.hideExportSheet()
      })
    case let event as EditorEvents.Export.Completed:
      showExportSheet(.completed { [weak self] in
        event.action()
        self?.hideExportSheet() // Must be run after `action()` in case action contains `.shareFile` event!
      })

    // MARK: - Sheet
    case let event as EditorEvents.Sheet.Open:
      try openSheet(event)
    case is EditorEvents.Sheet.Close:
      hideSheet()

    // MARK: - Selection
    case is EditorEvents.Selection.EnterTextEditMode:
      pause()
      clampPlayheadPositionToSelectedClip()
      setEditMode(.text)
    case is EditorEvents.Selection.Duplicate:
      pause()
      clampPlayheadPositionToSelectedClip()
      bottomBarButtonTapped(for: .duplicate)
    case is EditorEvents.Selection.Split:
      pause()
      splitSelectedClipAtPlayheadPosition()
    case is EditorEvents.Selection.MoveAsClip,
         is EditorEvents.Selection.MoveAsOverlay:
      pause()
      toggleSelectedClipIsInBackgroundTrack()
    case is EditorEvents.Selection.SeparateAudio:
      pause()
      separateAudioOfSelectedClip()
    case is EditorEvents.Selection.EnterGroup:
      pause()
      if let group = selection?.blocks.first {
        try engine?.block.enterGroup(group)
      }
    case is EditorEvents.Selection.SelectGroup:
      pause()
      clampPlayheadPositionToSelectedClip()
      if let child = selection?.blocks.first {
        try engine?.block.exitGroup(child)
      }
    case is EditorEvents.Selection.Delete:
      pause()
      let captionsInteractor = CaptionsInteractor(self)
      if let caption = captionsInteractor.selectedCaption() {
        // Route caption deletes through the domain layer so an emptied caption track is cleaned up too.
        captionsInteractor.deleteCaption(caption)
      } else {
        bottomBarButtonTapped(for: .delete)
      }
    case is EditorEvents.Selection.BringForward:
      actionButtonTapped(for: .bringForward)
    case is EditorEvents.Selection.SendBackward:
      actionButtonTapped(for: .sendBackward)

    // MARK: - AddFrom
    case let event as EditorEvents.AddFrom.PhotoRoll:
      openPhotoRoll(addToBackgroundTrack: event.addToBackgroundTrack)
    case let event as EditorEvents.AddFrom.SystemPhotoRoll:
      openImagePicker(event.assetSourceIDs, addToBackgroundTrack: event.addToBackgroundTrack)
    case is EditorEvents.AddFrom.IMGLYPhotoRoll:
      openPhotoRoll(addToBackgroundTrack: false)
    case let event as EditorEvents.AddFrom.SystemCamera:
      openSystemCamera(event.assetSourceIDs, addToBackgroundTrack: event.addToBackgroundTrack)
    case let event as EditorEvents.AddFrom.IMGLYCamera:
      openCamera(event.assetSourceIDs)
    case is EditorEvents.AddFrom.SceneFile:
      openSceneFileImporter()

    // MARK: - Navigation
    case is EditorEvents.Navigation.ToPreviousPage:
      try setPage(page - 1)
    case is EditorEvents.Navigation.ToNextPage:
      try setPage(page + 1)

    // MARK: - Force Crop
    case let event as EditorEvents.ApplyForceCrop:
      Task {
        try await applyForceCrop(
          to: event.blockID,
          presetCandidates: event.presetCandidates,
          mode: event.mode,
        )
      }
    default:
      print("Unhandled event \(event)")
    }
  }

  // swiftlint:disable:next cyclomatic_complexity
  private func openSheet(_ event: EditorEvents.Sheet.Open) throws {
    // Pause only if actually playing: a plain `pause()` unconditionally sets the edit mode to
    // TRANSFORM, which isn't desirable in TEXT edit mode.
    pauseIfNeeded()

    switch event.type {
    case let sheet as SheetTypes.Custom:
      let content = sheetContentForSelection
      self.sheet = .init(sheet, content)
      if let associatedEditMode = sheet.associatedEditMode {
        setEditMode(associatedEditMode)
      }
    case let sheet as SheetTypes.LibraryAdd:
      try engine?.block.deselectAll()
      self.sheet = .init(sheet)
    case let sheet as SheetTypes.LibraryReplace:
      clampPlayheadPositionToSelectedClip()
      if let content = sheetContentForSelection {
        self.sheet = .init(sheet, content)
      }
    case let sheet as SheetTypes.Voiceover:
      openVoiceOver(style: sheet.style)
    case let sheet as SheetTypes.Reorder:
      self.sheet = .init(sheet)
    case let sheet as SheetTypes.Captions:
      self.sheet = .init(sheet)
    case let sheet as SheetTypes.Adjustments:
      clampPlayheadPositionToSelectedClip()
      if let content = sheetContent(sheet.id) ?? sheetContentForSelection {
        self.sheet = .init(sheet, content)
      }
    case let sheet as SheetTypes.Filter:
      clampPlayheadPositionToSelectedClip()
      if let content = sheetContent(sheet.id) ?? sheetContentForSelection {
        self.sheet = .init(sheet, content)
      }
    case let sheet as SheetTypes.Effect:
      clampPlayheadPositionToSelectedClip()
      if let content = sheetContent(sheet.id) ?? sheetContentForSelection {
        self.sheet = .init(sheet, content)
      }
    case let sheet as SheetTypes.Blur:
      clampPlayheadPositionToSelectedClip()
      if let content = sheetContent(sheet.id) ?? sheetContentForSelection {
        self.sheet = .init(sheet, content)
      }
    case let sheet as SheetTypes.CaptionStyle:
      clampPlayheadPositionToSelectedClip()
      if let content = sheetContent(sheet.id) ?? sheetContentForSelection {
        self.sheet = .init(sheet, content)
      }
    case let sheet as SheetTypes.Animation:
      clampPlayheadPositionToSelectedClip()
      if let content = sheetContentForSelection {
        self.sheet = .init(sheet, content)
      }
    case let sheet as SheetTypes.Transition:
      clampPlayheadPositionToSelectedClip()
      self.sheet = .init(sheet)
    case let sheet as SheetTypes.Crop:
      clampPlayheadPositionToSelectedClip()
      if let content = sheetContent(sheet.id) ?? sheetContentForSelection {
        self.sheet = .init(sheet, content)
      }
      if let associatedEditMode = sheet.associatedEditMode {
        setEditMode(associatedEditMode)
      }
    case let sheet as SheetTypes.Resize:
      clampPlayheadPositionToSelectedClip()
      self.sheet = .init(sheet)
    case let sheet as SheetTypes.Layer:
      clampPlayheadPositionToSelectedClip()
      if let content = sheetContentForSelection {
        self.sheet = .init(sheet, content)
      }
    case let sheet as SheetTypes.FormatText:
      clampPlayheadPositionToSelectedClip()
      if let content = sheetContentForSelection {
        self.sheet = .init(sheet, content)
      }
    case let sheet as SheetTypes.TextOnPath:
      clampPlayheadPositionToSelectedClip()
      if let content = sheetContentForSelection {
        self.sheet = .init(sheet, content)
      }
    case let sheet as SheetTypes.Shape:
      clampPlayheadPositionToSelectedClip()
      if let content = sheetContentForSelection {
        self.sheet = .init(sheet, content)
      }
    case let sheet as SheetTypes.FillStroke:
      clampPlayheadPositionToSelectedClip()
      if let content = sheetContentForSelection {
        self.sheet = .init(sheet, content)
      }
    case let sheet as SheetTypes.TextHighlight:
      clampPlayheadPositionToSelectedClip()
      if let content = sheetContentForSelection {
        self.sheet = .init(sheet, content)
      }
    case let sheet as SheetTypes.Volume:
      clampPlayheadPositionToSelectedClip()
      if let content = sheetContentForSelection {
        self.sheet = .init(sheet, content)
      }
    case let sheet as SheetTypes.ClipSpeed:
      clampPlayheadPositionToSelectedClip()
      if let content = sheetContentForSelection {
        self.sheet = .init(sheet, content)
      }
    case let sheet as SheetTypes.TextBackground:
      clampPlayheadPositionToSelectedClip()
      if let content = sheetContentForSelection {
        self.sheet = .init(sheet, content)
      }
    case let sheet as SheetTypes.DesignColors:
      clampPlayheadPositionToSelectedClip()
      self.sheet = .init(sheet)
    case let sheet as SheetTypes.GreetingColors:
      clampPlayheadPositionToSelectedClip()
      self.sheet = .init(sheet)
    case let sheet as SheetTypes.GreetingFont:
      clampPlayheadPositionToSelectedClip()
      self.sheet = .init(sheet)
    case let sheet as SheetTypes.GreetingSize:
      clampPlayheadPositionToSelectedClip()
      self.sheet = .init(sheet)
    default:
      print("Unhandled sheet type \(event.type)")
    }
  }

  private func delayIfNecessary(_ shouldDelay: Bool, action: @escaping () -> Void) {
    if shouldDelay {
      Task {
        try await Task.sleep(for: .milliseconds(1000))
        action()
      }
    } else {
      action()
    }
  }

  func showExportSheet(_ state: ExportView.State) {
    delayIfNecessary(hideSheetWithCloseAnimation()) { [weak self] in
      self?.export.show(state)
    }
  }

  @discardableResult func hideExportSheet() -> Bool {
    let wasPresented = export.isPresented
    if export.isPresented {
      export.hide()
    }
    return wasPresented
  }

  /// Hides the sheet and returns whether the next presentation waits for its close. A column sheet is no system
  /// presentation, so the next presentation does not wait for it.
  private func hideSheetWithCloseAnimation() -> Bool {
    let wasColumnSheet = isColumnSheetPresented
    return hideSheet() && !wasColumnSheet
  }

  @discardableResult func hideSheet() -> Bool {
    let wasPresented = sheet.isPresented
    if sheet.isPresented {
      sheet.isPresented = false
    }
    return wasPresented
  }
}
