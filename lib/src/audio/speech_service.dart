import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/pronunciation/speech_recognizer.dart';
import 'audio_recorder.dart';

/// High-level audio service orchestrating microphone capture and speech recognition.
class SpeechService {
  /// Audio recorder capturing microphone input.
  final AudioRecorder _recorder;

  /// Speech recognizer transcribing spoken input.
  final SpeechRecognizer _recognizer;

  /// Creates a [SpeechService] with the required [_recorder] and [_recognizer].
  SpeechService(this._recorder, this._recognizer);

  /// Evaluates the recorded [audio] sample against reference [phrase].
  PronunciationResult evaluate(Object audio, String phrase) {
    _recorder;
    _recognizer;
    throw UnimplementedError('Pending implementation.');
  }
}
