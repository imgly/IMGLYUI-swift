import Foundation
@_spi(Internal) import IMGLYCore
@_spi(Internal) import IMGLYCoreUI
import IMGLYEngine
import os

struct AlertState: BatchMutable, Equatable {
  static let logSubsystem = "ly.img.editor"
  static let logCategory = "ErrorAlert"
  private static let logger = Logger(subsystem: logSubsystem, category: logCategory)

  var isPresented: Bool
  var details: Details?
  /// The `localizedDescription` of the shown error. The message can be empty, so the show-once check compares this.
  private(set) var errorKey: String?

  struct Details: Equatable {
    let title: String
    let message: String
    let shouldDismiss: Bool
    let dismissTitle: String
    var dismissCallback: (() -> Void)?
    let confirmTitle: String?
    var confirmCallback: (() -> Void)?

    init(
      title: String,
      message: String,
      shouldDismiss: Bool,
      dismissTitle: String = String(localized: .imgly.localized("ly_img_editor_dialog_error_generic_button_dismiss")),
      dismissCallback: (() -> Void)? = nil,
      confirmTitle: String? = nil,
      confirmCallback: (() -> Void)? = nil,
    ) {
      self.title = title
      self.message = message
      self.shouldDismiss = shouldDismiss
      self.dismissTitle = dismissTitle
      self.dismissCallback = dismissCallback
      self.confirmTitle = confirmTitle
      self.confirmCallback = confirmCallback
    }

    static func == (lhs: Details, rhs: Details) -> Bool {
      lhs.title == rhs.title &&
        lhs.message == rhs.message &&
        lhs.shouldDismiss == rhs.shouldDismiss &&
        lhs.dismissTitle == rhs.dismissTitle &&
        lhs.confirmTitle == rhs.confirmTitle
    }
  }

  /// Hide alert.
  init() {
    isPresented = false
  }

  /// Show alert for `error` and `dismiss` parent after dismissing the alert.
  init(_ error: Swift.Error, dismiss: Bool, onDismiss: @escaping (() -> Void) = {}) {
    isPresented = true
    errorKey = error.localizedDescription
    details = Details(
      title: String(localized: .imgly.localized("ly_img_editor_dialog_error_generic_title")),
      message: Self.message(for: error),
      shouldDismiss: dismiss,
      dismissCallback: onDismiss,
    )
  }

  /// The resolved copy of an engine error, the text of an ``EditorError``, or no text for any other error, so an end
  /// user never sees developer text such as a Foundation or service message. The hidden text goes to the log.
  private static func message(for error: Swift.Error) -> String {
    if let engineError = EngineError(error) {
      return engineError.displayMessage
    }
    if let editorError = error as? EditorError {
      return editorError.errorDescription ?? ""
    }
    let typeName = String(reflecting: type(of: error))
    let text = "\(error.localizedDescription) (\(String(reflecting: error)))"
    logger.error("The error alert hides the text of \(typeName, privacy: .public): \(text)")
    return ""
  }

  /// Show alert for `message` and `dismiss` parent after dismissing the alert.
  init(_ title: String, message: String, dismiss: Bool) {
    isPresented = true
    details = Details(title: title, message: message, shouldDismiss: dismiss)
  }

  /// Show alert for `message` with custom dismiss title.
  init(_ title: String,
       message: String,
       dismiss: Bool,
       dismissTitle: String,
       dismissCallback: (() -> Void)? = nil) {
    isPresented = true
    details = Details(title: title,
                      message: message,
                      shouldDismiss: dismiss,
                      dismissTitle: dismissTitle,
                      dismissCallback: dismissCallback)
  }

  /// Show alert for `message` with custom titles and callback
  init(_ title: String,
       message: String,
       dismiss: Bool,
       dismissTitle: String = String(localized: .imgly.localized("ly_img_editor_button_cancel")),
       dismissCallback: @escaping (() -> Void) = {},
       confirmTitle: String,
       confirmCallback: @escaping (() -> Void)) {
    isPresented = true
    details = Details(title: title,
                      message: message,
                      shouldDismiss: dismiss,
                      dismissTitle: dismissTitle,
                      dismissCallback: dismissCallback,
                      confirmTitle: confirmTitle,
                      confirmCallback: confirmCallback)
  }
}
