@_spi(Internal) import IMGLYCoreUI
import SwiftUI

/// The sheet in the trailing column of ``EditorLayout/sideBySide``.
///
/// A system sheet belongs to the window and would cover the canvas too, so the editor draws this one inside the
/// column. It has no dimming, so the canvas stays usable. The detents of the sheet style map to heights in the column,
/// and the grabber drags between them and dismisses.
struct ColumnSheet: View {
  @EnvironmentObject private var interactor: Interactor
  @Environment(\.verticalSizeClass) private var verticalSizeClass

  @State private var dragTranslation: CGFloat = 0
  @State private var isGrabberHidden = false
  @State private var bottomSafeAreaInset: CGFloat = 0
  @AccessibilityFocusState private var isFocused: Bool

  static let accessibilityIdentifier = "ly.img.editor.columnSheet"
  /// In points. The bottom bar in the column rounds its corner to match.
  static let cornerRadius: CGFloat = 20
  /// In seconds, for the slide in and out and for a step between detents.
  static let animationDuration: TimeInterval = 0.25
  // In points. The grabber copies the size and the position of the system sheet's.
  private let grabberSize = CGSize(width: 36, height: 5)
  private let grabberTopPadding: CGFloat = 5
  private let grabberZoneHeight: CGFloat = 20
  /// In points. Below the 10 points of the default, so the sheet follows the finger from the start of a drag.
  private let grabberDragMinimumDistance: CGFloat = 2
  private let shadowOpacity = 0.15
  // In points.
  private let shadowRadius: CGFloat = 8
  private let shadowYOffset: CGFloat = -2

  private var style: SheetStyle {
    interactor.sheet.style
  }

  /// The voiceover sheet cannot be dismissed by a drag, as the system sheet (`SystemSheetPresentation`).
  private var allowsDragToDismiss: Bool {
    !(interactor.sheet.type is SheetTypes.Voiceover)
  }

  private func height(of detent: PresentationDetent, maxHeight: CGFloat) -> CGFloat {
    detent.imgly.columnHeight(verticalSizeClass: verticalSizeClass, maxHeight: maxHeight)
  }

