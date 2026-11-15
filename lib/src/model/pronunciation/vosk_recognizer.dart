import 'package:pontis/src/contract/domain_contract.dart';
import 'speech_recognizer.dart';

/// Offline speech recognizer powered by the Vosk engine.
class VoskRecognizer implements SpeechRecognizer {
  /// File system path to the local Vosk acoustic model directory.
  final String _modelPath;

  /// Creates a [VoskRecognizer] using the model located at [_modelPath].
  VoskRecognizer(this._modelPath);

  @override
  /// Transcribes [audio] using the local Vosk model.
  ///
  /// Throws [ModelInitializationException] if the Vosk model at [_modelPath] fails to load.
  String transcribe(Object audio) {
    _modelPath;
    throw UnimplementedError('Pending implementation.');
  }
}
