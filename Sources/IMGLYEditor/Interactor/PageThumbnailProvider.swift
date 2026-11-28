@_spi(Internal) import IMGLYCoreUI
import IMGLYEngine
import UIKit

/// Serves page-overview thumbnails: callers await an image, renders go through a single
/// LIFO queue so the most recently visible cells populate first, and results land in a
/// memory-pressure-aware cache that survives overview exit/re-entry within the session.
///
/// Invariants:
/// - Every parked continuation is resumed exactly once — on success, failure,
///   cancellation, `shutDown()`, or the engine going away. Every resume path removes
///   the waiter from `thumbnailWaiters` before resuming.
/// - Cancelling a caller withdraws its waiter; when the last waiter for a page leaves,
///   the pending request is dropped and a render in flight is cancelled, bounding the
///   queue by the number of live callers.
/// - A pending request always carries the maximum height of its current waiters, so a
///   parked (taller) waiter always has a tall-enough render on the way, or is resumed
///   by the failure path.
/// - Everything runs on the main actor: no locking, and state only interleaves at
///   suspension points (the render `await` and `Task.yield()`).
@MainActor
final class PageThumbnailProvider {
  /// A rendered thumbnail plus the height and render scale it was requested with, so
  /// undersized cache entries are re-rendered instead of upscaled after layout or display
  /// changes.
  private final class CachedPageThumbnail {
    let image: UIImage
    let height: CGFloat
    let scale: CGFloat

    init(image: UIImage, height: CGFloat, scale: CGFloat) {
      self.image = image
      self.height = height
      self.scale = scale
    }

    func covers(height: CGFloat, scale: CGFloat) -> Bool {
      self.height >= height * 0.9 && self.scale >= PageThumbnailProvider.renderScale(scale)
    }
  }

  /// Caps the render scale at 2x: at overview cell sizes the quality difference on 3x
  /// displays is imperceptible, while the pixel count drops by more than half.
  private nonisolated static func renderScale(_ displayScale: CGFloat) -> CGFloat {
    min(displayScale, 2)
  }

  /// Keyed by page UUID (stable across state rebuilds).
  private let thumbnailCache: NSCache<NSString, CachedPageThumbnail> = {
    let cache = NSCache<NSString, CachedPageThumbnail>()
    cache.totalCostLimit = 64 * 1024 * 1024 // ~64 MB of decoded image data
    return cache
  }()

  /// Bumped on `invalidate()` so that renders which started before the bump are not
  /// written to the cache.
  private var thumbnailCacheEpoch = 0

  private struct ThumbnailRequest {
    let id: DesignBlockID
    let uuid: String
    let height: CGFloat
    let scale: CGFloat
  }

  /// The consumer pops from the end (newest first).
  private var pendingThumbnailRequests: [ThumbnailRequest] = []

  private struct ThumbnailWaiter {
    let token: UUID
    let height: CGFloat
    let continuation: CheckedContinuation<UIImage, any Swift.Error>
  }

  /// Keyed by page UUID. Tokens let one caller cancel without failing the others waiting
  /// on the same page; per-waiter heights let the render target the largest requested size.
  private var thumbnailWaiters: [String: [ThumbnailWaiter]] = [:]

  private var thumbnailConsumerTask: Task<Void, Never>?

  /// The engine render the consumer awaits. Cancelling it ends the thumbnail stream, which
  /// removes the request from the engine queue.
  private var renderInFlight: (uuid: String, task: Task<UIImage, any Swift.Error>)?

  /// Held weakly — the owner controls the engine's lifetime and calls `shutDown()` on
  /// dismissal.
  private weak var engine: Engine?

  deinit {
    thumbnailConsumerTask?.cancel()
  }

  /// Returns the cached thumbnail for the page if it was rendered at (nearly) the
  /// requested height or larger, and at least at the render scale `scale` asks for.
  func cachedThumbnail(_ id: DesignBlockID, height: CGFloat, scale: CGFloat, engine: Engine) -> UIImage? {
    guard let uuid = try? engine.block.getUUID(id),
          let cached = thumbnailCache.object(forKey: uuid as NSString),
          cached.covers(height: height, scale: scale) else {
      return nil
    }
    return cached.image
  }

  /// Returns the thumbnail for the page, rendering it if it isn't cached yet.
  /// Cancelling the calling task (e.g. the cell scrolled out) withdraws the request once
  /// no other caller waits for the page.
  func thumbnail(_ id: DesignBlockID, height: CGFloat, scale: CGFloat, engine: Engine) async throws -> UIImage {
    if let cached = cachedThumbnail(id, height: height, scale: scale, engine: engine) {
      return cached
    }
    self.engine = engine
    let uuid = try engine.block.getUUID(id)
    let token = UUID()
    return try await withTaskCancellationHandler {
      try await withCheckedThrowingContinuation { continuation in
        thumbnailWaiters[uuid, default: []].append(
          ThumbnailWaiter(token: token, height: height, continuation: continuation),
        )
        // Render at the tallest height any current waiter needs — a shorter later request
        // must not shrink the pending render below what an earlier taller caller expects.
        let targetHeight = thumbnailWaiters[uuid]?.map(\.height).max() ?? height
        pendingThumbnailRequests.removeAll { $0.uuid == uuid }
        pendingThumbnailRequests.append(ThumbnailRequest(id: id, uuid: uuid, height: targetHeight, scale: scale))
        ensureThumbnailConsumerRunning()
      }
    } onCancel: {
      Task { @MainActor [weak self] in
        self?.cancelThumbnailWaiter(uuid: uuid, token: token)
      }
    }
  }

