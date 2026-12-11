@_spi(Internal) import IMGLYCore
@_spi(Internal) import IMGLYCoreUI
import IMGLYEngine
import SwiftUI

struct TransitionOptions: View {
  /// Observed, so that a change of a selected block refreshes this view.
  @EnvironmentObject private var selectedBlockState: SelectedBlockState
  @EnvironmentObject private var interactor: Interactor
  @Environment(\.imglySelection) private var outgoingID

  @State private var sheetState: EffectSheetState = .selection
  @State private var hasTransitionsInTrack = false

  private static let sourceID = "ly.img.transitions"

  private func getter(engine: Engine, block: DesignBlockID) -> AssetSelection {
    guard let transition = try? engine.block.getTransition(block), engine.block.isValid(transition),
          let type = try? engine.block.getType(transition) else {
      return AssetSelection()
    }
    let shortType = type.components(separatedBy: "/").last
    let identifier = shortType == TransitionPropertyDefinitions.customShaderType
      ? try? engine.block.getCustomShaderProgramId(transition)
      : shortType
    return AssetSelection(identifier: identifier, id: transition)
  }

  /// Only the None tile sets the selection. A preset tile applies its asset with `apply(_:)`.
  private func setter(engine: Engine, block: DesignBlockID, value: AssetSelection) throws -> Bool {
    let existing = try engine.block.getTransition(block)
    guard value.identifier == nil, engine.block.isValid(existing) else { return false }
    try engine.block.destroy(existing)
    return true
  }

  /// Applies the preset through its asset source, so the engine writes its settings and registers its shader program.
  private func apply(_ asset: AssetLoader.Asset) {
    guard let engine = interactor.engine, let outgoingID else { return }
    Task {
      do {
        try await engine.asset.applyToBlock(sourceID: asset.sourceID, assetResult: asset.result, block: outgoingID)
        if asset.result.meta?["type"] != "none" {
          try clearConflictingAnimations(engine: engine, outgoing: outgoingID)
        }
        try engine.editor.addUndoStep()
        if let pageID = interactor.timelineProperties.currentPage {
          interactor.timelineProperties.timeline?.animationPreview.playTransition(
            engine: engine,
            pageID: pageID,
            outgoing: outgoingID,
          )
        }
        refreshTrackAction()
      } catch {
        interactor.handleError(error)
      }
    }
  }

  var body: some View {
    let selection = interactor.bind(
      outgoingID,
      getter: { engine, block in getter(engine: engine, block: block) },
      setter: { engine, blocks, value, _ in
        var changed = false
        for block in blocks {
          changed = try setter(engine: engine, block: block, value: value) || changed
        }
        if changed {
          try engine.editor.addUndoStep()
          if let pageID = interactor.timelineProperties.currentPage,
             let outgoingID {
            interactor.timelineProperties.timeline?.animationPreview.playTransition(
              engine: engine,
              pageID: pageID,
              outgoing: outgoingID,
            )
          }
        }
        return changed
      },
      completion: nil,
    )

    VStack(spacing: 0) {
      EffectOptions(
        selection: selection,
        item: { asset, state in
          if asset.result.meta?["type"] == "none" {
            EmptyView()
          } else {
            TransitionItem(
              asset: asset,
              selection: selection,
              sheetState: state,
              apply: apply,
            )
          }
        },
        identifier: { transitionPresetIdentifier($0.result) },
        sources: [.init(id: Self.sourceID)],
        sheetState: $sheetState,
      )
      if case .selection = sheetState {
        if let outgoingID, selection.wrappedValue?.identifier != nil {
          Button {
            applyToTrack(outgoing: outgoingID)
          } label: {
            Text(String(localized: .imgly
                .localized("ly_img_editor_sheet_transition_button_apply_to_all_clips_in_track")))
              .frame(maxWidth: .infinity)
          }
          .buttonStyle(.borderedProminent)
          .controlSize(.large)
          .padding(.horizontal, 16)
          .padding(.top, 16)
          .padding(.bottom, 16)
        } else if hasTransitionsInTrack, let outgoingID {
          Button(role: .destructive) {
            removeFromTrack(outgoing: outgoingID)
          } label: {
            Text(String(localized: .imgly
                .localized("ly_img_editor_sheet_transition_button_remove_all_transitions_in_track")))
              .frame(maxWidth: .infinity)
          }
          .buttonStyle(.borderedProminent)
          .controlSize(.large)
          .tint(.red)
          .padding(.horizontal, 16)
          .padding(.top, 16)
          .padding(.bottom, 16)
        }
      }
    }
    .imgly.sheetBackground()
    .onAppear {
      refreshTrackAction()
    }
    .onChange(of: outgoingID) { _ in
      refreshTrackAction()
    }
    .onChange(of: selection.wrappedValue?.identifier) { _ in
      refreshTrackAction()
      if case let .properties(asset) = sheetState {
        sheetState = .selection
        interactor.sheet.commit { $0.style = asset.previousStyle }
      }
    }
    // Android emits a transition preview after a properties-sheet change finishes. Asset-backed
    // controls publish their commit through the engine history signal, so replay once that step lands.
    .onChange(of: interactor.historyVersion) { _ in
      previewTransitionAfterPropertyChange()
      refreshPropertiesPage()
    }
  }

  private var propertiesPageAssetID: String? {
    guard case let .properties(page) = sheetState else { return nil }
    return page.properties.first?.assetContext?.assetResult.id
  }

