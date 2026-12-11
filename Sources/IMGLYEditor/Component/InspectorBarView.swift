import SwiftUI

struct InspectorBarView: View {
  // Interactor is not used directly (except error alert) but keep it to receive all updates to refresh inspector bar on
  // various conditions.
  @EnvironmentObject private var interactor: Interactor
  @Environment(\.imglyEditorEnvironment) private var editorEnvironment

  let items: InspectorBar.Context.To<[any InspectorBar.Item]>
  let context: InspectorBar.Context

  private var _items: [any InspectorBar.Item] {
    guard context.engine.block.isValid(context.selection.block) else {
      return []
    }
    do {
      var items = try items(context)
      for modifications in editorEnvironment.inspectorBarModifications {
        let modifier = InspectorBar.Modifier()
        try modifications(context, modifier)
        try modifier.apply(to: &items)
      }
      // Several selected blocks keep only the buttons whose sheets edit them all.
      let edited = interactor.editedBlocks
      let blockTypes = try edited.map { try context.engine.block.getType($0) }
      return try items.filter {
        try (edited.isEmpty || SeveralBlocks.isShown($0.id, blockTypes: blockTypes)) && $0.isVisible(context)
      }
    } catch {
      let error = EditorError(
        String(localized: .imgly.localized(
          "ly_img_editor_error_inspector_bar_view_creation \(error.localizedDescription)",
        )),
      )
      interactor.handleErrorWithTask(error)
      return []
    }
  }

  var body: some View {
    let items = _items
    ForEach(items, id: \.id) { item in
      AnyView(item.nonThrowingBody(context))
    }
  }
}
