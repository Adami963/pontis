import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'azure_pronunciation_assessor.dart';
import 'speech_recognizer.dart';

/// MVC Model managing audio recording and speech evaluation sessions.
class SpeechEvaluationModel extends AbstractModel {
  /// The pronunciation exercise currently loaded for evaluation.
  PronunciationExercise? _currentExercise;

  /// Speech recognition engine used for on-device speech-to-text.
  final SpeechRecognizer _speechRecognizer;

  /// Remote pronunciation assessment service proxying through Supabase Edge Functions.
  final AzurePronunciationAssessor _azureAssessor;

  /// Indicates whether microphone audio capture is currently active.
  bool _isRecording = false;

  /// The most recent pronunciation assessment result obtained.
  PronunciationResult? _lastResult;

  /// Creates a [SpeechEvaluationModel] with the required [_speechRecognizer] and [_azureAssessor].
  SpeechEvaluationModel(this._speechRecognizer, this._azureAssessor);

  /// Loads [exercise] into the active evaluation session.
  void loadExercise(PronunciationExercise exercise) {
    _currentExercise = exercise;
    throw UnimplementedError('Pending implementation.');
  }

  /// Starts recording microphone audio.
  ///
  /// Throws [AudioHardwareException] if microphone access fails or permission is denied.
  void startRecording() {
    _isRecording = true;
    throw UnimplementedError('Pending implementation.');
  }

  /// Stops the ongoing recording.
  void stopRecording() {
    _isRecording = false;
    throw UnimplementedError('Pending implementation.');
  }

  /// Evaluates recorded [audio] against the active exercise.
  ///
  /// Throws [ModelInitializationException] if the speech recognizer is not ready.
  PronunciationResult evaluateSpeech(Object audio) {
    _speechRecognizer;
    _azureAssessor;
    _currentExercise;
    _lastResult = null;
    throw UnimplementedError('Pending implementation.');
  }

  /// Returns whether an audio recording is currently active.
  bool isRecording() {
    _isRecording;
    throw UnimplementedError('Pending implementation.');
  }

  /// Returns the most recent [PronunciationResult], if any.
  PronunciationResult? getLastResult() {
    _lastResult;
    throw UnimplementedError('Pending implementation.');
  }
}
