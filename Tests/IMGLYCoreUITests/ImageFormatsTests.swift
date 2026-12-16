@testable import IMGLYCoreUI
import IMGLYEngine
import UniformTypeIdentifiers
import XCTest

final class ImageFormatsTests: XCTestCase {
  private func codec(_ mimeType: String, _ extensions: [String]) -> ImageCodecDescriptor {
    ImageCodecDescriptor(id: "imgly.\(extensions[0])", version: "1.0.0", mimeTypes: [mimeType], extensions: extensions,
                         magic: [], formats: [.rgba8])
  }

  /// The type the picker gives a file of that extension.
  private func pickedType(_ fileExtension: String) throws -> UTType {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("picked-\(UUID()).\(fileExtension)")
    try Data([0]).write(to: url)
    defer { try? FileManager.default.removeItem(at: url) }
    return try XCTUnwrap(url.resourceValues(forKeys: [.contentTypeKey]).contentType)
  }

  func testUploaderAllowsTiffWhenTheTiffCodecIsRegistered() {
    XCTAssertTrue(imageUploadContentTypes(registeredCodecs: [codec("image/tiff", ["tif", "tiff"])]).contains(.tiff))
  }

  func testUploaderDoesNotAllowTiffWhenOnlyQoiIsRegistered() {
    let types = imageUploadContentTypes(registeredCodecs: [codec("image/qoi", ["qoi"])])
    XCTAssertFalse(types.contains(.tiff))
    XCTAssertTrue(types.contains(.png))
  }

  func testUploaderAllowsHeicOnlyWhenTheHeicCodecIsRegistered() {
    XCTAssertFalse(imageUploadContentTypes(registeredCodecs: []).contains(.heic))
    XCTAssertTrue(imageUploadContentTypes(registeredCodecs: [codec("image/heic", ["heic", "heif"])]).contains(.heic))
  }

  // The system knows no QOI type and knows EXR, TGA and Radiance under other MIME types, so only the extension
  // gives the type of a picked file.
  func testUploaderAllowsWhatThePickerReportsForFormatsTheSystemKnowsByAnotherType() throws {
    let codecs = [
      codec("image/qoi", ["qoi"]),
      codec("image/x-exr", ["exr"]),
      codec("image/x-tga", ["tga"]),
      codec("image/vnd.radiance", ["hdr"]),
    ]
    let types = imageUploadContentTypes(registeredCodecs: codecs)
    for fileExtension in ["qoi", "exr", "tga", "hdr"] {
      XCTAssertTrue(try types.contains(pickedType(fileExtension)), fileExtension)
    }
  }
}
