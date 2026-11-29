import 'speech_recognizer.dart';

/// Asynchronous transcription seam used by the recording path (rulings PR14b, PM11).
///
/// Lets slow on-device engines transcribe a full recording without blocking
/// the UI.
abstract interface class SpeechTranscriber {
  /// Transcribes the recorded [audio] payload to text.
  ///
  /// Throws [ModelInitializationException] if the engine is not ready.
  Future<String> transcribeAsync(Object audio);
}

/// Adapts a synchronous [SpeechRecognizer] to [SpeechTranscriber] (PR14b, PM11).
class SyncRecognizerTranscriber implements SpeechTranscriber {
  /// Wrapped synchronous recognizer.
  final SpeechRecognizer _recognizer;

  /// Creates a [SyncRecognizerTranscriber] over [_recognizer].
  SyncRecognizerTranscriber(this._recognizer);

  /// Delegates to the wrapped recognizer inside `Future<String>.sync` so
  /// synchronous errors become a failed [Future] (PM11).
  ///
  /// Throws [ModelInitializationException] asynchronously via the returned
  /// [Future] if the recognizer is not ready.
  @override
  Future<String> transcribeAsync(Object audio) {
    return Future<String>.sync(() => _recognizer.transcribe(audio));
  }
}
