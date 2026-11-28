import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/fill_in_blank_progress_bridge.dart';
import 'package:pontis/src/controller/user_progress_controller.dart';
import 'package:pontis/src/model/fillinblank/answer_checker.dart';
import 'package:pontis/src/model/fillinblank/fill_in_blank_model.dart';
import 'package:pontis/src/model/progress/completion_rules_engine.dart';
import 'package:pontis/src/model/progress/curriculum_outline.dart';
import 'package:pontis/src/model/progress/progress_sync_service.dart';
import 'package:pontis/src/model/progress/sync_queue_manager.dart';
import 'package:pontis/src/model/progress/user_progress_model.dart';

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
            OutlineClass(id: 'cF', classType: 'fillInBlank', itemCount: 5),
          ],
        ),
      ],
    ),
  ],
);

const FillInBlankExercise _ex1 = FillInBlankExercise(
  id: 'ex-1',
  prompt: 'Complete the sentence',
  hint: 'beber, 1st person singular',
  sentence: Sentence(
    text: 'Yo ___ agua',
    translation: 'I drink water',
    languageCode: 'es',
    blanks: <Blank>[Blank(position: 1, correctAnswer: 'bebo')],
  ),
);

const List<WordTile> _ex1Bank = <WordTile>[
  WordTile(id: 'ex-1-bebo', text: 'bebo'),
  WordTile(id: 'ex-1-como', text: 'como', isDistractor: true),
];

const FillInBlankExercise _ex2 = FillInBlankExercise(
  id: 'ex-2',
  prompt: 'Complete the sentence',
  hint: 'vivir, 3rd person singular',
  sentence: Sentence(
    text: 'Ella ___ en Madrid',
    translation: 'She lives in Madrid',
    languageCode: 'es',
    blanks: <Blank>[Blank(position: 1, correctAnswer: 'vive')],
  ),
);

const List<WordTile> _ex2Bank = <WordTile>[
  WordTile(id: 'ex-2-vive', text: 'vive'),
  WordTile(id: 'ex-2-habla', text: 'habla', isDistractor: true),
];

void _fillAndSubmit(
  FillInBlankModel model,
  FillInBlankExercise exercise,
  List<WordTile> bank, {
  bool correct = true,
}) {
  model.loadExercise(exercise, wordBank: bank);
  final WordTile tile = bank.firstWhere(
    (WordTile t) => correct ? !t.isDistractor : t.isDistractor,
  );
  model.placeInFirstEmptySlot(tile);
  model.submit();
}

List<dynamic> _recordClassPayloads(_SpyUserProgressController spy) {
  return spy.calls
      .where(((String action, dynamic parameter) c) => c.$1 == 'recordClass')
      .map(((String action, dynamic parameter) c) => c.$2)
      .toList();
}

({
  FillInBlankModel fillInBlankModel,
  UserProgressModel progressModel,
  _SpyUserProgressController spy,
}) _createHarness({bool loadUser = true}) {
  final DateTime fixedNow = DateTime.utc(2026, 3, 1);
  final FillInBlankModel fillInBlankModel = FillInBlankModel(
    AnswerChecker(),
    random: Random(1),
  );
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
    fillInBlankModel: fillInBlankModel,
    progressModel: progressModel,
    spy: spy,
  );
}

