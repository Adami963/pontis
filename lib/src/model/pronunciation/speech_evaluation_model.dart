import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'audio_capture.dart';
import 'azure_pronunciation_assessor.dart';
import 'speech_recognizer.dart';
import 'speech_session_state.dart';
import 'speech_transcriber.dart';

/// MVC Model managing audio recording and speech evaluation sessions.
///
/// Evaluation is local-only (PR1, PM5, PM10); the remote assessor stays
/// injected but is never called. Recording goes through the injected
/// [AudioCapture] and [SpeechTranscriber] seams (PR2, PR14, PM1-PM11).
class SpeechEvaluationModel extends AbstractModel {
  static const double _passThreshold = 0.80;
  static final RegExp _punctuationPattern = RegExp(r'''[¡!¿?.,;:"'«»]''');
  static final RegExp _whitespacePattern = RegExp(r'\s+');

  /// Speech recognition engine used for on-device speech-to-text.
  final SpeechRecognizer _speechRecognizer;

  /// Remote pronunciation assessment service proxying through Supabase Edge Functions.
  // ignore: unused_field
  final AzurePronunciationAssessor _azureAssessor;

  /// Microphone capture seam (PR2); null when no recorder is wired.
  final AudioCapture? _capture;

  /// Asynchronous transcription seam used by the recording path (PR14b, PM11).
  final SpeechTranscriber _transcriber;

  /// Unmodifiable list of exercises in the loaded phrase set (PM6, PM9).
  List<PronunciationExercise> _phrases = const <PronunciationExercise>[];

  /// 0-based index of the current phrase within [_phrases] (PM7, PM8).
  int _index = 0;

  /// Distinct phrase indices passed or skipped in the active set (PM7, PM8).
  final Set<int> _completed = <int>{};

  /// Current recording and evaluation lifecycle status (PM1, PM3).
  SpeechSessionStatus _status = SpeechSessionStatus.idle;

  /// Most recent engine-neutral failure kind, if any (PM2, PM4).
  SpeechFailure? _failure;

  /// Message from the most recent failure, if any (PM2, PM4).
  String? _failureMessage;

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

  /// Loads [exercise] as a single-phrase active evaluation session (PM6, PM9).
  ///
  /// Clears completion tracking, the previous evaluation result, and any prior
  /// failure state, then emits a `'loadExercise'` event.
  ///
  /// Throws [StateError] if the session status is not [SpeechSessionStatus.idle].
  /// Throws [ArgumentError] if [exercise] has an empty phrase after
  /// normalization.
  void loadExercise(PronunciationExercise exercise) {
    _loadSet(<PronunciationExercise>[exercise], 'loadExercise');
  }

  /// Loads [phrases] as the active phrase set (PR4, PM6, PM9).
  ///
  /// Stores an unmodifiable copy of [phrases], resets index and completion
  /// state, clears any prior result and failure state, and emits a
  /// `'loadPhraseSet'` event.
  ///
  /// Throws [StateError] if the session status is not [SpeechSessionStatus.idle].
  /// Throws [ArgumentError] if [phrases] is empty or contains any phrase that
  /// is empty after normalization.
  void loadPhraseSet(List<PronunciationExercise> phrases) {
    _loadSet(phrases, 'loadPhraseSet');
  }

  /// Validates preconditions synchronously and starts microphone capture
  /// through the injected [AudioCapture] (PR2, PR9, PM3).
  ///
  /// Synchronously transitions to [SpeechSessionStatus.recording], clears any
  /// prior result and failure state, and emits `'startRecording'`. Any
  /// [AudioHardwareException] thrown by [AudioCapture.start] is recorded as
  /// [SpeechFailure.microphone] with `'recordingFailed'` and completes the
  /// returned [Future] normally.
  ///
  /// Throws [StateError] synchronously if no phrases are loaded, the phrase set
  /// is already complete, the session is not idle, or no [AudioCapture] was
  /// injected.
  Future<void> startRecording() {
    if (_phrases.isEmpty) {
      throw StateError('Cannot start recording before loading an exercise.');
    }
    if (isSetComplete()) {
      throw StateError('Cannot start recording after phrase set is complete.');
    }
    if (_status != SpeechSessionStatus.idle) {
      throw StateError('Cannot start recording while session is $_status.');
    }
    final AudioCapture? capture = _capture;
    if (capture == null) {
      throw StateError('Cannot start recording without an AudioCapture.');
    }
    _status = SpeechSessionStatus.recording;
    _lastResult = null;
    _failure = null;
    _failureMessage = null;
    _notify('startRecording');
    return _runStartRecording(capture);
  }

