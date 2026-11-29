import 'speech_recognizer.dart';

/// Asynchronous transcription seam used by the recording path (ruling PR14b).
///
/// Lets slow on-device engines transcribe a full recording without blocking
/// the UI. Throws `ModelInitializationException` if the engine is not ready.
abstract interface class SpeechTranscriber {
  /// Transcribes the recorded [audio] payload to text.
  Future<String> transcribeAsync(Object audio);
}

/// Adapts a synchronous [SpeechRecognizer] to [SpeechTranscriber] (PR14b).
class SyncRecognizerTranscriber implements SpeechTranscriber {
  /// Wrapped synchronous recognizer.
  final SpeechRecognizer _recognizer;

  /// Creates a [SyncRecognizerTranscriber] over [_recognizer].
  SyncRecognizerTranscriber(this._recognizer);

  @override
  Future<String> transcribeAsync(Object audio) {
    _recognizer;
    throw UnimplementedError('Pending implementation (C3-1 skeleton).');
  }
}
