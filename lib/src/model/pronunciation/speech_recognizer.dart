import 'package:pontis/src/contract/domain_contract.dart';

/// Interface defining the contract for on-device speech transcription engines.
abstract interface class SpeechRecognizer {
  /// Transcribes the provided [audio] sample to text.
  ///
  /// Throws [ModelInitializationException] if the speech recognition model is not initialized.
  String transcribe(Object audio);
}
