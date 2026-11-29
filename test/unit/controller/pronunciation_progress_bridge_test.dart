import 'package:flutter_test/flutter_test.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/pronunciation_progress_bridge.dart';
import 'package:pontis/src/controller/user_progress_controller.dart';
import 'package:pontis/src/model/progress/completion_rules_engine.dart';
import 'package:pontis/src/model/progress/curriculum_outline.dart';
import 'package:pontis/src/model/progress/progress_sync_service.dart';
import 'package:pontis/src/model/progress/sync_queue_manager.dart';
import 'package:pontis/src/model/progress/user_progress_model.dart';
import 'package:pontis/src/model/pronunciation/audio_capture.dart';
import 'package:pontis/src/model/pronunciation/azure_pronunciation_assessor.dart';
import 'package:pontis/src/model/pronunciation/speech_evaluation_model.dart';
import 'package:pontis/src/model/pronunciation/speech_recognizer.dart';
import 'package:pontis/src/model/pronunciation/speech_transcriber.dart';

class _InstantFakeProgressSyncService implements ProgressSyncService {
  @override
  Future<void> pushRecords(List<SyncQueueItem> items) async {}
}

class _SpyUserProgressController extends UserProgressController {
  final List<(String action, dynamic parameter)> calls =
      <(String action, dynamic parameter)>[];

  @override
  void operation(String action, [dynamic parameter]) {
    calls.add((action, parameter));
    super.operation(action, parameter);
  }
}

class _FakeCapture implements AudioCapture {
  @override
  Future<void> start() async {}

  @override
  Future<Object> stop() async => Object();
}

class _FakeTranscriber implements SpeechTranscriber {
  String transcript = '';

  @override
  Future<String> transcribeAsync(Object audio) async => transcript;
}

class _StubSpeechRecognizer implements SpeechRecognizer {
  @override
  String transcribe(Object audio) => '';
}

const CurriculumOutline _testOutline = CurriculumOutline(
  modules: <OutlineModule>[
    OutlineModule(
      id: 'm1',
      languageCode: 'es',
      title: 'Spanish 1',
      testId: 't1',
      lessons: <OutlineLesson>[
        OutlineLesson(
          id: 'l1',
          classes: <OutlineClass>[
            OutlineClass(
              id: 'c-es-3',
              classType: 'pronunciation',
              itemCount: 4,
            ),
          ],
        ),
      ],
    ),
  ],
);

const List<PronunciationExercise> _phrases = <PronunciationExercise>[
  PronunciationExercise(phrase: 'hola', referenceAudioUrl: ''),
  PronunciationExercise(phrase: 'gracias', referenceAudioUrl: ''),
  PronunciationExercise(phrase: 'adios', referenceAudioUrl: ''),
  PronunciationExercise(phrase: 'si', referenceAudioUrl: ''),
];

Future<void> _recordAttempt(
  SpeechEvaluationModel model,
  _FakeTranscriber transcriber,
  String transcript,
) async {
  transcriber.transcript = transcript;
  await model.startRecording();
  await model.stopRecording();
}

List<dynamic> _recordClassPayloads(_SpyUserProgressController spy) {
  return spy.calls
      .where(((String action, dynamic parameter) c) => c.$1 == 'recordClass')
      .map(((String action, dynamic parameter) c) => c.$2)
      .toList();
}

({
  SpeechEvaluationModel speechModel,
  _FakeTranscriber transcriber,
  UserProgressModel progressModel,
  _SpyUserProgressController spy,
}) _createHarness({bool loadUser = true}) {
  final DateTime fixedNow = DateTime.utc(2026, 3, 1);
  final _FakeTranscriber transcriber = _FakeTranscriber();
  final SpeechEvaluationModel speechModel = SpeechEvaluationModel(
    _StubSpeechRecognizer(),
    AzurePronunciationAssessor('https://assessor.invalid'),
    capture: _FakeCapture(),
    transcriber: transcriber,
  );
  speechModel.loadPhraseSet(_phrases);

  final UserProgressModel progressModel = UserProgressModel(
    CompletionRulesEngine(),
    SyncQueueManager(_InstantFakeProgressSyncService()),
    _testOutline,
    clock: () => fixedNow,
  );
  final _SpyUserProgressController spy = _SpyUserProgressController()
    ..setModel(progressModel);
  if (loadUser) {
    progressModel.loadProgress('u1');
  }
  return (
    speechModel: speechModel,
    transcriber: transcriber,
    progressModel: progressModel,
    spy: spy,
  );
}

