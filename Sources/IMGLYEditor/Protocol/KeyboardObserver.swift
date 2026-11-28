import Combine
import UIKit

@MainActor
protocol KeyboardObserver {
  var keyboardPublisher: AnyPublisher<Bool, Never> { get }
  var keyboardHeightPublisher: AnyPublisher<CGFloat, Never> { get }
}

extension KeyboardObserver {
  var keyboardPublisher: AnyPublisher<Bool, Never> {
    Publishers.Merge(
      NotificationCenter.default
        .publisher(for: UIResponder.keyboardWillShowNotification)
        .map { _ in true },

      NotificationCenter.default
        .publisher(for: UIResponder.keyboardWillHideNotification)
        .map { _ in false },
    )
    .eraseToAnyPublisher()
  }

  /// How much of the screen the keyboard is about to cover. UIKit reports the frame it animates to, so this is
  /// the final height rather than the height right now.
  var keyboardHeightPublisher: AnyPublisher<CGFloat, Never> {
    Publishers.Merge(
      NotificationCenter.default
        .publisher(for: UIResponder.keyboardWillShowNotification)
        .map { ($0.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect)?.height ?? 0 },

      NotificationCenter.default
        .publisher(for: UIResponder.keyboardWillHideNotification)
        .map { _ in 0 },
    )
    .eraseToAnyPublisher()
  }
}
