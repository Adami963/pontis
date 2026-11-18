import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'azure_pronunciation_assessor.dart';
import 'speech_recognizer.dart';

/// MVC Model managing audio recording and speech evaluation sessions.
///
/// Open contract issues: (1) the SRS requires local-only evaluation, so the
/// Azure assessor is currently unused; (2) startRecording, stopRecording, and
/// isRecording are intentionally unimplemented until a microphone abstraction
/// exists; (3) feedback text is a placeholder. Resolve before the controller
/// layer is built.
class SpeechEvaluationModel extends AbstractModel {
  static const double _passThreshold = 0.80;

  /// The pronunciation exercise currently loaded for evaluation.
  PronunciationExercise? _currentExercise;

  /// Speech recognition engine used for on-device speech-to-text.
  final SpeechRecognizer _speechRecognizer;

  /// Remote pronunciation assessment service proxying through Supabase Edge Functions.
  // ignore: unused_field
  final AzurePronunciationAssessor _azureAssessor;

  /// Indicates whether microphone audio capture is currently active.
  bool _isRecording = false;

  /// The most recent pronunciation assessment result obtained.
  PronunciationResult? _lastResult;

  /// Creates a [SpeechEvaluationModel] with the required [_speechRecognizer] and [_azureAssessor].
  SpeechEvaluationModel(this._speechRecognizer, this._azureAssessor);

  /// Loads [exercise] into the active evaluation session.
  ///
  /// Clears the previous evaluation result.
  void loadExercise(PronunciationExercise exercise) {
    _currentExercise = exercise;
    _lastResult = null;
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
  /// Audio is transcribed locally by the injected recognizer. Both the
  /// transcription and the reference phrase are trimmed and lowercased before
  /// comparison. The score is computed as `(maxLen - editDistance) / maxLen`
  /// on a 0.0 to 1.0 scale. Evaluation passed is true when score >= 0.80.
  /// The Azure assessor is not used. Behavior for empty strings is not
  /// specified by the SRS.
  ///
  /// Throws [ModelInitializationException] if the speech recognizer is not ready.
  PronunciationResult evaluateSpeech(Object audio) {
    final exercise = _currentExercise!;
    final transcription = _speechRecognizer.transcribe(audio);
    final normalizedActual = transcription.trim().toLowerCase();
    final normalizedTarget = exercise.phrase.trim().toLowerCase();
    final editDistance = _levenshteinDistance(
      normalizedActual,
      normalizedTarget,
    );
    final maxLen = normalizedActual.length > normalizedTarget.length
        ? normalizedActual.length
        : normalizedTarget.length;
    final score = (maxLen - editDistance) / maxLen;
    final passed = score >= _passThreshold;
    final result = PronunciationResult(
      score: score,
      recognizedText: transcription,
      feedback: passed ? 'Pass' : 'Fail',
      passed: passed,
    );
    _lastResult = result;
    return result;
  }

  /// Returns whether an audio recording is currently active.
  bool isRecording() {
    _isRecording;
    throw UnimplementedError('Pending implementation.');
  }

  /// Returns the most recent [PronunciationResult], if any.
  ///
  /// Returns the same instance last returned by [evaluateSpeech].
  PronunciationResult? getLastResult() {
    return _lastResult;
  }

  static int _levenshteinDistance(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    List<int> v0 = List<int>.generate(b.length + 1, (i) => i);
    List<int> v1 = List<int>.filled(b.length + 1, 0);

    for (int i = 0; i < a.length; i++) {
      v1[0] = i + 1;

      for (int j = 0; j < b.length; j++) {
        final cost = (a[i] == b[j]) ? 0 : 1;
        final deletion = v0[j + 1] + 1;
        final insertion = v1[j] + 1;
        final substitution = v0[j] + cost;

        int min = deletion < insertion ? deletion : insertion;
        if (substitution < min) {
          min = substitution;
        }
        v1[j + 1] = min;
      }

      for (int j = 0; j <= b.length; j++) {
        v0[j] = v1[j];
      }
    }

    return v0[b.length];
  }
}