void main() {
  group('SRS-3.2.6.3-HCR-3', () {
    test(
      'SRS-3.2.6.3-HCR-3: passing phrase 1 dispatches recordClass with classId c-es-3 and completedItems 1',
      () async {
        final h = _createHarness();
        final PronunciationProgressBridge bridge = PronunciationProgressBridge(
          speechModel: h.speechModel,
          progressController: h.spy,
          progressModel: h.progressModel,
          classId: 'c-es-3',
        );

        await _recordAttempt(h.speechModel, h.transcriber, 'hola');

        expect(_recordClassPayloads(h.spy), <dynamic>[
          (classId: 'c-es-3', completedItems: 1),
        ]);

        bridge.dispose();
      },
    );

    test(
      'SRS-3.2.6.3-HCR-3: skipping phrase 1 dispatches completedItems 1',
      () {
        final h = _createHarness();
        final PronunciationProgressBridge bridge = PronunciationProgressBridge(
          speechModel: h.speechModel,
          progressController: h.spy,
          progressModel: h.progressModel,
          classId: 'c-es-3',
        );

        h.speechModel.skipPhrase();

        expect(_recordClassPayloads(h.spy), <dynamic>[
          (classId: 'c-es-3', completedItems: 1),
        ]);

        bridge.dispose();
      },
    );

    test(
      'SRS-3.2.6.3-HCR-3: a failed pronunciation attempt produces no dispatch',
      () async {
        final h = _createHarness();
        final PronunciationProgressBridge bridge = PronunciationProgressBridge(
          speechModel: h.speechModel,
          progressController: h.spy,
          progressModel: h.progressModel,
          classId: 'c-es-3',
        );

        await _recordAttempt(h.speechModel, h.transcriber, 'x');

        expect(h.speechModel.getLastResult()?.passed, isFalse);
        expect(_recordClassPayloads(h.spy), isEmpty);

        bridge.dispose();
      },
    );

    test(
      'SRS-3.2.6.3-HCR-3: pass then skip on the same phrase produces exactly one dispatch',
      () async {
        final h = _createHarness();
        final PronunciationProgressBridge bridge = PronunciationProgressBridge(
          speechModel: h.speechModel,
          progressController: h.spy,
          progressModel: h.progressModel,
          classId: 'c-es-3',
        );

        await _recordAttempt(h.speechModel, h.transcriber, 'hola');
        h.speechModel.skipPhrase();

        expect(_recordClassPayloads(h.spy), <dynamic>[
          (classId: 'c-es-3', completedItems: 1),
        ]);

        bridge.dispose();
      },
    );

    test(
      'SRS-3.2.6.3-HCR-3: pass or skip all 4 phrases yields 4 dispatches ending with completedItems 4',
      () async {
        final h = _createHarness();
        final PronunciationProgressBridge bridge = PronunciationProgressBridge(
          speechModel: h.speechModel,
          progressController: h.spy,
          progressModel: h.progressModel,
          classId: 'c-es-3',
        );

        await _recordAttempt(h.speechModel, h.transcriber, 'hola');
        h.speechModel.nextPhrase();
        h.speechModel.skipPhrase();
        await _recordAttempt(h.speechModel, h.transcriber, 'adios');
        h.speechModel.nextPhrase();
        h.speechModel.skipPhrase();

        expect(_recordClassPayloads(h.spy), <dynamic>[
          (classId: 'c-es-3', completedItems: 1),
          (classId: 'c-es-3', completedItems: 2),
          (classId: 'c-es-3', completedItems: 3),
          (classId: 'c-es-3', completedItems: 4),
        ]);

        bridge.dispose();
      },
    );
  });

  group('CONTRACT-WR2', () {
    test(
      'CONTRACT-WR2: distinct phrase texts survive reloadPhraseSet without double counting',
      () async {
        final h = _createHarness();
        final PronunciationProgressBridge bridge = PronunciationProgressBridge(
          speechModel: h.speechModel,
          progressController: h.spy,
          progressModel: h.progressModel,
          classId: 'c-es-3',
        );

        await _recordAttempt(h.speechModel, h.transcriber, 'hola');
        expect(_recordClassPayloads(h.spy), <dynamic>[
          (classId: 'c-es-3', completedItems: 1),
        ]);

        h.speechModel.loadPhraseSet(_phrases);
        await _recordAttempt(h.speechModel, h.transcriber, 'hola');
        expect(_recordClassPayloads(h.spy), <dynamic>[
          (classId: 'c-es-3', completedItems: 1),
        ]);

        h.speechModel.nextPhrase();
        await _recordAttempt(h.speechModel, h.transcriber, 'gracias');
        expect(_recordClassPayloads(h.spy), <dynamic>[
          (classId: 'c-es-3', completedItems: 1),
          (classId: 'c-es-3', completedItems: 2),
        ]);

        bridge.dispose();
      },
    );

    test(
      'CONTRACT-WR2: no dispatch before user progress is loaded and counted phrase carries over',
      () async {
        final h = _createHarness(loadUser: false);
        final PronunciationProgressBridge bridge = PronunciationProgressBridge(
          speechModel: h.speechModel,
          progressController: h.spy,
          progressModel: h.progressModel,
          classId: 'c-es-3',
        );

        await _recordAttempt(h.speechModel, h.transcriber, 'hola');
        expect(_recordClassPayloads(h.spy), isEmpty);

        h.progressModel.loadProgress('u1');
        h.speechModel.nextPhrase();
        await _recordAttempt(h.speechModel, h.transcriber, 'gracias');

        expect(_recordClassPayloads(h.spy), <dynamic>[
          (classId: 'c-es-3', completedItems: 2),
        ]);

        bridge.dispose();
      },
    );
  });

  group('CONTRACT-WR1', () {
    test(
      'CONTRACT-WR1: dispose is idempotent and stops dispatches',
      () async {
        final h = _createHarness();
        final PronunciationProgressBridge bridge = PronunciationProgressBridge(
          speechModel: h.speechModel,
          progressController: h.spy,
          progressModel: h.progressModel,
          classId: 'c-es-3',
        );

        bridge.dispose();
        expect(() => bridge.dispose(), returnsNormally);

        await _recordAttempt(h.speechModel, h.transcriber, 'hola');

        expect(_recordClassPayloads(h.spy), isEmpty);
      },
    );
  });
}
