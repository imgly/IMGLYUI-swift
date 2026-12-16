import SwiftUI

/// A group of hierarchical asset library content. It is used within an ``AssetLibraryBuilder`` context.
public struct AssetLibraryGroup<Preview: View>: AssetLibraryContent, View {
  public var id: Int {
    var hasher = Hasher()
    hasher.combine(title?.key)
    hasher.combine(title?.table)
    for component in components {
      hasher.combine(component.id)
    }
    return hasher.finalize()
  }

  public var sources: [AssetLoader.SourceData] {
    components.flatMap(\.sources)
  }

  public var view: AnyView {
    AnyView(erasing: body)
  }

  private let title: LocalizedStringResource?
  private let excludedPreviewSources: Set<String>
  let components: [AssetLibraryContent]
  @ViewBuilder private let preview: () -> Preview

  init(components: [AssetLibraryContent],
       @ViewBuilder preview: @MainActor @escaping () -> Preview = { EmptyView() }) {
    self.components = components
    self.preview = preview
    title = nil
    excludedPreviewSources = []
  }

  /// Creates a group of asset library `content`. It is displayed as a section with a `title` and a `preview`.
  /// - Parameters:
  ///   - title: The displayed name of the group.
  ///   - excludedPreviewSources: Asset source IDs whose assets should not be displayed in the `preview`.
  ///   - content: The asset library content.
  ///   - preview: The preview view of the group.
  public init(_ title: LocalizedStringResource, excludedPreviewSources: Set<String> = [],
              @AssetLibraryBuilder content: () -> AssetLibraryContent,
              @ViewBuilder preview: @MainActor @escaping () -> Preview = { AssetPreview.imageOrVideo }) {
    let content = content()
    self.title = title
    self.excludedPreviewSources = excludedPreviewSources
    if let content = content as? AssetLibraryGroup<EmptyView> {
      components = content.components
    } else {
      components = [content]
    }
    self.preview = preview
  }

  private var scrollView: some View {
    AssetLibraryScrollView {
      ForEach(components, id: \.id) {
        $0.view
      }
      .padding(.bottom, 16)
    }
  }

  public var body: some View {
    if let title {
      AssetLibrarySectionView(title) {
        scrollView
      } preview: {
        if sources.contains(where: { AssetLibrarySection.textDesignSourceIDs.contains($0.id) }) {
          RegisteredAssetSources(sources: sources) { visible in
            preview().imgly.assetLibrary(sources: visible).imgly.assetGrid(excludedSources: excludedPreviewSources)
          }
        } else {
          preview()
            .imgly.assetLibrary(sources: sources)
            .imgly.assetGrid(excludedSources: excludedPreviewSources)
        }
      }
    } else {
      scrollView
    }
  }

  public func debugPrint(_ level: Int) {
    print(String(repeating: "  ", count: level) + "Group", components.count, title ?? "", id)
    for component in components {
      component.debugPrint(level + 1)
    }
  }
}

struct AssetLibraryGroup_Previews: PreviewProvider {
  static var previews: some View {
    defaultAssetLibraryPreviews
  }
}
