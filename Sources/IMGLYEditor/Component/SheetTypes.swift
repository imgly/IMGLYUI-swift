import IMGLYEngine
import SwiftUI

/// A type that represents a sheet used in the editor.
/// - Note: Avoid conforming custom types to this protocol. If you want to create a custom sheet use
/// ``EditorEvent/openSheet(style:associatedEditMode:content:)`` instead.
public protocol SheetType {
  /// The style of the sheet.
  var style: SheetStyle { get }
}

protocol SheetTypeWithEditMode: SheetType {
  /// The edit mode associated with this sheet. It will be automatically applied.
  var associatedEditMode: IMGLYEngine.EditMode? { get }
}

protocol SheetTypeForDesignBlock: SheetType {
  var id: DesignBlockID { get }
}

/// A namespace for ``SheetType``s.
public enum SheetTypes {
  struct Custom: SheetTypeWithEditMode {
    let style: SheetStyle
    let content: () -> any View
    let associatedEditMode: IMGLYEngine.EditMode?
  }
}

public extension SheetTypes {
  /// A sheet to display the ``IMGLYCoreUI/AssetLibrary`` in order to add assets to the scene..
  struct LibraryAdd: SheetType {
    public let style: SheetStyle
    let content: () -> any View
  }

  /// A sheet to display the ``IMGLYCoreUI/AssetLibrary`` in order to replace assets in the scene.
  struct LibraryReplace: SheetType {
    public let style: SheetStyle
    let content: () -> any View
  }

  /// A sheet that is used for voiceover recording.
  struct Voiceover: SheetType {
    public let style: SheetStyle
  }

  /// A sheet that is used to reorder videos on the background track.
  struct Reorder: SheetType {
    public let style: SheetStyle
  }

  /// A sheet that is used to create and edit captions on a video.
  struct Captions: SheetType {
    public let style: SheetStyle
  }

  /// A sheet that is used to make adjustments to design blocks with image and video fills.
  struct Adjustments: SheetTypeForDesignBlock {
    public let style: SheetStyle
    let id: DesignBlockID
  }

  /// A sheet that is used to set filters to design blocks with image and video fills.
  struct Filter: SheetTypeForDesignBlock {
    public let style: SheetStyle
    let id: DesignBlockID
  }

  /// A sheet that is used to set effects to design blocks with image and video fills.
  struct Effect: SheetTypeForDesignBlock {
    public let style: SheetStyle
    let id: DesignBlockID
  }

  /// A sheet that is used to set blurs to design blocks with image and video fills.
  struct Blur: SheetTypeForDesignBlock {
    public let style: SheetStyle
    let id: DesignBlockID
  }

  /// A sheet that is used to apply a caption style preset to a caption block.
  struct CaptionStyle: SheetTypeForDesignBlock {
    public let style: SheetStyle
    let id: DesignBlockID
  }

  /// A sheet that is used to crop design blocks with image and video fills.
  struct Crop: SheetTypeForDesignBlock, SheetTypeWithEditMode {
    public let style: SheetStyle
    let id: DesignBlockID
    let assetSourceIDs: [String]
    let associatedEditMode: IMGLYEngine.EditMode? = .crop
  }

  /// A sheet that is used to resize pages.
  struct Resize: SheetType {
    public let style: SheetStyle
  }

  /// A sheet that is used to control the layering of design blocks.
  struct Layer: SheetType {
    public let style: SheetStyle
  }

  /// A sheet that is used to control formatting of text blocks.
  struct FormatText: SheetType {
    public let style: SheetStyle
  }

  /// A sheet that is used to control placing text along an SVG baseline path.
  struct TextOnPath: SheetType {
    public let style: SheetStyle
  }

  /// A sheet that is used to control the shape of various blocks.
  struct Shape: SheetType {
    public let style: SheetStyle
  }

  /// A sheet that is used to control the fill and/or stroke of various blocks.
  struct FillStroke: SheetType {
    public let style: SheetStyle
    /// When `true`, only the fill section is shown (no stroke).
    public let fillOnly: Bool
  }

  /// A sheet that is used to control the volume of audio/video.
  struct Volume: SheetType {
    public let style: SheetStyle
  }

  /// A sheet that is used to control playback speed of clips.
  struct ClipSpeed: SheetType {
    public let style: SheetStyle
  }

  /// A sheet that is used to control the text background properties.
  struct TextBackground: SheetType {
    public let style: SheetStyle
  }

  /// A sheet that is used to control the highlight color of text.
  struct TextHighlight: SheetType {
    public let style: SheetStyle
  }

