import 'package:pontis/src/contract/domain_contract.dart';
import 'speech_recognizer.dart';

/// Offline speech recognizer powered by the Whisper engine.
class WhisperRecognizer implements SpeechRecognizer {
  /// File system path to the local Whisper model weights file.
  final String _modelPath;

  /// Creates a [WhisperRecognizer] using the model located at [_modelPath].
  WhisperRecognizer(this._modelPath);

  @override
  /// Transcribes [audio] using the local Whisper model.
  ///
  /// Throws [ModelInitializationException] if the Whisper model at [_modelPath] fails to load.
  String transcribe(Object audio) {
    _modelPath;
    throw UnimplementedError('Pending implementation.');
  }
}