  /// Validates preconditions synchronously, stops capture, transcribes through
  /// [SpeechTranscriber], and scores the attempt (PR2, PR14d, PM3, PM5).
  ///
  /// Synchronously transitions to [SpeechSessionStatus.evaluating] and emits
  /// `'stopRecording'`. Records [AudioHardwareException] as
  /// [SpeechFailure.microphone] and [ModelInitializationException] as
  /// [SpeechFailure.recognizer], returning to [SpeechSessionStatus.idle] with
  /// `'recordingFailed'`. On success, updates the result, marks the target
  /// phrase index completed if passed, returns to [SpeechSessionStatus.idle],
  /// and emits `'evaluateSpeech'`.
  ///
  /// Throws [StateError] synchronously if the session is not currently
  /// [SpeechSessionStatus.recording].
  Future<void> stopRecording() {
    if (_status != SpeechSessionStatus.recording) {
      throw StateError('Cannot stop recording while session is $_status.');
    }
    final AudioCapture capture = _capture!;
    final int targetIndex = _index;
    final PronunciationExercise targetExercise = _phrases[targetIndex];
    _status = SpeechSessionStatus.evaluating;
    _notify('stopRecording');
    return _runStopRecording(capture, targetIndex, targetExercise);
  }

  /// Advances to the next phrase after the current one passed (PR4, PM7, PM8).
  ///
  /// Clears the previous result and failure state, and emits `'nextPhrase'`.
  ///
  /// Throws [StateError] if no phrases are loaded, the session is not idle, the
  /// phrase set is complete, or the current phrase has not passed.
  void nextPhrase() {
    if (_phrases.isEmpty) {
      throw StateError('Cannot advance before loading an exercise.');
    }
    if (_status != SpeechSessionStatus.idle) {
      throw StateError('Cannot advance while session is $_status.');
    }
    if (isSetComplete()) {
      throw StateError('Cannot advance after phrase set is complete.');
    }
    if (!_completed.contains(_index)) {
      throw StateError('Cannot advance before current phrase has passed.');
    }
    _index++;
    _lastResult = null;
    _failure = null;
    _failureMessage = null;
    _notify('nextPhrase');
  }

  /// Marks the current phrase skipped and advances (PR4, PM7, PM8).
  ///
  /// Adds the current phrase index to the completed set without double
  /// counting, clears the previous result and failure state, and emits
  /// `'skipPhrase'`.
  ///
  /// Throws [StateError] if no phrases are loaded, the session is not idle, or
  /// the phrase set is already complete.
  void skipPhrase() {
    if (_phrases.isEmpty) {
      throw StateError('Cannot skip before loading an exercise.');
    }
    if (_status != SpeechSessionStatus.idle) {
      throw StateError('Cannot skip while session is $_status.');
    }
    if (isSetComplete()) {
      throw StateError('Cannot skip after phrase set is complete.');
    }
    _completed.add(_index);
    _index++;
    _lastResult = null;
    _failure = null;
    _failureMessage = null;
    _notify('skipPhrase');
  }

  /// Evaluates recorded [audio] synchronously against the active exercise
  /// (PM5, PM10).
  ///
  /// Audio is transcribed locally by the injected recognizer before any model
  /// state is mutated. Both the transcription and the reference phrase are
  /// normalized (lowercased, stripped of punctuation `¡!¿?.,;:"'«»`,
  /// whitespace-collapsed, and trimmed, preserving accented letters). The score
  /// is `(maxLen - editDistance) / maxLen` on a 0.0 to 1.0 scale, passing when
  /// score >= 0.80. The remote assessor is not used.
  ///
  /// Throws [StateError] if no phrases are loaded, the phrase set is complete,
  /// or the session is not idle.
  /// Throws [ModelInitializationException] if the speech recognizer is not ready.
  PronunciationResult evaluateSpeech(Object audio) {
    if (_phrases.isEmpty) {
      throw StateError('Cannot evaluate before loading an exercise.');
    }
    if (isSetComplete()) {
      throw StateError('Cannot evaluate after phrase set is complete.');
    }
    if (_status != SpeechSessionStatus.idle) {
      throw StateError('Cannot evaluate while session is $_status.');
    }
    final PronunciationExercise exercise = _phrases[_index];
    final String transcription = _speechRecognizer.transcribe(audio);
    final PronunciationResult result = _scoreTranscript(
      transcription,
      exercise,
    );
    _lastResult = result;
    if (result.passed) {
      _completed.add(_index);
    }
    _notify('evaluateSpeech');
    return result;
  }

  /// Returns whether an audio recording is currently active (PM1).
  bool isRecording() => _status == SpeechSessionStatus.recording;

  /// Returns the recording lifecycle status (PR9, PM1).
  SpeechSessionStatus getStatus() => _status;

  /// Returns the last engine-neutral failure kind, if any (PR9, PM2).
  SpeechFailure? getLastFailure() => _failure;