  /// A sheet that is used to configure animations on design blocks.
  struct Animation: SheetType {
    public let style: SheetStyle
  }

  /// A sheet that is used to configure a transition owned by an outgoing clip.
  struct Transition: SheetTypeForDesignBlock {
    public let style: SheetStyle
    let id: DesignBlockID
  }
}

public extension SheetType where Self == SheetTypes.LibraryAdd {
  /// Creates a ``SheetType`` to add assets to the scene from the configured ``IMGLYCoreUI/AssetLibrary``.
  /// - Parameters:
  ///   - style: The style of the sheet. By default, the ``SheetStyle/addAsset(detent:detents:)`` style is used.
  ///   - content: The content of the sheet.
  /// - Returns: The created ``SheetTypes/LibraryAdd`` sheet type.
  static func libraryAdd(
    style: SheetStyle = .addAsset(),
    @ViewBuilder content: @escaping () -> any View,
  ) -> Self {
    Self(style: style, content: content)
  }

  /// Creates a ``SheetType`` to add assets to the scene from a custom asset library defined by the provided `content`
  /// with an ``IMGLYCoreUI/AssetLibraryBuilder`` independent of the configured ``IMGLYCoreUI/AssetLibrary``.
  /// - Parameters:
  ///   - title: The title of the sheet.
  ///   - style: The style of the sheet. By default, the ``SheetStyle/addAsset(detent:detents:)`` style is used.
  ///   - content: The content of the sheet.
  /// - Returns: The created ``SheetTypes/LibraryAdd`` sheet type.
  @MainActor
  static func libraryAdd(
    _ title: LocalizedStringResource,
    style: SheetStyle = .addAsset(),
    @AssetLibraryBuilder content: @escaping () -> AssetLibraryContent,
  ) -> Self {
    Self(style: style, content: { AssetLibraryTab(title, content: content) { _ in EmptyView() } })
  }
}

public extension SheetType where Self == SheetTypes.LibraryReplace {
  /// Creates a ``SheetType`` to replace assets in the scene from the configured ``IMGLYCoreUI/AssetLibrary``.
  /// - Parameters:
  ///   - style: The style of the sheet. By default, the ``SheetStyle/default(isFloating:detent:detents:)`` style is
  /// used.
  ///   - content: The content of the sheet.
  /// - Returns: The created ``SheetTypes/LibraryReplace`` sheet type.
  static func libraryReplace(
    style: SheetStyle = .default(),
    @ViewBuilder content: @escaping () -> any View,
  ) -> Self {
    Self(style: style, content: content)
  }

  /// Creates a ``SheetType`` to replace assets in the scene from a custom asset library defined by the provided
  /// `content` with an ``IMGLYCoreUI/AssetLibraryBuilder`` independent of the configured ``IMGLYCoreUI/AssetLibrary``.
  /// - Parameters:
  ///   - title: The title of the sheet.
  ///   - style: The style of the sheet. By default, the ``SheetStyle/default(isFloating:detent:detents:)`` style is
  /// used.
  ///   - content: The content of the sheet.
  /// - Returns: The created ``SheetTypes/LibraryReplace`` sheet type.
  @MainActor
  static func libraryReplace(
    _ title: LocalizedStringResource,
    style: SheetStyle = .default(),
    @AssetLibraryBuilder content: @escaping () -> AssetLibraryContent,
  ) -> Self {
    Self(style: style, content: { AssetLibraryTab(title, content: content) { _ in EmptyView() } })
  }
}

public extension SheetType where Self == SheetTypes.Voiceover {
  /// Creates a ``SheetType`` that is used for voiceover recording.
  /// - Parameter style: The style of the sheet. By default, the ``SheetStyle/only(isFloating:detent:)`` style is used.
  /// - Returns: The created ``SheetTypes/Voiceover`` sheet type.
  static func voiceover(style: SheetStyle = .only(isFloating: true, detent: .imgly.micro)) -> Self {
    Self(style: style)
  }
}

public extension SheetType where Self == SheetTypes.Reorder {
  /// Creates a ``SheetType`` that is used to reorder videos on the background track.
  /// - Parameter style: The style of the sheet. By default, the ``SheetStyle/only(isFloating:detent:)`` style is
  /// - Returns: The created ``SheetTypes/Reorder`` sheet type.
  static func reorder(style: SheetStyle = .only(detent: .imgly.medium)) -> Self {
    Self(style: style)
  }
}