  /// An undo or a redo can change the clip after the cut, which decides the rows that the preset offers.
  private func refreshPropertiesPage() {
    guard let assetID = propertiesPageAssetID, let engine = interactor.engine, let outgoingID else { return }
    Task {
      do {
        let assets = try await engine.asset.findAssets(
          sourceID: Self.sourceID,
          query: .init(query: nil, page: 0, perPage: 65),
        ).assets
        // Another page can open while the query runs.
        guard propertiesPageAssetID == assetID,
              case let .properties(page) = sheetState,
              let transitionID = getter(engine: engine, block: outgoingID).id,
              let asset = assets.first(where: { $0.id == assetID }),
              let properties = asset.payload?.properties else { return }
        sheetState = .properties(AssetProperties(
          title: page.title,
          backTitle: page.backTitle,
          properties: TransitionPropertyDefinitions.properties(
            from: properties,
            sourceID: Self.sourceID,
            assetResult: asset,
            transitionBlockID: transitionID,
            engine: engine,
          ),
          previousStyle: page.previousStyle,
        ))
      } catch {
        interactor.handleError(error)
      }
    }
  }

  private func refreshTrackAction() {
    guard let engine = interactor.engine, let outgoingID else { return }
    hasTransitionsInTrack = trackHasRealTransition(engine: engine, outgoing: outgoingID)
    updateSheetHeight()
  }

  private func updateSheetHeight() {
    guard case .selection = sheetState else { return }
    let hasSelectedTransition = outgoingID.flatMap { id in
      interactor.engine.map { getter(engine: $0, block: id).identifier != nil }
    } ?? false
    let detent: PresentationDetent = hasSelectedTransition || hasTransitionsInTrack
      ? .imgly.small
      : .imgly.tiny
    guard interactor.sheet.style.detent != detent else { return }
    interactor.sheet.commit { $0.style = .only(detent: detent) }
  }

  private func previewTransitionAfterPropertyChange() {
    guard sheetState.isProperties,
          let engine = interactor.engine,
          let outgoingID,
          let pageID = interactor.timelineProperties.currentPage else { return }
    interactor.timelineProperties.timeline?.animationPreview.playTransition(
      engine: engine,
      pageID: pageID,
      outgoing: outgoingID,
    )
  }

  private func applyToTrack(outgoing: DesignBlockID) {
    guard let engine = interactor.engine,
          let active = try? engine.block.getTransition(outgoing), engine.block.isValid(active) else { return }
    do {
      for candidate in transitionTrackChildren(engine: engine, clip: outgoing) where candidate != outgoing {
        let existing = try engine.block.getTransition(candidate)
        guard let incoming = transitionIncomingClip(engine: engine, outgoing: candidate) else { continue }
        let duplicate = try engine.block.duplicate(active, attachToParent: false)
        let maximumDuration = min(
          try engine.block.getDuration(candidate) / 2,
          try engine.block.getDuration(incoming) / 2,
        )
        try engine.block.setDuration(
          duplicate,
          duration: min(try engine.block.getDuration(duplicate), maximumDuration),
        )
        try engine.block.setTransition(candidate, transition: duplicate)
        if engine.block.isValid(existing) {
          try engine.block.destroy(existing)
        }
        try clearConflictingAnimations(engine: engine, outgoing: candidate)
      }
      try engine.editor.addUndoStep()
      interactor.refreshTimelineAfterHistoryChange()
      refreshTrackAction()
    } catch { interactor.handleError(error) }
  }

  private func removeFromTrack(outgoing: DesignBlockID) {
    guard let engine = interactor.engine else { return }
    do {
      for clip in transitionTrackChildren(engine: engine, clip: outgoing)
        where (try? engine.block.supportsTransition(clip)) == true {
        let transition = try engine.block.getTransition(clip)
        if engine.block.isValid(transition) {
          try engine.block.destroy(transition)
        }
      }
      try engine.editor.addUndoStep()
      interactor.refreshTimelineAfterHistoryChange()
      refreshTrackAction()
    } catch { interactor.handleError(error) }
  }
}

/// Every custom-shader preset has the same type, so its id, which is also its program id, tells the presets apart.
private func transitionPresetIdentifier(_ result: AssetResult) -> String? {
  result.meta?["type"] == TransitionPropertyDefinitions.customShaderType ? result.id : result.meta?["type"]
}

private struct TransitionItem: View {
  let asset: AssetLoader.Asset
  @Binding var selection: AssetSelection?
  @Binding var sheetState: EffectSheetState
  let apply: (AssetLoader.Asset) -> Void
  @EnvironmentObject private var interactor: Interactor

  private var identifier: String? {
    transitionPresetIdentifier(asset.result)
  }

  private var selected: Bool {
    selection?.identifier == identifier
  }

  private var title: String {
    let fallback = asset.result.label ?? ""
    let slug = asset.result.id.components(separatedBy: ".").last ?? ""
    guard !slug.isEmpty else { return fallback }
    let key = "ly_img_editor_asset_label_\(slug.replacingOccurrences(of: "-", with: "_"))"
    let resolved = String(localized: .imgly.localized(String.LocalizationValue(key)))
    return resolved == key ? fallback : resolved
  }

  private var properties: [EffectProperty] {
    guard let properties = asset.result.payload?.properties, let id = selection?.id,
          let engine = interactor.engine else { return [] }
    return TransitionPropertyDefinitions.properties(
      from: properties,
      sourceID: asset.sourceID,
      assetResult: asset.result,
      transitionBlockID: id,
      engine: engine,
    )
  }

  var body: some View {
    SelectableAssetItem(content: {
      ReloadableAsyncImage(url: asset.result.thumbURL, accessibilityLabel: title) { image in
        image.resizable().aspectRatio(contentMode: .fill).clipped().aspectRatio(1, contentMode: .fit).cornerRadius(8)
      } onTap: {
        apply(asset)
      }
    }, title: title, selected: selected, properties: properties, asset: asset, sheetState: $sheetState)
  }
}
