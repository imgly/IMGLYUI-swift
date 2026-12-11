@_spi(Internal) import IMGLYEngine
import SwiftUI

extension ResizeOverlay {
  enum EditField {
    case width
    case height
  }

  @MainActor
  class ViewModel: ObservableObject {
    let interactor: Interactor

    @Published private(set) var aspect: CGFloat?
    @Published var dpi: CGFloat
    @Published var pixelScale: CGFloat
    @Published var designUnit: DesignUnit {
      didSet {
        designUnitChanged(from: oldValue, to: designUnit)
      }
    }

    @Published var fontUnit: FontUnit

    /// The width of each page, or `nil` for pages of different widths or a cleared field.
    @Published var width: CGFloat? {
      didSet {
        widthChanged(width)
      }
    }

    /// The height of each page, or `nil` for pages of different heights or a cleared field.
    @Published var height: CGFloat? {
      didSet {
        heightChanged(height)
      }
    }

    /// The size of the pages when the dialog opened, so that a cleared field keeps it on apply. `nil` for a side whose
    /// pages differ, which keep their sizes on apply.
    private(set) var pageWidth: CGFloat?
    private(set) var pageHeight: CGFloat?

    private var editingField: EditField?

    let numberFormatter: NumberFormatter = {
      let formatter = NumberFormatter()
      formatter.locale = Locale.current
      formatter.numberStyle = .decimal
      formatter.minimumFractionDigits = 0
      formatter.maximumFractionDigits = 2
      formatter.usesGroupingSeparator = false
      return formatter
    }()

    let resolutionValues: [CGFloat] = [72, 150, 300, 600, 1200, 2400]
    let pixelScaleValues: [CGFloat] = [0.5, 1, 1.5, 2, 3, 4]

    init(interactor: Interactor, dimensions: PageDimensions) {
      self.interactor = interactor

      _dpi = .init(initialValue: dimensions.dpi)
      _pixelScale = .init(initialValue: dimensions.pixelScale)
      _designUnit = .init(initialValue: dimensions.designUnit)
      _fontUnit = .init(initialValue: dimensions.fontUnit)
      _width = .init(initialValue: dimensions.pageWidth)
      _height = .init(initialValue: dimensions.pageHeight)
      pageWidth = dimensions.pageWidth
      pageHeight = dimensions.pageHeight
    }

    // MARK: - Interaction

    func apply() {
      try? interactor.resizePages(
        width: width ?? pageWidth,
        height: height ?? pageHeight,
        designUnit: designUnit,
        fontUnit: fontUnit,
        dpi: dpi,
        pixelScale: pixelScale,
        aspect: aspect,
      )
    }

    func updateAspect() {
      if aspect != nil {
        aspect = nil
      } else if let width, let height {
        aspect = width / height
      }
    }

    func formatValue(_ value: CGFloat) -> String {
      numberFormatter.string(from: NSNumber(value: Double(value))) ?? ""
    }

    // MARK: - Private

    private func widthChanged(_ newValue: CGFloat?) {
      if let aspect, let newValue {
        guard editingField != .height else { return }
        editingField = .width
        let newHeight = newValue / aspect
        height = newHeight
      }
      editingField = nil
    }

    private func heightChanged(_ newValue: CGFloat?) {
      if let aspect, let newValue {
        guard editingField != .width else { return }
        editingField = .height
        let newWidth = aspect * newValue
        width = newWidth
      }
      editingField = nil
    }

    private func designUnitChanged(from oldValue: DesignUnit, to newValue: DesignUnit) {
      let newWidth = width.map {
        DesignUnit.convert($0, from: oldValue, to: newValue, dpi: dpi, pixelScale: pixelScale)
      }
      let newHeight = height.map {
        DesignUnit.convert($0, from: oldValue, to: newValue, dpi: dpi, pixelScale: pixelScale)
      }
      pageWidth = pageWidth.map {
        DesignUnit.convert($0, from: oldValue, to: newValue, dpi: dpi, pixelScale: pixelScale)
      }
      pageHeight = pageHeight.map {
        DesignUnit.convert($0, from: oldValue, to: newValue, dpi: dpi, pixelScale: pixelScale)
      }
      width = newWidth
      height = newHeight
    }
  }
}