  var body: some View {
    // From below the navigation bar to the bottom edge of the screen, as a system sheet measures its detents.
    GeometryReader { geometry in
      let maxHeight = geometry.size.height
      // A system sheet adds the bottom safe area to its detent, so the content has the detent's height above the
      // home indicator. The sheet here ends at the screen edge, so it adds that inset too.
      let detentHeight = height(of: style.detent, maxHeight: maxHeight)
      let settledHeight = min(maxHeight, detentHeight + bottomSafeAreaInset)
      let currentHeight = min(maxHeight, max(0, settledHeight - dragTranslation))
      // The canvas lifts the bottom panel from the safe area's bottom edge, so the bottom inset is left out.
      let publishedHeight = settledHeight - bottomSafeAreaInset

      Sheet()
        .environment(\.imglyIsColumnSheet, true)
        // One point before a vertical toolbar's safe area, so the sheet's navigation bar does not extend into it.
        .modifier(EndsAtVerticalToolbar())
        .padding(.bottom, bottomSafeAreaInset)
        .frame(maxWidth: .infinity)
        .frame(height: currentHeight, alignment: .top)
        .background(.regularMaterial)
        .clipShape(UnevenRoundedRectangle(topLeadingRadius: Self.cornerRadius, topTrailingRadius: Self.cornerRadius))
        .overlay(alignment: .top) {
          if !isGrabberHidden {
            grabber(detentHeight: detentHeight, maxHeight: maxHeight)
          }
        }
        // The asset library search hides the drag indicator of the system sheet.
        .onPreferenceChange(PresentationDragIndicatorHiddenKey.self) { newValue in
          isGrabberHidden = newValue
        }
        .shadow(color: .black.opacity(shadowOpacity), radius: shadowRadius, y: shadowYOffset)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(.imgly.localized("ly_img_editor_sheet_column_label")))
        .accessibilityIdentifier(Self.accessibilityIdentifier)
        // On the container, so VoiceOver moves to its first element. The grabber sorts last.
        .accessibilityFocused($isFocused)
        .accessibilityAction(.escape) {
          if allowsDragToDismiss {
            interactor.sheet.isPresented = false
          }
        }
        .frame(maxHeight: .infinity, alignment: .bottom)
        .onAppear {
          interactor.presentedSheetHeight = publishedHeight
          // A system sheet takes the VoiceOver focus when it opens, and this sheet has no presentation that does.
          isFocused = true
        }
        .onChange(of: publishedHeight) { newValue in
          interactor.presentedSheetHeight = newValue
        }
    }
    // The sheet reaches into a free trailing safe area, as the timeline beside it does. Beside a vertical toolbar it
    // ends at that safe area, and `EndsAtVerticalToolbar` keeps its navigation bar out of it.
    // Only the container region, so the keyboard still moves the sheet's content.
    .modifier(IgnoresSafeAreaBesideVerticalToolbar(regions: .container, edges: [.bottom, .trailing]))
    // Outside the reader, which ignores the bottom safe area and so reports no inset there.
    .background {
      Color.clear
        .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.bottom } action: { bottomSafeAreaInset = $0 }
        // The inset is the container's alone, otherwise an open keyboard counts as padding below the content.
        .ignoresSafeArea(.keyboard, edges: .bottom)
    }
  }

  private func grabber(detentHeight: CGFloat, maxHeight: CGFloat) -> some View {
    Capsule()
      .fill(.secondary)
      .frame(width: grabberSize.width, height: grabberSize.height)
      .padding(.top, grabberTopPadding)
      .frame(maxWidth: .infinity, minHeight: grabberZoneHeight, alignment: .top)
      .contentShape(Rectangle())
      .gesture(
        DragGesture(minimumDistance: grabberDragMinimumDistance, coordinateSpace: .global)
          .onChanged { value in
            dragTranslation = value.translation.height
          }
          .onEnded { value in
            // From the detent's height and not the sheet's, which also holds the bottom safe area.
            settle(at: detentHeight - value.predictedEndTranslation.height, maxHeight: maxHeight)
          },
      )
      .accessibilityElement()
      .accessibilityLabel(Text(.imgly.localized("ly_img_editor_sheet_column_grabber")))
      // After the content, so VoiceOver reaches the sheet's title first, as in a system sheet.
      .accessibilitySortPriority(-1)
      .accessibilityAdjustableAction { direction in
        step(direction == .increment ? 1 : -1, maxHeight: maxHeight)
      }
  }

  /// Moves to the next larger (`1`) or smaller (`-1`) detent, as the adjustable grabber of the system sheet does.
  private func step(_ offset: Int, maxHeight: CGFloat) {
    let detents = style.detents.sorted { height(of: $0, maxHeight: maxHeight) < height(of: $1, maxHeight: maxHeight) }
    guard let index = detents.firstIndex(of: style.detent), detents.indices.contains(index + offset) else { return }
    withAnimation(.easeOut(duration: Self.animationDuration)) {
      interactor.sheet.style.detent = detents[index + offset]
    }
  }

  /// Moves to the detent nearest to `height`, or dismisses below half of the smallest detent.
  private func settle(at height: CGFloat, maxHeight: CGFloat) {
    let detents = style.detents.map { (detent: $0, height: self.height(of: $0, maxHeight: maxHeight)) }
    guard let smallest = detents.map(\.height).min() else { return }
    if allowsDragToDismiss, height < smallest / 2 {
      dragTranslation = 0
      interactor.sheet.isPresented = false
      return
    }
    let nearest = detents.min { abs($0.height - height) < abs($1.height - height) }
    withAnimation(.easeOut(duration: Self.animationDuration)) {
      dragTranslation = 0
      if let nearest {
        interactor.sheet.style.detent = nearest.detent
      }
    }
  }
}
