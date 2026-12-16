import Foundation
import IMGLYEngine
import UniformTypeIdentifiers

/// The image types the editor handles without a registered codec. HEIC is a registered codec, which IMGLYEngine builds
/// in on Apple (ImageIO), so it comes from the registered codecs like the formats of the traits.
private let builtInImageContentTypes: [UTType] = [.jpeg, .png, .gif, .webP, .bmp, .svg]

/// The file types of an image upload: what the engine decodes itself plus the formats of the registered codecs.
/// A format whose decode trait is not enabled has no codec, so it is not in the list.
///
/// A picked file's type comes from its extension. For a format the system does not know, such as QOI, or knows under
/// another MIME type, such as EXR, `UTType(mimeType:)` makes a different dynamic type than the extension does, so the
/// extensions are listed too.
func imageUploadContentTypes(registeredCodecs: [ImageCodecDescriptor]) -> [UTType] {
  let registered = registeredCodecs.flatMap { codec in
    codec.extensions.compactMap { UTType(filenameExtension: $0) } + codec.mimeTypes.compactMap { UTType(mimeType: $0) }
  }
  return registered.reduce(into: builtInImageContentTypes) { types, type in
    if !types.contains(type) {
      types.append(type)
    }
  }
}
