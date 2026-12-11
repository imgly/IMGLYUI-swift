import Foundation
@_spi(Internal) import IMGLYCore
import IMGLYEngine
import UniformTypeIdentifiers

/// The file types the scene file picker accepts.
enum SceneFileImport {
  /// `.scene` has no system type, so the picker falls back to any data when the extension cannot be resolved.
  static let contentTypes: [UTType] = [UTType(filenameExtension: "scene", conformingTo: .data) ?? .data]
}

extension Interactor {
  func openSceneFileImporter() {
    pause()
    isSceneFileImporterShown = true
  }

  /// Merges the scene file the user picked into the current page at its playback time.
  func mergeSceneFile(_ result: Result<URL, Swift.Error>) {
    Task {
      do {
        let url = try result.get()
        guard let engine, let page = timelineProperties.currentPage else {
          throw Error(errorDescription: "Engine unavailable.")
        }
        // The engine reads the file asynchronously, so the access stays open until the merge ends.
        let isAccessing = url.startAccessingSecurityScopedResource()
        defer {
          if isAccessing {
            url.stopAccessingSecurityScopedResource()
          }
        }
        let time = try engine.block.getPlaybackTime(page)
        try await engine.scene.merge(from: url, time: time)
      } catch {
        handleError(error)
      }
    }
  }
}