void main() {
  group('SRS-3.2.6.3-HCR-2', () {
    test(
      'SRS-3.2.6.3-HCR-2: first submit records completedItems 1',
      () {
        final h = _createHarness();
        final FillInBlankProgressBridge bridge = FillInBlankProgressBridge(
          fillInBlankModel: h.fillInBlankModel,
          progressController: h.spy,
          progressModel: h.progressModel,
          classId: 'cF',
        );

        _fillAndSubmit(h.fillInBlankModel, _ex1, _ex1Bank);

        expect(_recordClassPayloads(h.spy), <dynamic>[
          (classId: 'cF', completedItems: 1),
        ]);

        bridge.dispose();
      },
    );

    test(
      'SRS-3.2.6.3-HCR-2: a second distinct exercise records completedItems 2',
      () {
        final h = _createHarness();
        final FillInBlankProgressBridge bridge = FillInBlankProgressBridge(
          fillInBlankModel: h.fillInBlankModel,
          progressController: h.spy,
          progressModel: h.progressModel,
          classId: 'cF',
        );

        _fillAndSubmit(h.fillInBlankModel, _ex1, _ex1Bank);
        _fillAndSubmit(h.fillInBlankModel, _ex2, _ex2Bank);

        expect(_recordClassPayloads(h.spy), <dynamic>[
          (classId: 'cF', completedItems: 1),
          (classId: 'cF', completedItems: 2),
        ]);

        bridge.dispose();
      },
    );

    test(
      'SRS-3.2.6.3-HCR-2: a wrong answer still counts as a submission',
      () {
        final h = _createHarness();
        final FillInBlankProgressBridge bridge = FillInBlankProgressBridge(
          fillInBlankModel: h.fillInBlankModel,
          progressController: h.spy,
          progressModel: h.progressModel,
          classId: 'cF',
        );

        _fillAndSubmit(h.fillInBlankModel, _ex1, _ex1Bank, correct: false);

        expect(h.fillInBlankModel.isCorrect(), isFalse);
        expect(_recordClassPayloads(h.spy), <dynamic>[
          (classId: 'cF', completedItems: 1),
        ]);

        bridge.dispose();
      },
    );
  });

  group('CONTRACT-FB10', () {
    test(
      'CONTRACT-FB10: reset and resubmit of the same exercise does not dispatch again',
      () {
        final h = _createHarness();
        final FillInBlankProgressBridge bridge = FillInBlankProgressBridge(
          fillInBlankModel: h.fillInBlankModel,
          progressController: h.spy,
          progressModel: h.progressModel,
          classId: 'cF',
        );

        _fillAndSubmit(h.fillInBlankModel, _ex1, _ex1Bank);
        h.fillInBlankModel.reset();
        h.fillInBlankModel.placeInFirstEmptySlot(_ex1Bank[0]);
        h.fillInBlankModel.submit();

        expect(_recordClassPayloads(h.spy), <dynamic>[
          (classId: 'cF', completedItems: 1),
        ]);

        bridge.dispose();
      },
    );

    test(
      'CONTRACT-FB10: no dispatch before user progress is loaded; the count carries over',
      () {
        final h = _createHarness(loadUser: false);
        final FillInBlankProgressBridge bridge = FillInBlankProgressBridge(
          fillInBlankModel: h.fillInBlankModel,
          progressController: h.spy,
          progressModel: h.progressModel,
          classId: 'cF',
        );

        _fillAndSubmit(h.fillInBlankModel, _ex1, _ex1Bank);
        expect(_recordClassPayloads(h.spy), isEmpty);

        h.progressModel.loadProgress('u1');
        _fillAndSubmit(h.fillInBlankModel, _ex2, _ex2Bank);

        expect(_recordClassPayloads(h.spy), <dynamic>[
          (classId: 'cF', completedItems: 2),
        ]);

        bridge.dispose();
      },
    );

    test(
      'CONTRACT-FB10: load, place and remove events do not dispatch',
      () {
        final h = _createHarness();
        final FillInBlankProgressBridge bridge = FillInBlankProgressBridge(
          fillInBlankModel: h.fillInBlankModel,
          progressController: h.spy,
          progressModel: h.progressModel,
          classId: 'cF',
        );

        h.fillInBlankModel.loadExercise(_ex1, wordBank: _ex1Bank);
        h.fillInBlankModel.placeTile(_ex1Bank[0], 0);
        h.fillInBlankModel.removeTile(0);

        expect(_recordClassPayloads(h.spy), isEmpty);

        bridge.dispose();
      },
    );

    test(
      'CONTRACT-FB10: dispose stops dispatches and is idempotent',
      () {
        final h = _createHarness();
        final FillInBlankProgressBridge bridge = FillInBlankProgressBridge(
          fillInBlankModel: h.fillInBlankModel,
          progressController: h.spy,
          progressModel: h.progressModel,
          classId: 'cF',
        );

        bridge.dispose();
        expect(() => bridge.dispose(), returnsNormally);

        _fillAndSubmit(h.fillInBlankModel, _ex1, _ex1Bank);

        expect(_recordClassPayloads(h.spy), isEmpty);
      },
    );
  });
}
