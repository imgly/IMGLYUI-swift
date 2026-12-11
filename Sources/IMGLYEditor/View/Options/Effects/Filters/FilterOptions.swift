@_spi(Internal) import IMGLYCore
@_spi(Internal) import IMGLYCoreUI
import SwiftUI

struct FilterOptions: View {
  /// Observed, so that a change of a selected block refreshes this view.
  @EnvironmentObject private var selectedBlockState: SelectedBlockState
  @EnvironmentObject private var interactor: Interactor
  @Environment(\.imglySelection) private var id
  @State private var sheetState: EffectSheetState = .selection

  let getter: Interactor.RawGetter<AssetSelection> = { engine, block in
    let effects = try? engine.block.getEffects(block)
    if let filter = effects?.first(where: { effect in
      let type = try? engine.block.getType(effect)
      return type?.isFilter ?? false
    }) {
      if let filterId: String = try? engine.block.get(filter, property: .key(.filterLUTFilterId)),
         !filterId.isEmpty {
        let sourceURL: String? = try? engine.block.get(filter, property: .key(.filterLUTFileURI))
        return AssetSelection(identifier: filterId, assetURL: sourceURL, id: filter)
      } else if let lightColor: CGColor = try? engine.block.get(filter, property: .key(.filterDuoToneLightColor)),
                let darkColor: CGColor = try? engine.block.get(filter, property: .key(.filterDuoToneDarkColor)),
                let lightHex = try? lightColor.hex(),
                let darkHex = try? darkColor.hex() {
        return AssetSelection(identifier: DuotoneFilterID.make(lightColor: lightHex, darkColor: darkHex), id: filter)
      }
      return AssetSelection()
    }
    return AssetSelection()
  }

  let setter: Interactor.RawSetter<AssetSelection> = { engine, blocks, value, completion in
    @MainActor func createLUT(
      _ id: Interactor.BlockID,
      source: String,
      index: Int? = nil,
    ) throws {
      if let index {
        try engine.block.removeEffect(id, index: index)
      }
      let filter = try engine.block.createEffect(.lutFilter)
      try engine.block.set(filter, property: .key(.filterLUTFileURI), value: source)
      // Set the filterId immediately so the UI can highlight the selected filter
      // before the engine downloads the LUT file
      if let filterId = value.identifier {
        try engine.block.set(filter, property: .key(.filterLUTFilterId), value: filterId)
      }
      let horizontalTileCount = Int(value.metadata?[.horizontalTileCount] ?? "5") ?? 5
      let verticalTileCount = Int(value.metadata?[.verticalTileCount] ?? "5") ?? 5
      try engine.block.set(filter, property: .key(.filterLUTHorizontalTileCount), value: horizontalTileCount)
      try engine.block.set(filter, property: .key(.filterLUTVerticalTileCount), value: verticalTileCount)
      try engine.block.set(filter, property: .key(.filterLUTIntensity), value: 1.0)
      try engine.block.appendEffect(id, effectID: filter)
    }

    @MainActor func createDuoTone(_ id: Interactor.BlockID, index: Int? = nil) throws {
      if let index {
        try engine.block.removeEffect(id, index: index)
      }
      let filter = try engine.block.createEffect(.duotoneFilter)
      guard let lightHex = value.metadata?[.lightColor],
            let darkHex = value.metadata?[.darkColor],
            let lightColor = CGColor.imgly.hex(lightHex),
            let darkColor = CGColor.imgly.hex(darkHex) else {
        throw Error(errorDescription: "Could not retrieve colors for DuoTone filter.")
      }
      try engine.block.set(filter, property: .key(.filterDuoToneLightColor), value: lightColor)
      try engine.block.set(filter, property: .key(.filterDuoToneDarkColor), value: darkColor)
      try engine.block.set(filter, property: .key(.filterDuoToneIntensity), value: 0.0)
      try engine.block.appendEffect(id, effectID: filter)
    }

    try blocks.forEach { block in
      let effects = try? engine.block.getEffects(block)

      if value.identifier != nil {
        var index: Int?
        if let filter = effects?.first(where: { effect in
          let type = try? engine.block.getType(effect)
          return type?.isFilter ?? false
        }) {
          index = effects?.firstIndex(of: filter)
        }
        if let source = value.assetURL {
          try createLUT(block, source: source, index: index)
        } else {
          try createDuoTone(block, index: index)
        }
      } else {
        let filters = effects?.filter {
          let type = try? engine.block.getType($0)
          return type?.isFilter ?? false
        }
        try filters?.forEach { filter in
          if let index = effects?.firstIndex(of: filter) {
            try engine.block.removeEffect(block, index: index)
          }
        }
      }
    }
    return try (completion?(engine, blocks, true) ?? true)
  }

  var body: some View {
    let selection = interactor.bind(id, getter: getter, setter: setter)
    EffectOptions(
      selection: selection,
      item: { asset, binding in FilterItem(asset: asset, selection: selection, sheetState: binding) },
      identifier: { identifier(for: $0) },
      sources: [.init(id: "ly.img.filter")],
      sheetState: $sheetState,
    )
    // The source lists the filters of each group together, so a gap divides the groups, such as duotone and LUT bw.
    .imgly.assetGridSection { AnyHashable($0.result.groups) }
  }

  private func identifier(for asset: AssetLoader.Asset) -> String? {
    // The merged `ly.img.filter` source contains both LUT and duotone assets. Duotone assets carry
    // `lightColor` / `darkColor` metadata — LUT assets don't.
    if let lightColor = asset.result.meta?[.lightColor],
       let darkColor = asset.result.meta?[.darkColor] {
      return DuotoneFilterID.make(lightColor: lightColor, darkColor: darkColor)
    }
    return asset.result.id
  }
}

// MARK: - Private Extensions

private enum AssetSelectionMetaKey: String {
  case lightColor
  case darkColor
  case horizontalTileCount
  case verticalTileCount
}

private extension [String: String] {
  subscript(_ key: AssetSelectionMetaKey) -> Value? {
    self[key.rawValue]
  }
}

private extension String {
  var isFilter: Bool {
    hasSuffix("lut_filter") || hasSuffix("duotone_filter")
  }
}
