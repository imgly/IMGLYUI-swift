import SwiftUI
@_spi(Internal) import IMGLYCore
@_spi(Internal) import IMGLYCoreUI

extension PresentationDetent: IMGLYCompatible {}

public extension IMGLY where Wrapped == PresentationDetent {
  /// A micro presentation detent. Smaller than ``tiny``; matches the height of the editor dock bar.
  /// Use this when a sheet must remain compact so the timeline stays fully visible beneath it.
  static let micro = Wrapped.custom(AdaptiveMicroPresentationDetent.self)
  /// A tiny presentation detent.
  static let tiny = Wrapped.custom(AdaptiveTinyPresentationDetent.self)
  /// A small presentation detent.
  static let small = Wrapped.custom(AdaptiveSmallPresentationDetent.self)
  /// A medium presentation detent.
  static let medium = Wrapped.custom(AdaptiveMediumPresentationDetent.self)
  /// A large presentation detent.
  static let large = Wrapped.custom(AdaptiveLargePresentationDetent.self)

  internal var identifier: UISheetPresentationController.Detent.Identifier? {
    switch wrapped {
    case .imgly.micro: AdaptiveMicroPresentationDetent.identifier
    case .imgly.tiny: AdaptiveTinyPresentationDetent.identifier
    case .imgly.small: AdaptiveSmallPresentationDetent.identifier
    case .imgly.medium: AdaptiveMediumPresentationDetent.identifier
    case .imgly.large: AdaptiveLargePresentationDetent.identifier
    // Identical to UISheetPresentationController.Detent.medium().identifier but without @MainActor constraint.
    case .medium: UISheetPresentationController.Detent.Identifier("com.apple.UIKit.medium")
    // Identical to UISheetPresentationController.Detent.large().identifier but without @MainActor constraint.
    case .large: UISheetPresentationController.Detent.Identifier("com.apple.UIKit.large")
    default:
      nil
    }
  }

  /// The height of the detent in a sheet that the editor draws itself, such as the sheet in the trailing column of
  /// ``EditorLayout/sideBySide``. `maxHeight` is the tallest the sheet can be. A detent the editor cannot read, such
  /// as `.fraction(_:)`, `.height(_:)` or an integrator's custom detent, gets the height of ``medium``.
  internal func columnHeight(verticalSizeClass: UserInterfaceSizeClass?, maxHeight: CGFloat) -> CGFloat {
    let height: CGFloat = switch wrapped {
    case .imgly.micro: AdaptiveMicroPresentationDetent.height(verticalSizeClass: verticalSizeClass)
    case .imgly.tiny: AdaptiveTinyPresentationDetent.height(verticalSizeClass: verticalSizeClass)
    case .imgly.small: AdaptiveSmallPresentationDetent.height(verticalSizeClass: verticalSizeClass)
    case .imgly.large, .large: maxHeight
    case .medium: maxHeight / 2
    default: AdaptiveMediumPresentationDetent.height(verticalSizeClass: verticalSizeClass)
    }
    return min(height, maxHeight)
  }
}

extension CustomPresentationDetent {
  static var identifier: UISheetPresentationController.Detent.Identifier {
    let typeName = String(describing: Self.self)
    return .init("Custom:" + typeName)
  }
}

private struct AdaptiveMicroPresentationDetent: CustomPresentationDetent {
  static func height(in context: Context) -> CGFloat? {
    height(verticalSizeClass: context.verticalSizeClass)
  }

  static func height(verticalSizeClass: UserInterfaceSizeClass?) -> CGFloat {
    verticalSizeClass == .compact ? 88 : 98
  }
}

// The compact heights must stay strictly increasing (micro 88 < tiny 190 < small 260 < medium 300),
// otherwise multi-detent sheets collapse to one height and drag-to-resize does nothing. Each level holds
// its tallest single-detent content: tiny the effect strip with its labels, small Add Captions.
private struct AdaptiveTinyPresentationDetent: CustomPresentationDetent {
  static func height(in context: Context) -> CGFloat? {
    height(verticalSizeClass: context.verticalSizeClass)
  }

  static func height(verticalSizeClass: UserInterfaceSizeClass?) -> CGFloat {
    // The iOS 26 design floats the title bar over the strip, which then needs 190 in every size class.
    // The legacy design fits in 160 in portrait; landscape insets the content below the bar as well.
    if verticalSizeClass == .compact || !DesignSystem.usesLegacyDesign {
      return 190
    }
    return 160
  }
}

private struct AdaptiveSmallPresentationDetent: CustomPresentationDetent {
  static func height(in context: Context) -> CGFloat? {
    height(verticalSizeClass: context.verticalSizeClass)
  }

  static func height(verticalSizeClass: UserInterfaceSizeClass?) -> CGFloat {
    if verticalSizeClass == .compact {
      260
    } else {
      280
    }
  }
}

private struct AdaptiveMediumPresentationDetent: CustomPresentationDetent {
  static func height(in context: Context) -> CGFloat? {
    height(verticalSizeClass: context.verticalSizeClass)
  }

  static func height(verticalSizeClass: UserInterfaceSizeClass?) -> CGFloat {
    if verticalSizeClass == .compact {
      300
    } else {
      340
    }
  }
}

private struct AdaptiveLargePresentationDetent: CustomPresentationDetent {
  static func height(in context: Context) -> CGFloat? {
    // Underlying content should not slide to the background.
    if #available(iOS 17.0, *) {
      context.maxDetentValue * 0.99960
    } else {
      context.maxDetentValue * 0.99977
    }
  }
}
