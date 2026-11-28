import Foundation
import IMGLYEngine

@_spi(Internal) public enum LayoutAxis: String, MappedEnum {
  case vertical = "Vertical"
  case horizontal = "Horizontal"
  case depth = "Depth"
}

extension LayoutAxis {
  var sceneAutoLayoutDirection: SceneAutoLayoutDirection {
    switch self {
    case .vertical: .vertical
    case .horizontal: .horizontal
    case .depth: .depth
    }
  }
}
