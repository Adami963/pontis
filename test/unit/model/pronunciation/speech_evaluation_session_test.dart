import 'package:flutter_test/flutter_test.dart';
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/pronunciation/audio_capture.dart';
import 'package:pontis/src/model/pronunciation/azure_pronunciation_assessor.dart';
import 'package:pontis/src/model/pronunciation/speech_evaluation_model.dart';
import 'package:pontis/src/model/pronunciation/speech_recognizer.dart';
import 'package:pontis/src/model/pronunciation/speech_session_state.dart';
import 'package:pontis/src/model/pronunciation/speech_transcriber.dart';

class FakeRecognizer implements SpeechRecognizer {
  FakeRecognizer(this.transcription);
  String transcription;
  Object? error;
  Object? lastAudio;
  int calls = 0;
  @override
  String transcribe(Object audio) {
    calls++;
    lastAudio = audio;
    final Object? e = error;
    if (e != null) throw e;
    return transcription;
  }
}

class FakeTranscriber implements SpeechTranscriber {
  FakeTranscriber(this.transcription);
  String transcription;
  Object? error;
  Object? lastAudio;
  int calls = 0;
  @override
  Future<String> transcribeAsync(Object audio) async {
    calls++;
    lastAudio = audio;
    final Object? e = error;
    if (e != null) throw e;
    return transcription;
  }
}

class FakeCapture implements AudioCapture {
  final Object audio = Object();
  Object? startError;
  Object? stopError;
  int startCalls = 0;
  int stopCalls = 0;
  @override
  Future<void> start() async {
    startCalls++;
    final Object? e = startError;
    if (e != null) throw e;
  }

  @override
  Future<Object> stop() async {
    stopCalls++;
    final Object? e = stopError;
    if (e != null) throw e;
    return audio;
  }
}

class CountingAssessor extends AzurePronunciationAssessor {
  CountingAssessor() : super('https://assessor.invalid');
  int calls = 0;
  @override
  PronunciationResult assess(Object audio, String referenceText) {
    calls++;
    throw StateError('remote assessor must not be called');
  }
}

class SnapshotListener implements ModelListener {
  SnapshotListener(this.model);
  final SpeechEvaluationModel model;
  final List<String> messages = <String>[];
  final List<Object> sources = <Object>[];
  final List<SpeechSessionStatus> statuses = <SpeechSessionStatus>[];
  @override
  void modelChanged(ModelEvent event) {
    messages.add(event.message);
    sources.add(event.source);
    statuses.add(model.getStatus());
  }
}

/// Returns the error thrown SYNCHRONOUSLY by [f], or null. A returned failed
/// Future does not count as a synchronous throw.
Object? syncThrow(Object? Function() f) {
  try {
    final Object? r = f();
    if (r is Future) {
      r.catchError((Object _) => null);
    }
  } catch (e) {
    return e;
  }
  return null;
}

PronunciationExercise ex(String phrase) => PronunciationExercise(
      phrase: phrase,
      referenceAudioUrl: 'https://example.invalid/$phrase.mp3',
    );

