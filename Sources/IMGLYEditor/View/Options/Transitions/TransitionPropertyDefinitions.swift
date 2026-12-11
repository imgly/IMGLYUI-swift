import Foundation
@_spi(Internal) import IMGLYCore
import IMGLYEngine

/// Transition assets use the same payload schema as animations. Keeping this adapter separate
/// leaves transition-specific localization and metadata free to diverge without copying the
/// generic property conversion code.
enum TransitionPropertyDefinitions {
  /// The `meta.type` of every custom-shader preset and the short type of its block.
  static let customShaderType = "custom-shader"

  /// The rows of a transition preset. A parameter of a custom-shader preset gets its label from its program, whose id
  /// is the asset id and which the engine registers when the preset is applied.
  @MainActor
  static func properties(
    from assetProperties: [AssetProperty],
    sourceID: String,
    assetResult: AssetResult,
    transitionBlockID: Interactor.BlockID,
    engine: Engine,
  ) -> [EffectProperty] {
    let program: CustomShaderProgramDefinition? = if assetResult.meta?["type"] == customShaderType {
      try? engine.block.getCustomShaderProgram(assetResult.id)
    } else {
      nil
    }
    return properties(
      from: assetProperties,
      sourceID: sourceID,
      assetResult: assetResult,
      transitionBlockID: transitionBlockID,
      program: program,
    )
  }

  /// The payload decides the rows and their asset context, so an edit still goes through the asset-property apply
  /// path. `program` only replaces the control of each of its parameters, for the label and the option labels.
  static func properties(
    from assetProperties: [AssetProperty],
    sourceID: String,
    assetResult: AssetResult,
    transitionBlockID: Interactor.BlockID,
    program: CustomShaderProgramDefinition?,
    locale: Foundation.Locale = .current,
  ) -> [EffectProperty] {
    let rows = AnimationPropertyDefinitions.properties(
      from: assetProperties,
      sourceID: sourceID,
      assetResult: assetResult,
      animationBlockID: transitionBlockID,
    )
    guard let program else { return rows }
    let shaderRows = EffectProperty.customShaderProperties(
      program: program,
      block: transitionBlockID,
      propertyPrefix: AnimationPropertyDefinitions.transitionCustomShaderParameterPrefix,
      labelKeyPrefix: "ly_img_editor_sheet_transition_label_custom_shader_",
      locale: locale,
    )
    return rows.map { row in
      guard var shaderRow = shaderRows.first(where: { $0.property == row.property }) else { return row }
      shaderRow.assetContext = row.assetContext
      return shaderRow
    }
  }
}
