import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'audio_capture.dart';
import 'azure_pronunciation_assessor.dart';
import 'speech_recognizer.dart';
import 'speech_session_state.dart';
import 'speech_transcriber.dart';

/// MVC Model managing audio recording and speech evaluation sessions.
///
/// Phase 6 Component 3 (C3-1 skeleton): evaluation is local-only (PR1); the
/// remote assessor stays injected but is never called. Recording goes through
/// the injected [AudioCapture] and [SpeechTranscriber] seams (PR2, PR14).
/// Members marked C3-1 are pending implementation (12m).
class SpeechEvaluationModel extends AbstractModel {
  static const double _passThreshold = 0.80;

  /// The pronunciation exercise currently loaded for evaluation.
  PronunciationExercise? _currentExercise;

  /// Speech recognition engine used for on-device speech-to-text.
  final SpeechRecognizer _speechRecognizer;

  /// Remote pronunciation assessment service proxying through Supabase Edge Functions.
  // ignore: unused_field
  final AzurePronunciationAssessor _azureAssessor;

  /// Microphone capture seam (PR2); null when no recorder is wired.
  final AudioCapture? _capture;

  /// Asynchronous transcription seam used by the recording path (PR14b).
  final SpeechTranscriber _transcriber;

  /// Indicates whether microphone audio capture is currently active.
  bool _isRecording = false;

  /// The most recent pronunciation assessment result obtained.
  PronunciationResult? _lastResult;

  /// Creates a [SpeechEvaluationModel] with the required [_speechRecognizer]
  /// and [_azureAssessor], an optional [capture] seam, and an optional
  /// [transcriber] (defaults to a [SyncRecognizerTranscriber] over the
  /// recognizer).
  SpeechEvaluationModel(
    this._speechRecognizer,
    this._azureAssessor, {
    AudioCapture? capture,
    SpeechTranscriber? transcriber,
  })  : _capture = capture,
        _transcriber =
            transcriber ?? SyncRecognizerTranscriber(_speechRecognizer);

  /// Loads [exercise] into the active evaluation session.
  ///
  /// Clears the previous evaluation result.
  void loadExercise(PronunciationExercise exercise) {
    _currentExercise = exercise;
    _lastResult = null;
  }

  /// Loads [phrases] as the active phrase set (PR4). C3-1 stub.
  void loadPhraseSet(List<PronunciationExercise> phrases) {
    throw UnimplementedError('Pending implementation (C3-1 skeleton).');
  }

  /// Starts microphone capture through the injected [AudioCapture] (PR2).
  /// Failures are recorded in the model state (PR9). C3-1 stub.
  Future<void> startRecording() {
    _isRecording = true;
    _capture;
    throw UnimplementedError('Pending implementation (C3-1 skeleton).');
  }

  /// Stops capture, transcribes through the [SpeechTranscriber], and scores
  /// the attempt (PR2, PR14d). C3-1 stub.
  Future<void> stopRecording() {
    _isRecording = false;
    _transcriber;
    throw UnimplementedError('Pending implementation (C3-1 skeleton).');
  }

  /// Advances to the next phrase after the current one passed (PR4). C3-1 stub.
  void nextPhrase() {
    throw UnimplementedError('Pending implementation (C3-1 skeleton).');
  }

  /// Marks the current phrase skipped and advances (PR4, PMFF-2). C3-1 stub.
  void skipPhrase() {
    throw UnimplementedError('Pending implementation (C3-1 skeleton).');
  }

  /// Evaluates recorded [audio] against the active exercise.
  ///
  /// Audio is transcribed locally by the injected recognizer. Both the
  /// transcription and the reference phrase are trimmed and lowercased before
  /// comparison. The score is computed as `(maxLen - editDistance) / maxLen`
  /// on a 0.0 to 1.0 scale. Evaluation passed is true when score >= 0.80.
  /// The remote assessor is not used. Behavior for empty strings is not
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

  /// Returns the recording lifecycle status (PR9). C3-1 stub.
  SpeechSessionStatus getStatus() {
    throw UnimplementedError('Pending implementation (C3-1 skeleton).');
  }

  /// Returns the last engine-neutral failure kind, if any (PR9). C3-1 stub.
  SpeechFailure? getLastFailure() {
    throw UnimplementedError('Pending implementation (C3-1 skeleton).');
  }

  /// Returns the message of the last failure, if any (PMFF-1). C3-1 stub.
  String? getLastFailureMessage() {
    throw UnimplementedError('Pending implementation (C3-1 skeleton).');
  }

  /// Returns the current phrase, or null when nothing is loaded or the set is
  /// complete (PR4). C3-1 stub.
  PronunciationExercise? getExercise() {
    throw UnimplementedError('Pending implementation (C3-1 skeleton).');
  }

  /// Returns the 0-based index of the current phrase (PR4). C3-1 stub.
  int getCurrentIndex() {
    throw UnimplementedError('Pending implementation (C3-1 skeleton).');
  }

  /// Returns the number of phrases in the loaded set (PR4). C3-1 stub.
  int getPhraseCount() {
    throw UnimplementedError('Pending implementation (C3-1 skeleton).');
  }

  /// Returns the number of distinct phrases passed or skipped (PR4, HCR-3).
  /// C3-1 stub.
  int getCompletedCount() {
    throw UnimplementedError('Pending implementation (C3-1 skeleton).');
  }

  /// Returns whether every phrase in the set was passed or skipped (PR4).
  /// C3-1 stub.
  bool isSetComplete() {
    throw UnimplementedError('Pending implementation (C3-1 skeleton).');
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
