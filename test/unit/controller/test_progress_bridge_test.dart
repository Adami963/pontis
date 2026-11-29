import 'package:flutter_test/flutter_test.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/test_progress_bridge.dart';
import 'package:pontis/src/controller/user_progress_controller.dart';
import 'package:pontis/src/model/progress/completion_rules_engine.dart';
import 'package:pontis/src/model/progress/curriculum_outline.dart';
import 'package:pontis/src/model/progress/progress_sync_service.dart';
import 'package:pontis/src/model/progress/sync_queue_manager.dart';
import 'package:pontis/src/model/progress/user_progress_model.dart';
import 'package:pontis/src/model/test/test_scoring_model.dart';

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
              id: 'c1',
              classType: 'flashcard',
              itemCount: 3,
            ),
          ],
        ),
      ],
    ),
  ],
);

const AnswerOption _q1Right = AnswerOption(text: 'perro', isCorrect: true);
const AnswerOption _q1Wrong = AnswerOption(text: 'gato', isCorrect: false);
const AnswerOption _q2Right = AnswerOption(text: 'Thank you', isCorrect: true);
const AnswerOption _q2Wrong = AnswerOption(text: 'Goodbye', isCorrect: false);

const ImageQuestion _q1 = ImageQuestion(
  id: 'q1',
  prompt: 'Which word matches the picture?',
  options: <AnswerOption>[_q1Right, _q1Wrong],
  imageUrl: 'https://example.invalid/dog.jpg',
);

const AudioQuestion _q2 = AudioQuestion(
  id: 'q2',
  prompt: 'What does the speaker say?',
  options: <AnswerOption>[_q2Right, _q2Wrong],
  audioUrl: 'https://example.invalid/gracias.mp3',
);

const Test _twoQ = Test(
  id: 't1',
  title: 'Module 1 Test',
  passingScore: 70,
  questions: <Question>[_q1, _q2],
);

List<dynamic> _recordAttemptPayloads(_SpyUserProgressController spy) {
  return spy.calls
      .where(((String action, dynamic parameter) c) => c.$1 == 'recordAttempt')
      .map(((String action, dynamic parameter) c) => c.$2)
      .toList();
}

void _completeTest(TestScoringModel model) {
  model.startTest(_twoQ, 'u1');
  model.selectOption(_q1Right);
  model.submitCurrentAnswer();
  model.nextQuestion();
  model.selectOption(_q2Right);
  model.submitCurrentAnswer();
  model.finishTest();
}

({
  TestScoringModel testModel,
  UserProgressModel progressModel,
  _SpyUserProgressController spy,
}) _createHarness({bool loadUser = true}) {
  final DateTime fixedNow = DateTime.utc(2026, 3, 1);
  final TestScoringModel testModel = TestScoringModel(clock: () => fixedNow);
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
    testModel: testModel,
    progressModel: progressModel,
    spy: spy,
  );
}

void main() {
  group('TestProgressBridge', () {
    test(
      'CONTRACT-MW1 finish with progress loaded dispatches recordAttempt once with the same attempt',
      () {
        final h = _createHarness();
        final TestProgressBridge bridge = TestProgressBridge(
          testModel: h.testModel,
          progressController: h.spy,
          progressModel: h.progressModel,
        );

        _completeTest(h.testModel);

        final List<dynamic> payloads = _recordAttemptPayloads(h.spy);
        expect(payloads, hasLength(1));
        expect(identical(payloads.single, h.testModel.getLastAttempt()), isTrue);

        bridge.dispose();
      },
    );

    test(
      'CONTRACT-MW1 finish with progress not loaded dispatches nothing',
      () {
        final h = _createHarness(loadUser: false);
        final TestProgressBridge bridge = TestProgressBridge(
          testModel: h.testModel,
          progressController: h.spy,
          progressModel: h.progressModel,
        );

        _completeTest(h.testModel);

        expect(_recordAttemptPayloads(h.spy), isEmpty);

        bridge.dispose();
      },
    );

    test(
      'CONTRACT-MW1 start, select, submit, next dispatch nothing',
      () {
        final h = _createHarness();
        final TestProgressBridge bridge = TestProgressBridge(
          testModel: h.testModel,
          progressController: h.spy,
          progressModel: h.progressModel,
        );

        h.testModel.startTest(_twoQ, 'u1');
        h.testModel.selectOption(_q1Right);
        h.testModel.submitCurrentAnswer();
        h.testModel.nextQuestion();
        h.testModel.selectOption(_q2Right);
        h.testModel.submitCurrentAnswer();

        expect(_recordAttemptPayloads(h.spy), isEmpty);

        bridge.dispose();
      },
    );

    test(
      'CONTRACT-MW1 restart then second finish dispatches a second time',
      () {
        final h = _createHarness();
        final TestProgressBridge bridge = TestProgressBridge(
          testModel: h.testModel,
          progressController: h.spy,
          progressModel: h.progressModel,
        );

        _completeTest(h.testModel);
        final TestAttempt? first = h.testModel.getLastAttempt();

        _completeTest(h.testModel);
        final TestAttempt? second = h.testModel.getLastAttempt();

        final List<dynamic> payloads = _recordAttemptPayloads(h.spy);
        expect(payloads, hasLength(2));
        expect(identical(payloads[0], first), isTrue);
        expect(identical(payloads[1], second), isTrue);

        bridge.dispose();
      },
    );

    test(
      'CONTRACT-MW1 attempt existing at construction is not replayed',
      () {
        final h = _createHarness();
        _completeTest(h.testModel);
        expect(h.testModel.getLastAttempt(), isNotNull);

        final TestProgressBridge bridge = TestProgressBridge(
          testModel: h.testModel,
          progressController: h.spy,
          progressModel: h.progressModel,
        );

        expect(_recordAttemptPayloads(h.spy), isEmpty);

        bridge.dispose();
      },
    );

    test(
      'CONTRACT-MW1 no dispatch after dispose',
      () {
        final h = _createHarness();
        final TestProgressBridge bridge = TestProgressBridge(
          testModel: h.testModel,
          progressController: h.spy,
          progressModel: h.progressModel,
        );

        bridge.dispose();
        _completeTest(h.testModel);

        expect(_recordAttemptPayloads(h.spy), isEmpty);
      },
    );

    test(
      'CONTRACT-MW1 dispose is idempotent',
      () {
        final h = _createHarness();
        final TestProgressBridge bridge = TestProgressBridge(
          testModel: h.testModel,
          progressController: h.spy,
          progressModel: h.progressModel,
        );

        bridge.dispose();
        expect(() => bridge.dispose(), returnsNormally);

        _completeTest(h.testModel);
        expect(_recordAttemptPayloads(h.spy), isEmpty);
      },
    );

    test(
      'CONTRACT-MW1 recorded attempt appears as module m1 testResult with 1 attempt',
      () {
        final h = _createHarness();
        final TestProgressBridge bridge = TestProgressBridge(
          testModel: h.testModel,
          progressController: h.spy,
          progressModel: h.progressModel,
        );

        _completeTest(h.testModel);

        final ModuleCompletion? m1 = h.progressModel.getModuleProgress('m1');
        expect(m1, isNotNull);
        expect(m1!.testResult, isNotNull);
        expect(m1.testResult!.testId, 't1');
        expect(m1.testResult!.attempts, 1);
        expect(m1.testResult!.bestScore, 100);
        expect(m1.testPassed, isTrue);

        bridge.dispose();
      },
    );
  });
}
