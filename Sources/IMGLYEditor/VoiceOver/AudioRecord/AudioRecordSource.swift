/// The microphone that the voiceover recorder records from, and its permission check. `AudioRecordManager` drives the
/// device's hardware. A simulator records whatever input its host has, and the permission check shows a system alert,
/// so a test sets stand-ins for both.
@MainActor
enum AudioRecordSource {
  /// Makes the manager that each new recorder records from.
  static var makeManager: @MainActor () -> any AudioRecordManagerProvider = { AudioRecordManager() }
  /// Checks the permission before each take, and asks for it when the user has not decided yet.
  static var checkPermission: @MainActor () async -> AudioRecordPermission =
    AudioRecordPermissionsManager.checkAudioRecordingPermission
}