  /// Calls `onChange` for each history event of `engine`, after it drops the cache. An event can change page content
  /// without a step to undo, such as a reset after an edit that added no step, or the activation of a saved history.
  /// So every event drops the cache, and `onChange` reads the new content.
  func observeHistory(of engine: Engine, onChange: () -> Void) async {
    for await _ in engine.editor.onHistoryUpdatedWithKind {
      invalidate()
      onChange()
    }
  }

  /// Drops all cached page thumbnails. Renders already in flight are not cached.
  func invalidate() {
    thumbnailCacheEpoch += 1
    thumbnailCache.removeAllObjects()
  }

  /// Tears down the queue on editor dismissal: cancels the consumer and its render in
  /// flight promptly (its iteration binding would otherwise retain this provider and the
  /// engine until a slow render finishes) and fails outstanding awaiters so their view
  /// tasks don't hang.
  func shutDown() {
    thumbnailConsumerTask?.cancel()
    thumbnailConsumerTask = nil
    renderInFlight?.task.cancel()
    renderInFlight = nil
    failAllWaiters()
  }

  private func failAllWaiters() {
    pendingThumbnailRequests.removeAll()
    let waiters = thumbnailWaiters.values.flatMap(\.self)
    thumbnailWaiters.removeAll()
    for waiter in waiters {
      waiter.continuation.resume(throwing: CancellationError())
    }
  }

  private func cancelThumbnailWaiter(uuid: String, token: UUID) {
    guard var waiters = thumbnailWaiters[uuid],
          let index = waiters.firstIndex(where: { $0.token == token }) else {
      return
    }
    let continuation = waiters.remove(at: index).continuation
    // The pending request keeps its (possibly taller) coalesced height; the remaining
    // waiters still accept an image at least as tall as they asked for.
    if waiters.isEmpty {
      thumbnailWaiters[uuid] = nil
      pendingThumbnailRequests.removeAll { $0.uuid == uuid }
      if renderInFlight?.uuid == uuid {
        renderInFlight?.task.cancel()
      }
    } else {
      thumbnailWaiters[uuid] = waiters
    }
    continuation.resume(throwing: CancellationError())
  }

  private func resumeThumbnailWaiters(uuid: String, with result: Result<UIImage, any Swift.Error>) {
    guard let waiters = thumbnailWaiters.removeValue(forKey: uuid) else { return }
    for waiter in waiters {
      waiter.continuation.resume(with: result)
    }
  }

  /// Resumes the waiters whose requested height the delivered render covers (same 90 %
  /// tolerance as the cache hit test). Taller waiters stay parked — their join re-enqueued
  /// a pending request at their height, so a tall-enough render is already on its way.
  private func resumeThumbnailWaiters(uuid: String, covering deliveredHeight: CGFloat, with image: UIImage) {
    guard let waiters = thumbnailWaiters.removeValue(forKey: uuid) else { return }
    let served = waiters.filter { deliveredHeight >= $0.height * 0.9 }
    let kept = waiters.filter { deliveredHeight < $0.height * 0.9 }
    if !kept.isEmpty {
      thumbnailWaiters[uuid] = kept
    }
    for waiter in served {
      waiter.continuation.resume(returning: image)
    }
  }

  private func ensureThumbnailConsumerRunning() {
    guard thumbnailConsumerTask == nil else { return }
    thumbnailConsumerTask = Task { [weak self] in
      while let self, !Task.isCancelled {
        guard let request = pendingThumbnailRequests.popLast() else { break }
        guard let engine else {
          // The engine went away without `shutDown()` — enforce the exactly-once
          // contract locally instead of stranding the popped request's waiters.
          failAllWaiters()
          break
        }
        // A waiter may have registered after this page was already rendered — serve from
        // cache. No suspension since the pop, so the coalesced `request.height` still
        // covers every waiter: resume all, as this path renders nothing that could serve
        // a parked waiter later.
        if let cached = thumbnailCache.object(forKey: request.uuid as NSString),
           cached.covers(height: request.height, scale: request.scale) {
          resumeThumbnailWaiters(uuid: request.uuid, with: .success(cached.image))
          continue
        }
        let epoch = thumbnailCacheEpoch
        let scale = Self.renderScale(request.scale)
        let render = Task {
          try await engine.block.generatePageThumbnail(request.id, height: request.height, scale: scale)
        }
        renderInFlight = (request.uuid, render)
        do {
          let image = try await render.value
          if epoch == thumbnailCacheEpoch {
            let pixelWidth = image.size.width * image.scale
            let pixelHeight = image.size.height * image.scale
            thumbnailCache.setObject(
              CachedPageThumbnail(image: image, height: request.height, scale: scale),
              forKey: request.uuid as NSString,
              cost: Int(pixelWidth * pixelHeight * 4),
            )
            resumeThumbnailWaiters(uuid: request.uuid, covering: request.height, with: image)
          } else if thumbnailWaiters[request.uuid] != nil {
            // The image shows pre-invalidation content — requeue for a fresh render
            // instead of delivering it, unless a fresh request is already pending.
            if !pendingThumbnailRequests.contains(where: { $0.uuid == request.uuid }) {
              pendingThumbnailRequests.append(request)
            }
          }
        } catch {
          // A cancelled render has no waiter to serve: they left, or `shutDown()` failed them.
          if !render.isCancelled {
            resumeThumbnailWaiters(uuid: request.uuid, with: .failure(error))
          }
        }
        clearRenderInFlight(render)
        await Task.yield()
      }
      self?.thumbnailConsumerTask = nil
    }
  }

  /// After `shutDown()` a new consumer may own `renderInFlight`, so this clears it only while
  /// it still holds `render`.
  private func clearRenderInFlight(_ render: Task<UIImage, any Swift.Error>) {
    if renderInFlight?.task == render {
      renderInFlight = nil
    }
  }
}