  /// Returns the message of the last failure, if any (PM2).
  String? getLastFailureMessage() => _failureMessage;

  /// Returns the current phrase, or null when nothing is loaded or the set is
  /// complete (PR4, PM8, PM9).
  PronunciationExercise? getExercise() {
    if (_phrases.isEmpty || _index == _phrases.length) {
      return null;
    }
    return _phrases[_index];
  }

  /// Returns the 0-based index of the current phrase, or 0 when nothing is
  /// loaded (PR4, PM8, PM9).
  int getCurrentIndex() => _phrases.isEmpty ? 0 : _index;

  /// Returns the number of phrases in the loaded set, or 0 when nothing is
  /// loaded (PR4, PM9).
  int getPhraseCount() => _phrases.length;

  /// Returns the number of distinct phrases passed or skipped (PR4, PM8, PM9).
  int getCompletedCount() => _completed.length;

  /// Returns whether a set is loaded and every phrase was passed or skipped
  /// (PR4, PM8, PM9).
  bool isSetComplete() => _phrases.isNotEmpty && _index == _phrases.length;

  /// Returns the most recent [PronunciationResult], if any.
  ///
  /// Returns the same instance last returned by [evaluateSpeech] or produced by
  /// the recording evaluation path.
  PronunciationResult? getLastResult() => _lastResult;

  void _loadSet(List<PronunciationExercise> phrases, String eventMessage) {
    if (_status != SpeechSessionStatus.idle) {
      throw StateError('Cannot load phrases while session is $_status.');
    }
    if (phrases.isEmpty) {
      throw ArgumentError.value(
        phrases,
        'phrases',
        'Phrase set must not be empty.',
      );
    }
    for (final PronunciationExercise exercise in phrases) {
      if (_normalize(exercise.phrase).isEmpty) {
        throw ArgumentError.value(
          phrases,
          'phrases',
          'Phrase must not be empty after normalization.',
        );
      }
    }
    _phrases = List<PronunciationExercise>.unmodifiable(phrases);
    _index = 0;
    _completed.clear();
    _lastResult = null;
    _failure = null;
    _failureMessage = null;
    _notify(eventMessage);
  }

  Future<void> _runStartRecording(AudioCapture capture) async {
    try {
      await capture.start();
    } on AudioHardwareException catch (e) {
      _status = SpeechSessionStatus.idle;
      _failure = SpeechFailure.microphone;
      _failureMessage = e.message;
      _notify('recordingFailed');
    } catch (_) {
      _status = SpeechSessionStatus.idle;
      rethrow;
    }
  }

  Future<void> _runStopRecording(
    AudioCapture capture,
    int targetIndex,
    PronunciationExercise targetExercise,
  ) async {
    try {
      final Object audio = await capture.stop();
      final String transcript = await _transcriber.transcribeAsync(audio);
      final PronunciationResult result = _scoreTranscript(
        transcript,
        targetExercise,
      );
      _lastResult = result;
      if (result.passed) {
        _completed.add(targetIndex);
      }
      _status = SpeechSessionStatus.idle;
      _notify('evaluateSpeech');
    } on AudioHardwareException catch (e) {
      _status = SpeechSessionStatus.idle;
      _failure = SpeechFailure.microphone;
      _failureMessage = e.message;
      _notify('recordingFailed');
    } on ModelInitializationException catch (e) {
      _status = SpeechSessionStatus.idle;
      _failure = SpeechFailure.recognizer;
      _failureMessage = e.message;
      _notify('recordingFailed');
    } catch (_) {
      _status = SpeechSessionStatus.idle;
      rethrow;
    }
  }

  void _notify(String message) {
    notifyChanged(ModelEvent(source: this, message: message));
  }

  PronunciationResult _scoreTranscript(
    String rawTranscript,
    PronunciationExercise exercise,
  ) {
    final String normalizedActual = _normalize(rawTranscript);
    final String normalizedTarget = _normalize(exercise.phrase);
    final int editDistance = _levenshteinDistance(
      normalizedActual,
      normalizedTarget,
    );
    final int maxLen = normalizedActual.length > normalizedTarget.length
        ? normalizedActual.length
        : normalizedTarget.length;
    final double score =
        maxLen == 0 ? 0.0 : (maxLen - editDistance) / maxLen;
    final bool passed = score >= _passThreshold;
    return PronunciationResult(
      score: score,
      recognizedText: rawTranscript,
      feedback: passed ? 'Pass' : 'Fail',
      passed: passed,
    );
  }

  static String _normalize(String input) {
    return input
        .toLowerCase()
        .replaceAll(_punctuationPattern, '')
        .replaceAll(_whitespacePattern, ' ')
        .trim();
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
