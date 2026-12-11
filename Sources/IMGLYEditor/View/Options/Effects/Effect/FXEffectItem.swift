@_spi(Internal) import IMGLYCore
@_spi(Internal) import IMGLYCoreUI
import SwiftUI

struct FXEffectItem: View {
  let asset: AssetLoader.Asset
  @Binding var selection: AssetSelection?
  @Binding var sheetState: EffectSheetState
  @EnvironmentObject private var interactor: Interactor

  var body: some View {
    let identifier = asset.result.effectType
    let selected = selection?.identifier == identifier
    var properties: [EffectProperty] = []
    if let effectID = selection?.identifier, let effect = Interactor.EffectType(rawValue: effectID) {
      if effect == .customShader, let engine = interactor.engine, let block = selection?.id {
        properties = EffectProperty.customShaderProperties(engine: engine, effect: block)
      } else {
        properties = EffectProperty.properties(for: effect, and: selection?.id)
      }
    }

    return SelectableAssetItem(content: {
      ReloadableAsyncImage(asset: asset) { image in
        image
          .resizable()
          .aspectRatio(contentMode: .fill)
          .frame(minWidth: 0, minHeight: 0)
          .clipped()
          .aspectRatio(1, contentMode: .fit)
          .cornerRadius(8)
      } onTap: {
        selection = AssetSelection(
          identifier: identifier,
        )
      }
    }, title: asset.result.label ?? "", selected: selected, properties: properties, asset: asset,
    sheetState: $sheetState)
  }
}