public extension SheetType where Self == SheetTypes.Captions {
  /// Creates a ``SheetType`` that is used to create and edit captions on a video.
  /// - Parameter style: The style of the sheet. By default, the sheet opens at the compact
  /// ``IMGLYCore/IMGLY/small`` detent (enough for the "Add Captions" actions) and can be dragged up to
  /// ``IMGLYCore/IMGLY/medium`` / ``IMGLYCore/IMGLY/large`` for the caption list and while editing.
  /// - Returns: The created ``SheetTypes/Captions`` sheet type.
  static func captions(
    style: SheetStyle = .default(detent: .imgly.small, detents: [.imgly.small, .imgly.medium, .imgly.large]),
  ) -> Self {
    Self(style: style)
  }
}

public extension SheetType where Self == SheetTypes.Adjustments {
  /// Creates a ``SheetType`` that is used to make adjustments to design blocks with image and video fills
  /// - Parameters:
  ///   - style: The style of the sheet. By default, the ``SheetStyle/only(isFloating:detent:)`` style is used.
  ///   - id: The id of the design block to apply the adjustments.
  /// - Returns: The created ``SheetTypes/Adjustments`` sheet type.
  static func adjustments(style: SheetStyle = .only(detent: .imgly.medium), id: DesignBlockID) -> Self {
    Self(style: style, id: id)
  }
}

public extension SheetType where Self == SheetTypes.Filter {
  /// Creates a ``SheetType`` that is used to set filters to design blocks with image and video fills.
  /// - Parameters:
  ///   - style: The style of the sheet. By default, the ``SheetStyle/only(isFloating:detent:)`` style is used.
  ///   - id: The id of the design block to apply the filter.
  /// - Returns: The created ``SheetTypes/Filter`` sheet type.
  static func filter(style: SheetStyle = .only(detent: .imgly.tiny), id: DesignBlockID) -> Self {
    Self(style: style, id: id)
  }
}

public extension SheetType where Self == SheetTypes.Effect {
  /// Creates a ``SheetType`` that is used to set effects to design blocks with image and video fills.
  /// - Parameters:
  ///   - style: The style of the sheet. By default, the ``SheetStyle/only(isFloating:detent:)`` style is used.
  ///   - id: The id of the design block to apply the effect.
  /// - Returns: The created ``SheetTypes/Effect`` sheet type.
  static func effect(style: SheetStyle = .only(detent: .imgly.tiny), id: DesignBlockID) -> Self {
    Self(style: style, id: id)
  }
}

public extension SheetType where Self == SheetTypes.Blur {
  /// Creates a ``SheetType`` that is used to set blurs to design blocks with image and video fills.
  /// - Parameters:
  ///   - style: The style of the sheet. By default, the ``SheetStyle/only(isFloating:detent:)`` style is used.
  ///   - id: The id of the design block to apply the blur.
  /// - Returns: The created ``SheetTypes/Blur`` sheet type.
  static func blur(style: SheetStyle = .only(detent: .imgly.tiny), id: DesignBlockID) -> Self {
    Self(style: style, id: id)
  }
}

public extension SheetType where Self == SheetTypes.CaptionStyle {
  /// Creates a ``SheetType`` that is used to apply a caption style preset to a caption block.
  /// - Parameters:
  ///   - style: The style of the sheet. By default, the ``SheetStyle/only(isFloating:detent:)`` style is used
  /// with a compact detent.
  ///   - id: The id of the caption block to style.
  /// - Returns: The created ``SheetTypes/CaptionStyle`` sheet type.
  static func captionStyle(style: SheetStyle = .only(detent: .imgly.tiny), id: DesignBlockID) -> Self {
    Self(style: style, id: id)
  }
}

public extension SheetType where Self == SheetTypes.Crop {
  /// Creates a ``SheetType`` that is used to crop design blocks with image and video fills.
  /// - Parameters:
  ///   - style: The style of the sheet. By default, the ``SheetStyle/only(isFloating:detent:)`` style is
  /// used.
  ///   - id: The id of the design block to apply the crop.
  ///   - assetSourceIDs: The ids of the asset sources. By default, the crop presets asset source is used.
  /// - Returns: The created ``SheetTypes/Crop`` sheet type.
  static func crop(
    style: SheetStyle = .only(detent: .imgly.medium),
    id: DesignBlockID,
    assetSourceIDs: [String] = ["ly.img.crop.presets"],
  ) -> Self {
    Self(style: style, id: id, assetSourceIDs: assetSourceIDs)
  }
}

