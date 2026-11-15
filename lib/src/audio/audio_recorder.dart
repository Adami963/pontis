import 'package:pontis/src/contract/domain_contract.dart';

/// Service interfacing with device microphone to capture audio recordings.
class AudioRecorder {
  /// Creates an [AudioRecorder].
  AudioRecorder();

  /// Initiates microphone capture.
  ///
  /// Throws [AudioHardwareException] if microphone capture cannot be started.
  void startRecording() {
    throw UnimplementedError('Pending implementation.');
  }

  /// Stops capture and returns the recorded audio payload.
  Object stopRecording() {
    throw UnimplementedError('Pending implementation.');
  }

  /// Checks whether microphone permission is granted.
  bool hasMicPermission() {
    throw UnimplementedError('Pending implementation.');
  }
}
