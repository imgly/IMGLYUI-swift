import Foundation

/// The size of an SVG document: the `width` and `height` of its root element in pixels, else the size of its `viewBox`.
/// `nil` when `data` is no SVG document or has neither.
func svgImageSize(_ data: Data) -> CGSize? {
  let reader = SVGRootReader()
  let parser = XMLParser(data: data)
  parser.delegate = reader
  // Gives the local name, so a prefixed root such as `svg:svg` reads as `svg` too.
  parser.shouldProcessNamespaces = true
  parser.parse()
  return reader.size
}

private final class SVGRootReader: NSObject, XMLParserDelegate {
  var size: CGSize?

  func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI _: String?,
              qualifiedName _: String?, attributes: [String: String] = [:]) {
    parser.abortParsing()
    guard elementName == "svg" else {
      return
    }
    if let width = pixels(attributes["width"]), let height = pixels(attributes["height"]) {
      size = CGSize(width: width, height: height)
    } else if let viewBox = attributes["viewBox"] {
      let values = viewBox.split { $0.isWhitespace || $0 == "," }.compactMap { Double($0) }
      if values.count == 4, values[2] > 0, values[3] > 0 {
        size = CGSize(width: values[2], height: values[3])
      }
    }
  }

  /// A length without a unit or in `px`. Other units, such as `%` or `mm`, give `nil`.
  private func pixels(_ length: String?) -> Double? {
    guard let length else {
      return nil
    }
    let trimmed = length.trimmingCharacters(in: .whitespaces)
    let value = Double(trimmed.hasSuffix("px") ? String(trimmed.dropLast(2)) : trimmed)
    return value.flatMap { $0 > 0 ? $0 : nil }
  }
}