void main() {
  // ---------------------------------------------------------------------------
  // SRS-3.2.3.3-ODARC-1 (2 tests)
  // ---------------------------------------------------------------------------
  test(
    'SRS-3.2.3.3-ODARC-1: startRecording transitions synchronously to recording and emits startRecording before capture completes',
    () async {
      final recognizer = FakeRecognizer('hola');
      final assessor = CountingAssessor();
      final capture = FakeCapture();
      final transcriber = FakeTranscriber('hola');
      final model = SpeechEvaluationModel(
        recognizer,
        assessor,
        capture: capture,
        transcriber: transcriber,
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('hola')]);
      final listener = SnapshotListener(model);
      model.addModelListener(listener);

      final Future<void> f = model.startRecording();
      expect(model.getStatus(), SpeechSessionStatus.recording);
      expect(model.isRecording(), isTrue);
      expect(listener.messages, <String>['startRecording']);
      expect(
        listener.statuses,
        <SpeechSessionStatus>[SpeechSessionStatus.recording],
      );
      expect(listener.sources.single, same(model));

      await f;
      expect(capture.startCalls, 1);
      expect(model.getStatus(), SpeechSessionStatus.recording);
      expect(model.isRecording(), isTrue);
    },
  );

  test(
    'SRS-3.2.3.3-ODARC-1: stopRecording transitions synchronously to evaluating and finishes idle with evaluateSpeech event',
    () async {
      final recognizer = FakeRecognizer('hola');
      final assessor = CountingAssessor();
      final capture = FakeCapture();
      final transcriber = FakeTranscriber('hola');
      final model = SpeechEvaluationModel(
        recognizer,
        assessor,
        capture: capture,
        transcriber: transcriber,
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('hola')]);
      final listener = SnapshotListener(model);
      model.addModelListener(listener);

      final Future<void> f = model.startRecording();
      await f;

      final Future<void> g = model.stopRecording();
      expect(model.getStatus(), SpeechSessionStatus.evaluating);
      expect(model.isRecording(), isFalse);
      expect(listener.messages, <String>['startRecording', 'stopRecording']);

      await g;
      expect(model.getStatus(), SpeechSessionStatus.idle);
      expect(model.isRecording(), isFalse);
      expect(model.getLastResult(), isNotNull);
      expect(
        listener.messages,
        <String>['startRecording', 'stopRecording', 'evaluateSpeech'],
      );
      expect(
        listener.statuses,
        <SpeechSessionStatus>[
          SpeechSessionStatus.recording,
          SpeechSessionStatus.evaluating,
          SpeechSessionStatus.idle,
        ],
      );
    },
  );

  // ---------------------------------------------------------------------------
  // SRS-3.2.3.2-SR-3 (2 tests)
  // ---------------------------------------------------------------------------
  test(
    'SRS-3.2.3.2-SR-3: recording path with matching transcript scores 1.0, passed true, and feedback Pass',
    () async {
      final recognizer = FakeRecognizer('');
      final assessor = CountingAssessor();
      final capture = FakeCapture();
      final transcriber = FakeTranscriber('hola');
      final model = SpeechEvaluationModel(
        recognizer,
        assessor,
        capture: capture,
        transcriber: transcriber,
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('hola')]);

      final Future<void> f = model.startRecording();
      await f;
      final Future<void> g = model.stopRecording();
      await g;

      final PronunciationResult? result = model.getLastResult();
      expect(result, isNotNull);
      expect(result!.score, 1.0);
      expect(result.passed, isTrue);
      expect(result.feedback, 'Pass');
    },
  );

  test(
    'SRS-3.2.3.2-SR-3: recording path with mismatched transcript xxxxx for gatos returns passed false and feedback Fail',
    () async {
      final recognizer = FakeRecognizer('');
      final assessor = CountingAssessor();
      final capture = FakeCapture();
      final transcriber = FakeTranscriber('xxxxx');
      final model = SpeechEvaluationModel(
        recognizer,
        assessor,
        capture: capture,
        transcriber: transcriber,
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('gatos')]);

      final Future<void> f = model.startRecording();
      await f;
      final Future<void> g = model.stopRecording();
      await g;

      final PronunciationResult? result = model.getLastResult();
      expect(result, isNotNull);
      expect(result!.passed, isFalse);
      expect(result.feedback, 'Fail');
    },
  );

  // ---------------------------------------------------------------------------
  // SRS-3.2.3.3-LST-1 (3 tests)
  // ---------------------------------------------------------------------------
  test(
    'SRS-3.2.3.3-LST-1: transcriber receives the identical audio returned by capture.stop',
    () async {
      final recognizer = FakeRecognizer('');
      final assessor = CountingAssessor();
      final capture = FakeCapture();
      final transcriber = FakeTranscriber('hola');
      final model = SpeechEvaluationModel(
        recognizer,
        assessor,
        capture: capture,
        transcriber: transcriber,
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('hola')]);

      final Future<void> f = model.startRecording();
      await f;
      final Future<void> g = model.stopRecording();
      await g;

      expect(identical(transcriber.lastAudio, capture.audio), isTrue);
    },
  );

  test(
    'SRS-3.2.3.3-LST-1: model built without transcriber routes capture audio to the injected recognizer',
    () async {
      final recognizer = FakeRecognizer('hola');
      final assessor = CountingAssessor();
      final capture = FakeCapture();
      final model = SpeechEvaluationModel(
        recognizer,
        assessor,
        capture: capture,
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('hola')]);

      final Future<void> f = model.startRecording();
      await f;
      final Future<void> g = model.stopRecording();
      await g;

      expect(recognizer.calls, 1);
      expect(identical(recognizer.lastAudio, capture.audio), isTrue);
      expect(model.getLastResult()?.recognizedText, 'hola');
      expect(model.getLastResult()?.passed, isTrue);
    },
  );

  test(
    'SRS-3.2.3.3-LST-1: remote CountingAssessor is never called during a full recording attempt',
    () async {
      final recognizer = FakeRecognizer('');
      final assessor = CountingAssessor();
      final capture = FakeCapture();
      final transcriber = FakeTranscriber('hola');
      final model = SpeechEvaluationModel(
        recognizer,
        assessor,
        capture: capture,
        transcriber: transcriber,
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('hola')]);

      final Future<void> f = model.startRecording();
      await f;
      final Future<void> g = model.stopRecording();
      await g;

      expect(assessor.calls, 0);
      expect(model.getLastResult(), isNotNull);
    },
  );

  // ---------------------------------------------------------------------------
  // CONTRACT-PR14 (2 tests)
  // ---------------------------------------------------------------------------
  test(
    'CONTRACT-PR14: SyncRecognizerTranscriber.transcribeAsync returns recognizer text and forwards identical audio',
    () async {
      final recognizer = FakeRecognizer('hola');
      final transcriber = SyncRecognizerTranscriber(recognizer);
      final audio = Object();

      final String text = await transcriber.transcribeAsync(audio);
      expect(text, 'hola');
      expect(identical(recognizer.lastAudio, audio), isTrue);
    },
  );

  test(
    'CONTRACT-PR14: SyncRecognizerTranscriber.transcribeAsync converts synchronous recognizer error into failed Future',
    () async {
      const err = ModelInitializationException('Engine', 'not ready');
      final recognizer = FakeRecognizer('hola')..error = err;
      final transcriber = SyncRecognizerTranscriber(recognizer);
      final audio = Object();

      late Future<String> pending;
      final Object? thrown = syncThrow(() {
        pending = transcriber.transcribeAsync(audio);
        return null;
      });
      expect(thrown, isNull);
      await expectLater(pending, throwsA(same(err)));
    },
  );

  // ---------------------------------------------------------------------------
  // SRS-3.2.3.3-SREM-1 (1 test)
  // ---------------------------------------------------------------------------
  test(
    'SRS-3.2.3.3-SREM-1: two models with different FakeTranscriber instances returning identical text produce identical score and passed',
    () async {
      final capture1 = FakeCapture();
      final model1 = SpeechEvaluationModel(
        FakeRecognizer(''),
        CountingAssessor(),
        capture: capture1,
        transcriber: FakeTranscriber('buenos días'),
      );
      model1.loadPhraseSet(<PronunciationExercise>[ex('buenos días')]);

      final capture2 = FakeCapture();
      final model2 = SpeechEvaluationModel(
        FakeRecognizer(''),
        CountingAssessor(),
        capture: capture2,
        transcriber: FakeTranscriber('buenos días'),
      );
      model2.loadPhraseSet(<PronunciationExercise>[ex('buenos días')]);

      final Future<void> f1 = model1.startRecording();
      await f1;
      final Future<void> g1 = model1.stopRecording();
      await g1;

      final Future<void> f2 = model2.startRecording();
      await f2;
      final Future<void> g2 = model2.stopRecording();
      await g2;

      final PronunciationResult r1 = model1.getLastResult()!;
      final PronunciationResult r2 = model2.getLastResult()!;
      expect(r1.score, r2.score);
      expect(r1.passed, r2.passed);
      expect(r1.passed, isTrue);
    },
  );

  // ---------------------------------------------------------------------------
  // CONTRACT-PR15 (7 tests)
  // ---------------------------------------------------------------------------
  test(
    'CONTRACT-PR15: punctuation ¡! around hola normalizes to score 1.0',
    () {
      final recognizer = FakeRecognizer('¡Hola!');
      final model = SpeechEvaluationModel(
        recognizer,
        CountingAssessor(),
        capture: FakeCapture(),
        transcriber: FakeTranscriber(''),
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('hola')]);

      final PronunciationResult result = model.evaluateSpeech(Object());
      expect(result.score, 1.0);
      expect(result.passed, isTrue);
    },
  );

  test(
    'CONTRACT-PR15: extra whitespace and period in buenos   días. normalize to score 1.0',
    () {
      final recognizer = FakeRecognizer('buenos   días.');
      final model = SpeechEvaluationModel(
        recognizer,
        CountingAssessor(),
        capture: FakeCapture(),
        transcriber: FakeTranscriber(''),
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('buenos días')]);

      final PronunciationResult result = model.evaluateSpeech(Object());
      expect(result.score, 1.0);
    },
  );

  test(
    'CONTRACT-PR15: question marks ¿? and casing in ¿Qué tal? normalize to score 1.0',
    () {
      final recognizer = FakeRecognizer('¿Qué tal?');
      final model = SpeechEvaluationModel(
        recognizer,
        CountingAssessor(),
        capture: FakeCapture(),
        transcriber: FakeTranscriber(''),
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('qué tal')]);

      final PronunciationResult result = model.evaluateSpeech(Object());
      expect(result.score, 1.0);
    },
  );

  test(
    'CONTRACT-PR15: reference phrase Gracias. normalizes punctuation and casing to score 1.0 against gracias',
    () {
      final recognizer = FakeRecognizer('gracias');
      final model = SpeechEvaluationModel(
        recognizer,
        CountingAssessor(),
        capture: FakeCapture(),
        transcriber: FakeTranscriber(''),
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('Gracias.')]);

      final PronunciationResult result = model.evaluateSpeech(Object());
      expect(result.score, 1.0);
    },
  );

  test(
    'CONTRACT-PR15: accented letters are preserved so que tal vs qué tal scores 6/7 and passes',
    () {
      final recognizer = FakeRecognizer('que tal');
      final model = SpeechEvaluationModel(
        recognizer,
        CountingAssessor(),
        capture: FakeCapture(),
        transcriber: FakeTranscriber(''),
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('qué tal')]);

      final PronunciationResult result = model.evaluateSpeech(Object());
      expect(result.score, closeTo(6 / 7, 1e-9));
      expect(result.passed, isTrue);
    },
  );

  test(
    'CONTRACT-PR15: recognizedText preserves the raw unnormalized transcript ¡Hola!',
    () {
      final recognizer = FakeRecognizer('¡Hola!');
      final model = SpeechEvaluationModel(
        recognizer,
        CountingAssessor(),
        capture: FakeCapture(),
        transcriber: FakeTranscriber(''),
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('hola')]);

      final PronunciationResult result = model.evaluateSpeech(Object());
      expect(result.recognizedText, '¡Hola!');
    },
  );

  test(
    'CONTRACT-PR15: recording path normalizes ¡Hola! against hola to score 1.0',
    () async {
      final capture = FakeCapture();
      final model = SpeechEvaluationModel(
        FakeRecognizer(''),
        CountingAssessor(),
        capture: capture,
        transcriber: FakeTranscriber('¡Hola!'),
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('hola')]);

      final Future<void> f = model.startRecording();
      await f;
      final Future<void> g = model.stopRecording();
      await g;

      final PronunciationResult? result = model.getLastResult();
      expect(result, isNotNull);
      expect(result!.score, 1.0);
      expect(result.passed, isTrue);
      expect(result.recognizedText, '¡Hola!');
    },
  );

  // ---------------------------------------------------------------------------
  // SRS-3.2.3.3-VFR-2 (4 tests)
  // ---------------------------------------------------------------------------
  test(
    'SRS-3.2.3.3-VFR-2: fail then retry pass clears lastResult on second startRecording and counts 1 completed at same index',
    () async {
      final capture = FakeCapture();
      final transcriber = FakeTranscriber('xxxxx');
      final model = SpeechEvaluationModel(
        FakeRecognizer(''),
        CountingAssessor(),
        capture: capture,
        transcriber: transcriber,
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('hola'), ex('adios')]);

      final Future<void> f1 = model.startRecording();
      await f1;
      final Future<void> g1 = model.stopRecording();
      await g1;
      expect(model.getLastResult()?.passed, isFalse);
      expect(model.getCompletedCount(), 0);
      expect(model.getCurrentIndex(), 0);

      transcriber.transcription = 'hola';
      final Future<void> f2 = model.startRecording();
      expect(model.getLastResult(), isNull);
      await f2;
      final Future<void> g2 = model.stopRecording();
      await g2;

      expect(model.getLastResult()?.passed, isTrue);
      expect(model.getCompletedCount(), 1);
      expect(model.getCurrentIndex(), 0);
    },
  );

  test(
    'SRS-3.2.3.3-VFR-2: nextPhrase after a pass advances index to 1, clears lastResult, and emits one nextPhrase event',
    () {
      final model = SpeechEvaluationModel(
        FakeRecognizer('hola'),
        CountingAssessor(),
        capture: FakeCapture(),
        transcriber: FakeTranscriber('hola'),
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('hola'), ex('adios')]);
      model.evaluateSpeech(Object());

      final listener = SnapshotListener(model);
      model.addModelListener(listener);

      model.nextPhrase();
      expect(model.getCurrentIndex(), 1);
      expect(model.getLastResult(), isNull);
      expect(listener.messages, <String>['nextPhrase']);
    },
  );

  test(
    'SRS-3.2.3.3-VFR-2: nextPhrase after a fail throws StateError synchronously, keeps index 0, and emits no event',
    () {
      final model = SpeechEvaluationModel(
        FakeRecognizer('xxxxx'),
        CountingAssessor(),
        capture: FakeCapture(),
        transcriber: FakeTranscriber('xxxxx'),
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('hola'), ex('adios')]);
      model.evaluateSpeech(Object());

      final listener = SnapshotListener(model);
      model.addModelListener(listener);

      expect(syncThrow(() => model.nextPhrase()), isA<StateError>());
      expect(model.getCurrentIndex(), 0);
      expect(listener.messages, isEmpty);
    },
  );

  test(
    'SRS-3.2.3.3-VFR-2: a failing retry after a pass keeps completed count at 1',
    () {
      final recognizer = FakeRecognizer('hola');
      final model = SpeechEvaluationModel(
        recognizer,
        CountingAssessor(),
        capture: FakeCapture(),
        transcriber: FakeTranscriber('hola'),
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('hola'), ex('adios')]);

      final PronunciationResult passResult = model.evaluateSpeech(Object());
      expect(passResult.passed, isTrue);
      expect(model.getCompletedCount(), 1);

      recognizer.transcription = 'xxxxx';
      final PronunciationResult failResult = model.evaluateSpeech(Object());
      expect(failResult.passed, isFalse);
      expect(model.getCompletedCount(), 1);
    },
  );

  // ---------------------------------------------------------------------------
  // SRS-3.2.6.3-HCR-3 (4 tests)
  // ---------------------------------------------------------------------------
  test(
    'SRS-3.2.6.3-HCR-3: skipPhrase marks completed 1, advances index to 1, and emits one skipPhrase event',
    () {
      final model = SpeechEvaluationModel(
        FakeRecognizer('hola'),
        CountingAssessor(),
        capture: FakeCapture(),
        transcriber: FakeTranscriber('hola'),
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('hola'), ex('adios')]);
      final listener = SnapshotListener(model);
      model.addModelListener(listener);

      model.skipPhrase();
      expect(model.getCompletedCount(), 1);
      expect(model.getCurrentIndex(), 1);
      expect(listener.messages, <String>['skipPhrase']);
    },
  );

  test(
    'SRS-3.2.6.3-HCR-3: 3-phrase set with pass, skip, pass completes set with completed 3, index 3, and getExercise null',
    () {
      final recognizer = FakeRecognizer('uno');
      final model = SpeechEvaluationModel(
        recognizer,
        CountingAssessor(),
        capture: FakeCapture(),
        transcriber: FakeTranscriber('uno'),
      );
      model.loadPhraseSet(
        <PronunciationExercise>[ex('uno'), ex('dos'), ex('tres')],
      );

      model.evaluateSpeech(Object());
      model.nextPhrase();

      model.skipPhrase();

      recognizer.transcription = 'tres';
      model.evaluateSpeech(Object());
      model.nextPhrase();

      expect(model.isSetComplete(), isTrue);
      expect(model.getCompletedCount(), 3);
      expect(model.getCurrentIndex(), 3);
      expect(model.getExercise(), isNull);
    },
  );

  test(
    'SRS-3.2.6.3-HCR-3: passing then skipping the same phrase does not double count completed',
    () {
      final model = SpeechEvaluationModel(
        FakeRecognizer('hola'),
        CountingAssessor(),
        capture: FakeCapture(),
        transcriber: FakeTranscriber('hola'),
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('hola'), ex('adios')]);

      model.evaluateSpeech(Object());
      expect(model.getCompletedCount(), 1);

      model.skipPhrase();
      expect(model.getCompletedCount(), 1);
      expect(model.getCurrentIndex(), 1);
    },
  );

  test(
    'SRS-3.2.6.3-HCR-3: a failed attempt alone leaves completed count at 0',
    () {
      final model = SpeechEvaluationModel(
        FakeRecognizer('xxxxx'),
        CountingAssessor(),
        capture: FakeCapture(),
        transcriber: FakeTranscriber('xxxxx'),
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('hola')]);

      final PronunciationResult result = model.evaluateSpeech(Object());
      expect(result.passed, isFalse);
      expect(model.getCompletedCount(), 0);
    },
  );

  // ---------------------------------------------------------------------------
  // SRS-3.2.3.3-PMFF-1 (3 tests)
  // ---------------------------------------------------------------------------
  test(
    'SRS-3.2.3.3-PMFF-1: AudioHardwareException from capture.start sets microphone failure, idle status, and completes normally',
    () async {
      final capture = FakeCapture()
        ..startError = const AudioHardwareException('denied');
      final model = SpeechEvaluationModel(
        FakeRecognizer(''),
        CountingAssessor(),
        capture: capture,
        transcriber: FakeTranscriber('hola'),
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('hola')]);
      final listener = SnapshotListener(model);
      model.addModelListener(listener);

      final Future<void> f = model.startRecording();
      await f;

      expect(model.getStatus(), SpeechSessionStatus.idle);
      expect(model.getLastFailure(), SpeechFailure.microphone);
      expect(model.getLastFailureMessage(), 'denied');
      expect(
        listener.messages,
        <String>['startRecording', 'recordingFailed'],
      );
    },
  );

  test(
    'SRS-3.2.3.3-PMFF-1: AudioHardwareException from capture.stop sets microphone failure, idle status, and leaves lastResult null',
    () async {
      final capture = FakeCapture()
        ..stopError = const AudioHardwareException('lost');
      final model = SpeechEvaluationModel(
        FakeRecognizer(''),
        CountingAssessor(),
        capture: capture,
        transcriber: FakeTranscriber('hola'),
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('hola')]);
      final listener = SnapshotListener(model);
      model.addModelListener(listener);

      final Future<void> f = model.startRecording();
      await f;
      final Future<void> g = model.stopRecording();
      await g;

      expect(model.getStatus(), SpeechSessionStatus.idle);
      expect(model.getLastFailure(), SpeechFailure.microphone);
      expect(model.getLastFailureMessage(), 'lost');
      expect(model.getLastResult(), isNull);
      expect(
        listener.messages,
        <String>['startRecording', 'stopRecording', 'recordingFailed'],
      );
    },
  );

  test(
    'SRS-3.2.3.3-PMFF-1: ModelInitializationException from transcriber sets recognizer failure, idle status, null lastResult, completed 0',
    () async {
      final capture = FakeCapture();
      final transcriber = FakeTranscriber('hola')
        ..error = const ModelInitializationException('Engine', 'not ready');
      final model = SpeechEvaluationModel(
        FakeRecognizer(''),
        CountingAssessor(),
        capture: capture,
        transcriber: transcriber,
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('hola')]);
      final listener = SnapshotListener(model);
      model.addModelListener(listener);

      final Future<void> f = model.startRecording();
      await f;
      final Future<void> g = model.stopRecording();
      await g;

      expect(model.getStatus(), SpeechSessionStatus.idle);
      expect(model.getLastFailure(), SpeechFailure.recognizer);
      expect(model.getLastFailureMessage(), 'not ready');
      expect(model.getLastResult(), isNull);
      expect(model.getCompletedCount(), 0);
      expect(
        listener.messages,
        <String>['startRecording', 'stopRecording', 'recordingFailed'],
      );
    },
  );

  // ---------------------------------------------------------------------------
  // SRS-3.2.3.3-PMFF-2 (2 tests)
  // ---------------------------------------------------------------------------
  test(
    'SRS-3.2.3.3-PMFF-2: clearing startError and calling startRecording clears previous failure and message and enters recording',
    () async {
      final capture = FakeCapture()
        ..startError = const AudioHardwareException('denied');
      final model = SpeechEvaluationModel(
        FakeRecognizer(''),
        CountingAssessor(),
        capture: capture,
        transcriber: FakeTranscriber('hola'),
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('hola')]);

      final Future<void> f1 = model.startRecording();
      await f1;
      expect(model.getLastFailure(), SpeechFailure.microphone);

      capture.startError = null;
      final Future<void> f2 = model.startRecording();
      expect(model.getLastFailure(), isNull);
      expect(model.getLastFailureMessage(), isNull);
      expect(model.getStatus(), SpeechSessionStatus.recording);
      await f2;
      expect(model.getLastFailure(), isNull);
      expect(model.getLastFailureMessage(), isNull);
      expect(model.getStatus(), SpeechSessionStatus.recording);
    },
  );

  test(
    'SRS-3.2.3.3-PMFF-2: skipPhrase after recognizer failure advances index, increments completed, and clears failure',
    () async {
      final capture = FakeCapture();
      final transcriber = FakeTranscriber('hola')
        ..error = const ModelInitializationException('Engine', 'not ready');
      final model = SpeechEvaluationModel(
        FakeRecognizer(''),
        CountingAssessor(),
        capture: capture,
        transcriber: transcriber,
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('hola'), ex('adios')]);

      final Future<void> f = model.startRecording();
      await f;
      final Future<void> g = model.stopRecording();
      await g;
      expect(model.getLastFailure(), SpeechFailure.recognizer);

      model.skipPhrase();
      expect(model.getCompletedCount(), 1);
      expect(model.getCurrentIndex(), 1);
      expect(model.getLastFailure(), isNull);
      expect(model.getLastFailureMessage(), isNull);
    },
  );

  // ---------------------------------------------------------------------------
  // CONTRACT-PR9 (14 tests)
  // ---------------------------------------------------------------------------
  test(
    'CONTRACT-PR9: startRecording before load throws StateError synchronously without changing state or emitting events',
    () {
      final model = SpeechEvaluationModel(
        FakeRecognizer(''),
        CountingAssessor(),
        capture: FakeCapture(),
        transcriber: FakeTranscriber(''),
      );
      final listener = SnapshotListener(model);
      model.addModelListener(listener);

      expect(syncThrow(() => model.startRecording()), isA<StateError>());
      expect(model.getStatus(), SpeechSessionStatus.idle);
      expect(model.getCurrentIndex(), 0);
      expect(model.getCompletedCount(), 0);
      expect(model.getLastResult(), isNull);
      expect(listener.messages, isEmpty);
    },
  );

  test(
    'CONTRACT-PR9: startRecording without injected capture throws StateError synchronously without changing state or emitting events',
    () {
      final model = SpeechEvaluationModel(
        FakeRecognizer(''),
        CountingAssessor(),
        transcriber: FakeTranscriber(''),
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('hola')]);
      final listener = SnapshotListener(model);
      model.addModelListener(listener);

      expect(syncThrow(() => model.startRecording()), isA<StateError>());
      expect(model.getStatus(), SpeechSessionStatus.idle);
      expect(model.getCurrentIndex(), 0);
      expect(model.getCompletedCount(), 0);
      expect(model.getLastResult(), isNull);
      expect(listener.messages, isEmpty);
    },
  );

  test(
    'CONTRACT-PR9: startRecording while recording throws StateError synchronously and capture.startCalls stays 1',
    () async {
      final capture = FakeCapture();
      final model = SpeechEvaluationModel(
        FakeRecognizer(''),
        CountingAssessor(),
        capture: capture,
        transcriber: FakeTranscriber(''),
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('hola')]);

      final Future<void> f = model.startRecording();
      await f;

      final listener = SnapshotListener(model);
      model.addModelListener(listener);

      expect(syncThrow(() => model.startRecording()), isA<StateError>());
      expect(capture.startCalls, 1);
      expect(model.getStatus(), SpeechSessionStatus.recording);
      expect(model.getCurrentIndex(), 0);
      expect(model.getCompletedCount(), 0);
      expect(model.getLastResult(), isNull);
      expect(listener.messages, isEmpty);
    },
  );

  test(
    'CONTRACT-PR9: stopRecording while idle throws StateError synchronously without changing state or emitting events',
    () {
      final model = SpeechEvaluationModel(
        FakeRecognizer(''),
        CountingAssessor(),
        capture: FakeCapture(),
        transcriber: FakeTranscriber(''),
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('hola')]);
      final listener = SnapshotListener(model);
      model.addModelListener(listener);

      expect(syncThrow(() => model.stopRecording()), isA<StateError>());
      expect(model.getStatus(), SpeechSessionStatus.idle);
      expect(model.getCurrentIndex(), 0);
      expect(model.getCompletedCount(), 0);
      expect(model.getLastResult(), isNull);
      expect(listener.messages, isEmpty);
    },
  );

  test(
    'CONTRACT-PR9: nextPhrase while recording throws StateError synchronously without changing state or emitting events',
    () async {
      final model = SpeechEvaluationModel(
        FakeRecognizer('hola'),
        CountingAssessor(),
        capture: FakeCapture(),
        transcriber: FakeTranscriber('hola'),
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('hola'), ex('adios')]);
      final Future<void> f = model.startRecording();
      await f;

      final listener = SnapshotListener(model);
      model.addModelListener(listener);

      expect(syncThrow(() => model.nextPhrase()), isA<StateError>());
      expect(model.getStatus(), SpeechSessionStatus.recording);
      expect(model.getCurrentIndex(), 0);
      expect(model.getCompletedCount(), 0);
      expect(model.getLastResult(), isNull);
      expect(listener.messages, isEmpty);
    },
  );

  test(
    'CONTRACT-PR9: skipPhrase while recording throws StateError synchronously without changing state or emitting events',
    () async {
      final model = SpeechEvaluationModel(
        FakeRecognizer('hola'),
        CountingAssessor(),
        capture: FakeCapture(),
        transcriber: FakeTranscriber('hola'),
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('hola'), ex('adios')]);
      final Future<void> f = model.startRecording();
      await f;

      final listener = SnapshotListener(model);
      model.addModelListener(listener);

      expect(syncThrow(() => model.skipPhrase()), isA<StateError>());
      expect(model.getStatus(), SpeechSessionStatus.recording);
      expect(model.getCurrentIndex(), 0);
      expect(model.getCompletedCount(), 0);
      expect(model.getLastResult(), isNull);
      expect(listener.messages, isEmpty);
    },
  );

  for (final String op in <String>['startRecording', 'nextPhrase', 'skipPhrase']) {
    test(
      'CONTRACT-PR9: $op after set complete throws StateError synchronously without changing state or emitting events',
      () {
        final model = SpeechEvaluationModel(
          FakeRecognizer(''),
          CountingAssessor(),
          capture: FakeCapture(),
          transcriber: FakeTranscriber(''),
        );
        model.loadPhraseSet(<PronunciationExercise>[ex('hola')]);
        model.skipPhrase();

        final listener = SnapshotListener(model);
        model.addModelListener(listener);

        final Object? thrown = syncThrow(() {
          switch (op) {
            case 'startRecording':
              return model.startRecording();
            case 'nextPhrase':
              model.nextPhrase();
              return null;
            case 'skipPhrase':
              model.skipPhrase();
              return null;
          }
          return null;
        });

        expect(thrown, isA<StateError>());
        expect(model.getStatus(), SpeechSessionStatus.idle);
        expect(model.getCurrentIndex(), 1);
        expect(model.getCompletedCount(), 1);
        expect(model.getLastResult(), isNull);
        expect(listener.messages, isEmpty);
      },
    );
  }

  test(
    'CONTRACT-PR9: evaluateSpeech before load throws StateError and not TypeError without changing state or emitting events',
    () {
      final model = SpeechEvaluationModel(
        FakeRecognizer('hola'),
        CountingAssessor(),
        capture: FakeCapture(),
        transcriber: FakeTranscriber('hola'),
      );
      final listener = SnapshotListener(model);
      model.addModelListener(listener);

      expect(
        syncThrow(() => model.evaluateSpeech(Object())),
        allOf(isA<StateError>(), isNot(isA<TypeError>())),
      );
      expect(model.getStatus(), SpeechSessionStatus.idle);
      expect(model.getCurrentIndex(), 0);
      expect(model.getCompletedCount(), 0);
      expect(model.getLastResult(), isNull);
      expect(listener.messages, isEmpty);
    },
  );

  test(
    'CONTRACT-PR9: loadPhraseSet with empty list throws ArgumentError synchronously without changing state or emitting events',
    () {
      final model = SpeechEvaluationModel(
        FakeRecognizer(''),
        CountingAssessor(),
        capture: FakeCapture(),
        transcriber: FakeTranscriber(''),
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('hola')]);
      final listener = SnapshotListener(model);
      model.addModelListener(listener);

      expect(
        syncThrow(() => model.loadPhraseSet(<PronunciationExercise>[])),
        isA<ArgumentError>(),
      );
      expect(model.getStatus(), SpeechSessionStatus.idle);
      expect(model.getCurrentIndex(), 0);
      expect(model.getCompletedCount(), 0);
      expect(model.getLastResult(), isNull);
      expect(model.getPhraseCount(), 1);
      expect(listener.messages, isEmpty);
    },
  );

  test(
    'CONTRACT-PR9: loadPhraseSet with punctuation-only phrase throws ArgumentError synchronously without changing state or emitting events',
    () {
      final model = SpeechEvaluationModel(
        FakeRecognizer(''),
        CountingAssessor(),
        capture: FakeCapture(),
        transcriber: FakeTranscriber(''),
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('hola')]);
      final listener = SnapshotListener(model);
      model.addModelListener(listener);

      expect(
        syncThrow(() => model.loadPhraseSet(<PronunciationExercise>[ex('¡!')])),
        isA<ArgumentError>(),
      );
      expect(model.getStatus(), SpeechSessionStatus.idle);
      expect(model.getCurrentIndex(), 0);
      expect(model.getCompletedCount(), 0);
      expect(model.getLastResult(), isNull);
      expect(model.getPhraseCount(), 1);
      expect(listener.messages, isEmpty);
    },
  );

  test(
    'CONTRACT-PR9: loadExercise with blank phrase throws ArgumentError synchronously without changing state or emitting events',
    () {
      final model = SpeechEvaluationModel(
        FakeRecognizer(''),
        CountingAssessor(),
        capture: FakeCapture(),
        transcriber: FakeTranscriber(''),
      );
      final listener = SnapshotListener(model);
      model.addModelListener(listener);

      expect(
        syncThrow(() => model.loadExercise(ex('  '))),
        isA<ArgumentError>(),
      );
      expect(model.getStatus(), SpeechSessionStatus.idle);
      expect(model.getCurrentIndex(), 0);
      expect(model.getCompletedCount(), 0);
      expect(model.getLastResult(), isNull);
      expect(listener.messages, isEmpty);
    },
  );

  test(
    'CONTRACT-PR9: loadPhraseSet while recording throws StateError synchronously without changing state or emitting events',
    () async {
      final model = SpeechEvaluationModel(
        FakeRecognizer(''),
        CountingAssessor(),
        capture: FakeCapture(),
        transcriber: FakeTranscriber(''),
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('hola')]);
      final Future<void> f = model.startRecording();
      await f;

      final listener = SnapshotListener(model);
      model.addModelListener(listener);

      expect(
        syncThrow(() => model.loadPhraseSet(<PronunciationExercise>[ex('adios')])),
        isA<StateError>(),
      );
      expect(model.getStatus(), SpeechSessionStatus.recording);
      expect(model.getCurrentIndex(), 0);
      expect(model.getCompletedCount(), 0);
      expect(model.getLastResult(), isNull);
      expect(listener.messages, isEmpty);
    },
  );

  // ---------------------------------------------------------------------------
  // CONTRACT-PR4 (5 tests)
  // ---------------------------------------------------------------------------
  test(
    'CONTRACT-PR4: loadPhraseSet initializes index 0, count 3, completed 0, active exercise, incomplete set, and emits loadPhraseSet',
    () {
      final model = SpeechEvaluationModel(
        FakeRecognizer(''),
        CountingAssessor(),
        capture: FakeCapture(),
        transcriber: FakeTranscriber(''),
      );
      final listener = SnapshotListener(model);
      model.addModelListener(listener);

      final PronunciationExercise a = ex('uno');
      final PronunciationExercise b = ex('dos');
      final PronunciationExercise c = ex('tres');
      model.loadPhraseSet(<PronunciationExercise>[a, b, c]);

      expect(model.getCurrentIndex(), 0);
      expect(model.getPhraseCount(), 3);
      expect(model.getCompletedCount(), 0);
      expect(identical(model.getExercise(), a), isTrue);
      expect(model.isSetComplete(), isFalse);
      expect(listener.messages, <String>['loadPhraseSet']);
      expect(identical(listener.sources.single, model), isTrue);
    },
  );

  test(
    'CONTRACT-PR4: mutating caller list after loadPhraseSet does not change model phrase count',
    () {
      final model = SpeechEvaluationModel(
        FakeRecognizer(''),
        CountingAssessor(),
        capture: FakeCapture(),
        transcriber: FakeTranscriber(''),
      );
      final phrases = <PronunciationExercise>[ex('uno'), ex('dos'), ex('tres')];
      model.loadPhraseSet(phrases);
      phrases.clear();

      expect(model.getPhraseCount(), 3);
    },
  );

  test(
    'CONTRACT-PR4: loadExercise loads single phrase, sets count 1, and emits one loadExercise event',
    () {
      final model = SpeechEvaluationModel(
        FakeRecognizer(''),
        CountingAssessor(),
        capture: FakeCapture(),
        transcriber: FakeTranscriber(''),
      );
      final listener = SnapshotListener(model);
      model.addModelListener(listener);

      final PronunciationExercise a = ex('hola');
      model.loadExercise(a);

      expect(model.getPhraseCount(), 1);
      expect(identical(model.getExercise(), a), isTrue);
      expect(listener.messages, <String>['loadExercise']);
    },
  );

  test(
    'CONTRACT-PR4: reloading phrase set after a pass and failure resets index, completed, lastResult, and failure',
    () async {
      final capture = FakeCapture();
      final model = SpeechEvaluationModel(
        FakeRecognizer('uno'),
        CountingAssessor(),
        capture: capture,
        transcriber: FakeTranscriber('uno'),
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('uno'), ex('dos')]);
      model.evaluateSpeech(Object());
      model.nextPhrase();

      capture.startError = const AudioHardwareException('denied');
      final Future<void> f = model.startRecording();
      await f;
      expect(model.getLastFailure(), SpeechFailure.microphone);

      model.loadPhraseSet(<PronunciationExercise>[ex('tres')]);
      expect(model.getCurrentIndex(), 0);
      expect(model.getCompletedCount(), 0);
      expect(model.getLastResult(), isNull);
      expect(model.getLastFailure(), isNull);
      expect(model.getLastFailureMessage(), isNull);
    },
  );

  test(
    'CONTRACT-PR4: PM9 getters return default initial values before any load',
    () {
      final model = SpeechEvaluationModel(
        FakeRecognizer(''),
        CountingAssessor(),
        capture: FakeCapture(),
        transcriber: FakeTranscriber(''),
      );

      expect(model.getCurrentIndex(), 0);
      expect(model.getPhraseCount(), 0);
      expect(model.getCompletedCount(), 0);
      expect(model.isSetComplete(), isFalse);
      expect(model.getExercise(), isNull);
      expect(model.getStatus(), SpeechSessionStatus.idle);
      expect(model.getLastFailure(), isNull);
      expect(model.getLastFailureMessage(), isNull);
      expect(model.isRecording(), isFalse);
    },
  );

  // ---------------------------------------------------------------------------
  // CONTRACT-PR2 (2 tests)
  // ---------------------------------------------------------------------------
  test(
    'CONTRACT-PR2: evaluateSpeech emits one evaluateSpeech event and passing increments completed to 1',
    () {
      final model = SpeechEvaluationModel(
        FakeRecognizer('hola'),
        CountingAssessor(),
        capture: FakeCapture(),
        transcriber: FakeTranscriber(''),
      );
      model.loadPhraseSet(<PronunciationExercise>[ex('hola')]);
      final listener = SnapshotListener(model);
      model.addModelListener(listener);

      final PronunciationResult result = model.evaluateSpeech(Object());
      expect(result.passed, isTrue);
      expect(listener.messages, <String>['evaluateSpeech']);
      expect(model.getCompletedCount(), 1);
    },
  );

  test(
    'CONTRACT-PR2: same transcript via evaluateSpeech and recording path gives identical score and passed',
    () async {
      const String transcript = 'buenos días';
      final syncModel = SpeechEvaluationModel(
        FakeRecognizer(transcript),
        CountingAssessor(),
        capture: FakeCapture(),
        transcriber: FakeTranscriber(''),
      );
      syncModel.loadPhraseSet(<PronunciationExercise>[ex('buenos dias')]);
      final PronunciationResult syncResult = syncModel.evaluateSpeech(Object());

      final asyncModel = SpeechEvaluationModel(
        FakeRecognizer(''),
        CountingAssessor(),
        capture: FakeCapture(),
        transcriber: FakeTranscriber(transcript),
      );
      asyncModel.loadPhraseSet(<PronunciationExercise>[ex('buenos dias')]);
      final Future<void> f = asyncModel.startRecording();
      await f;
      final Future<void> g = asyncModel.stopRecording();
      await g;
      final PronunciationResult asyncResult = asyncModel.getLastResult()!;

      expect(asyncResult.score, syncResult.score);
      expect(asyncResult.passed, syncResult.passed);
    },
  );
}