public extension SheetType where Self == SheetTypes.Resize {
  /// Creates a ``SheetType`` that is used to resize pages.
  /// - Parameter style: The style of the sheet. By default, the ``SheetStyle/only(isFloating:detent:)``style is
  /// used.
  /// - Returns: The created ``SheetTypes/Resize`` sheet type.
  static func resize(
    style: SheetStyle = .only(detent: .imgly.small),
  ) -> Self {
    Self(style: style)
  }
}

public extension SheetType where Self == SheetTypes.Layer {
  /// Creates a ``SheetType`` that is used to control the layering of design blocks.
  /// - Parameter style: The style of the sheet. By default, the ``SheetStyle/only(isFloating:detent:)`` style is used.
  /// - Returns: The created ``SheetTypes/Layer`` sheet type.
  static func layer(style: SheetStyle = .only(detent: .imgly.medium)) -> Self {
    Self(style: style)
  }
}

public extension SheetType where Self == SheetTypes.FormatText {
  /// Creates a ``SheetType`` that is used to control formatting of text blocks.
  /// - Parameter style: The style of the sheet. By default, the ``SheetStyle/only(isFloating:detent:)`` style is used.
  /// - Returns: The created ``SheetTypes/FormatText`` sheet type.
  static func formatText(style: SheetStyle = .only(detent: .imgly.medium)) -> Self {
    Self(style: style)
  }
}

public extension SheetType where Self == SheetTypes.TextOnPath {
  /// Creates a ``SheetType`` that is used to control placing text along an SVG baseline path.
  /// - Parameter style: The style of the sheet. By default, the ``SheetStyle/only(isFloating:detent:)`` style is used.
  /// - Returns: The created ``SheetTypes/TextOnPath`` sheet type.
  static func textOnPath(style: SheetStyle = .only(detent: .imgly.tiny)) -> Self {
    Self(style: style)
  }
}

public extension SheetType where Self == SheetTypes.Shape {
  /// Creates a ``SheetType`` that is used to control the shape of various blocks.
  /// - Parameter style: The style of the sheet. By default, the ``SheetStyle/default(isFloating:detent:detents:)``
  /// style is used.
  /// - Returns: The created ``SheetTypes/Shape`` sheet type.
  static func shape(style: SheetStyle = .default(detent: .imgly.small, detents: [.imgly.tiny, .imgly.small]))
    -> Self {
    Self(style: style)
  }
}

public extension SheetType where Self == SheetTypes.FillStroke {
  /// Creates a ``SheetType`` that is used to control the fill and/or stroke of various blocks.
  /// - Parameters:
  ///   - style: The style of the sheet. By default, the ``SheetStyle/default(isFloating:detent:detents:)``
  ///     style is used.
  ///   - fillOnly: When `true`, the sheet shows only the fill section. Defaults to `false`.
  /// - Returns: The created ``SheetTypes/FillStroke`` sheet type.
  static func fillStroke(style: SheetStyle = .default(), fillOnly: Bool = false) -> Self {
    Self(style: style, fillOnly: fillOnly)
  }
}

public extension SheetType where Self == SheetTypes.Volume {
  /// Creates a ``SheetType`` that is used to control the volume of audio/video.
  /// - Parameter style: The style of the sheet. By default, the ``SheetStyle/only(isFloating:detent:)`` style is used.
  /// - Returns: The created ``SheetTypes/Volume`` sheet
  static func volume(style: SheetStyle = .only(detent: .imgly.tiny)) -> Self {
    Self(style: style)
  }
}

public extension SheetType where Self == SheetTypes.ClipSpeed {
  /// Creates a ``SheetType`` that is used to control the playback speed of clips.
  /// - Parameter style: The style of the sheet. By default, the ``SheetStyle/only(isFloating:detent:)`` style is used.
  /// - Returns: The created ``SheetTypes/ClipSpeed`` sheet type.
  static func clipSpeed(style: SheetStyle = .only(detent: .imgly.small)) -> Self {
    Self(style: style)
  }
}

public extension SheetType where Self == SheetTypes.TextBackground {
  /// Creates a ``SheetType`` that is used to control the text background properties.
  /// - Parameter style: The style of the sheet. By default, the ``SheetStyle/only(isFloating:detent:)`` style is used.
  /// - Returns: The created ``SheetTypes/TextBackground`` sheet
  static func textBackground(style: SheetStyle = .only(detent: .imgly.medium)) -> Self {
    Self(style: style)
  }
}

