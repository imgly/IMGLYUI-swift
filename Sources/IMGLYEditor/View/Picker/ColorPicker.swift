import SwiftUI
@_spi(Internal) import IMGLYCore

extension IMGLY where Wrapped: View {
  @MainActor
  func colorPicker(
    _ title: LocalizedStringResource? = nil,
    isPresented: Binding<Bool>,
    selection: Binding<CGColor>,
    supportsOpacity: Bool = true,
    onEditingChanged: @escaping (Bool) -> Void = { _ in },
  ) -> some View {
    wrapped.background(ColorPickerSheet(title: title, isPresented: isPresented, selection: selection,
                                        supportsOpacity: supportsOpacity, onEditingChanged: onEditingChanged))
  }
}

private struct ColorPickerSheet: UIViewRepresentable {
  var title: LocalizedStringResource?
  @Binding var isPresented: Bool
  @Binding var selection: CGColor
  var supportsOpacity: Bool
  var onEditingChanged: (Bool) -> Void

  func makeCoordinator() -> Coordinator {
    Coordinator(selection: $selection, isPresented: $isPresented, onEditingChanged: onEditingChanged)
  }

  class Coordinator: NSObject, UIColorPickerViewControllerDelegate, UIAdaptivePresentationControllerDelegate {
    var selection: Binding<CGColor>
    var isPresented: Binding<Bool>
    weak var picker: UIColorPickerViewController?
    private var isUpdatingSelection = false
    var onEditingChanged: (Bool) -> Void
    var lastContinuously = false

    init(selection: Binding<CGColor>, isPresented: Binding<Bool>, onEditingChanged: @escaping (Bool) -> Void) {
      self.selection = selection
      self.isPresented = isPresented
      self.onEditingChanged = onEditingChanged
    }

    func updateSelection(_ color: UIColor) {
      guard let picker, picker.selectedColor != color else { return }
      isUpdatingSelection = true
      picker.selectedColor = color
      isUpdatingSelection = false
    }

    func colorPickerViewController(_: UIColorPickerViewController, didSelect color: UIColor, continuously: Bool) {
      guard !isUpdatingSelection else { return }
      // Workaround for `displayP3` color space as the engine does not convert it yet.
      let cgColor = color.cgColor
      if cgColor.colorSpace?.name == CGColorSpace.displayP3, let convertedColor = cgColor.converted(
        to: .init(name: CGColorSpace.sRGB)!,
        intent: .defaultIntent,
        options: nil,
      ) {
        selection.wrappedValue = convertedColor
      } else {
        selection.wrappedValue = cgColor
      }
      if !continuously || continuously != lastContinuously {
        onEditingChanged(continuously)
      }
      lastContinuously = continuously
    }

    func colorPickerViewControllerDidFinish(_: UIColorPickerViewController) {
      isPresented.wrappedValue = false
      picker = nil
    }

    func presentationControllerDidDismiss(_: UIPresentationController) {
      isPresented.wrappedValue = false
      picker = nil
    }
  }

  @MainActor func getTopViewController(from view: UIView) -> UIViewController? {
    guard var top = view.window?.rootViewController else {
      return nil
    }
    while let next = top.presentedViewController {
      top = next
    }
    return top
  }

  func makeUIView(context _: Context) -> UIView {
    let view = UIView()
    view.isHidden = true
    return view
  }

  func updateUIView(_ uiView: UIView, context: Context) {
    let coordinator = context.coordinator
    coordinator.selection = $selection
    coordinator.isPresented = $isPresented
    coordinator.onEditingChanged = onEditingChanged
    guard isPresented else { return }

    let displayedColor = UIColor(cgColor: context.environment.imglyDisplayColor(selection))
    if coordinator.picker != nil {
      coordinator.updateSelection(displayedColor)
      return
    }
    guard let top = getTopViewController(from: uiView) else { return }
    let modal = UIColorPickerViewController()
    modal.selectedColor = displayedColor
    modal.supportsAlpha = supportsOpacity
    modal.title = title.map { String(localized: $0) }
    modal.delegate = coordinator
    modal.modalPresentationStyle = .popover
    modal.popoverPresentationController?.sourceView = uiView
    modal.popoverPresentationController?.sourceRect = uiView.bounds
    modal.presentationController?.delegate = coordinator
    coordinator.picker = modal
    top.present(modal, animated: true)
  }
}