public extension SheetType where Self == SheetTypes.TextHighlight {
  /// Creates a ``SheetType`` that is used to control the highlight color of text. The sheet changes the whole text of
  /// the selected text or caption block. While a text block is edited, it changes only the selected characters, if any.
  /// - Parameter style: The style of the sheet. By default, the ``SheetStyle/only(isFloating:detent:)`` style is used.
  /// - Returns: The created ``SheetTypes/TextHighlight`` sheet type.
  static func textHighlight(style: SheetStyle = .only(detent: .imgly.tiny)) -> Self {
    Self(style: style)
  }
}

public extension SheetType where Self == SheetTypes.Animation {
  /// Creates a ``SheetType`` that is used to configure animations on design blocks.
  /// - Parameter style: The style of the sheet. By default, the ``SheetStyle/only(isFloating:detent:)`` style is used.
  /// - Returns: The created ``SheetTypes/Animation`` sheet type.
  static func animation(style: SheetStyle = .only(detent: .imgly.small)) -> Self {
    Self(style: style)
  }
}

public extension SheetType where Self == SheetTypes.Transition {
  /// Creates a sheet for configuring the outgoing transition of `id`.
  static func transition(style: SheetStyle = .only(detent: .imgly.small), id: DesignBlockID) -> Self {
    Self(style: style, id: id)
  }
}

// MARK: - Postcard

@_spi(Internal) public extension SheetTypes {
  /// A sheet that is used to change the design colors.
  struct DesignColors: SheetType {
    public let style: SheetStyle
  }

  /// A sheet that is used to change the font size.
  struct GreetingSize: SheetTypeForDesignBlock {
    public let style: SheetStyle
    let id: DesignBlockID
  }

  /// A sheet that is used to change the color.
  struct GreetingColors: SheetTypeForDesignBlock {
    public let style: SheetStyle
    let id: DesignBlockID
    let colorPalette: [NamedColor]?
  }

  /// A sheet that is used to change the font.
  struct GreetingFont: SheetTypeForDesignBlock {
    public let style: SheetStyle
    let id: DesignBlockID
    let fontFamilies: [String]?
  }
}

@_spi(Internal) public extension SheetType where Self == SheetTypes.DesignColors {
  /// Creates a ``SheetType`` that is used to change the selection colors.
  /// - Parameters:
  ///   - style: The style of the sheet. By default, the ``SheetStyle/default(isFloating:detent:detents:)`` style is
  /// used.
  /// - Returns: The created ``SheetTypes/DesignColors`` sheet type.
  static func designColors(
    style: SheetStyle = .default(),
  ) -> Self {
    Self(style: style)
  }
}

@_spi(Internal) public extension SheetType where Self == SheetTypes.GreetingColors {
  /// Creates a ``SheetType`` that is used to change the color of a given block.
  /// - Parameters:
  ///   - style: The style of the sheet. By default, the ``SheetStyle/only(isFloating:detent:)`` style is used.
  ///   - id: The id of the design block to apply the color.
  ///   - colorPalette: The available colors.
  /// - Returns: The created ``SheetTypes/GreetingColors`` sheet type.
  static func greetingColors(
    style: SheetStyle = .only(detent: .imgly.tiny),
    id: DesignBlockID,
    colorPalette: [NamedColor]? = nil,
  ) -> Self {
    Self(style: style, id: id, colorPalette: colorPalette)
  }
}

@_spi(Internal) public extension SheetType where Self == SheetTypes.GreetingFont {
  /// Creates a ``SheetType`` that is used to change the font of a given block.
  /// - Parameters:
  ///   - style: The style of the sheet. By default, the ``SheetStyle/default(isFloating:detent:detents:)`` style is
  /// used.
  ///   - id: The id of the design block to apply the font.
  ///   - fontFamilies: The available font families.
  /// - Returns: The created ``SheetTypes/GreetingFont`` sheet type.
  static func greetingFont(
    style: SheetStyle = .default(),
    id: DesignBlockID,
    fontFamilies: [String]? = nil,
  ) -> Self {
    Self(style: style, id: id, fontFamilies: fontFamilies)
  }
}

@_spi(Internal) public extension SheetType where Self == SheetTypes.GreetingSize {
  /// Creates a ``SheetType`` that is used to change the font size of a given block.
  /// - Parameters:
  ///   - style: The style of the sheet. By default, the ``SheetStyle/only(isFloating:detent:)`` style is used.
  ///   - id: The id of the design block to apply the font size.
  /// - Returns: The created ``SheetTypes/GreetingSize`` sheet type.
  static func greetingSize(
    style: SheetStyle = .only(detent: .imgly.tiny),
    id: DesignBlockID,
  ) -> Self {
    Self(style: style, id: id)
  }
}
