import 'package:flutter_test/flutter_test.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/flashcard_progress_bridge.dart';
import 'package:pontis/src/controller/user_progress_controller.dart';
import 'package:pontis/src/model/flashcard/flashcard_model.dart';
import 'package:pontis/src/model/flashcard/fsrs_scheduler.dart';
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
            OutlineClass(id: 'cX', classType: 'flashcard', itemCount: 3),
          ],
        ),
      ],
    ),
  ],
);

const List<Flashcard> _threeCards = <Flashcard>[
  Flashcard(id: 'fc-1', frontText: 'Uno', backText: 'One', audioUrl: ''),
  Flashcard(id: 'fc-2', frontText: 'Dos', backText: 'Two', audioUrl: ''),
  Flashcard(id: 'fc-3', frontText: 'Tres', backText: 'Three', audioUrl: ''),
];

void _completeDeck(FlashcardModel flashcardModel) {
  while (flashcardModel.getCurrentCard() != null) {
    if (!flashcardModel.isFlipped()) {
      flashcardModel.flipCard();
    }
    flashcardModel.rateCurrentCard(Rating.good);
  }
}

void main() {
  group('SRS-3.2.6.2-SR-1', () {
    test(
      'SRS-3.2.6.2-SR-1: completing a 3-card deck records class completion and queues one sync item',
      () {
        final DateTime fixedNow = DateTime.utc(2026, 3, 1);
        final FlashcardModel flashcardModel = FlashcardModel(
          FSRSScheduler(),
          clock: () => fixedNow,
        );
        final UserProgressModel progressModel = UserProgressModel(
          CompletionRulesEngine(),
          SyncQueueManager(_InstantFakeProgressSyncService()),
          _testOutline,
          clock: () => fixedNow,
        );
        final _SpyUserProgressController spy = _SpyUserProgressController()
          ..setModel(progressModel);

        progressModel.loadProgress('u1');
        flashcardModel.loadCards(_threeCards);
        final FlashcardProgressBridge bridge = FlashcardProgressBridge(
          flashcardModel: flashcardModel,
          progressController: spy,
          progressModel: progressModel,
          classId: 'cX',
        );

        _completeDeck(flashcardModel);

        expect(spy.calls, <(String, dynamic)>[
          ('recordClass', (classId: 'cX', completedItems: 3)),
        ]);
        expect(progressModel.isClassComplete('cX'), isTrue);
        expect(progressModel.getPendingSyncCount(), 1);

        bridge.dispose();
      },
    );

    test(
      'SRS-3.2.6.2-SR-1: rating only 2 of 3 cards does not record completion',
      () {
        final DateTime fixedNow = DateTime.utc(2026, 3, 1);
        final FlashcardModel flashcardModel = FlashcardModel(
          FSRSScheduler(),
          clock: () => fixedNow,
        );
        final UserProgressModel progressModel = UserProgressModel(
          CompletionRulesEngine(),
          SyncQueueManager(_InstantFakeProgressSyncService()),
          _testOutline,
          clock: () => fixedNow,
        );
        final _SpyUserProgressController spy = _SpyUserProgressController()
          ..setModel(progressModel);

        progressModel.loadProgress('u1');
        flashcardModel.loadCards(_threeCards);
        final FlashcardProgressBridge bridge = FlashcardProgressBridge(
          flashcardModel: flashcardModel,
          progressController: spy,
          progressModel: progressModel,
          classId: 'cX',
        );

        for (int i = 0; i < 2; i++) {
          flashcardModel.flipCard();
          flashcardModel.rateCurrentCard(Rating.good);
        }

        expect(spy.calls, isEmpty);
        expect(progressModel.isClassComplete('cX'), isFalse);

        bridge.dispose();
      },
    );

    test(
      'SRS-3.2.6.2-SR-1: completing deck without loaded progress does not throw or dispatch',
      () {
        final DateTime fixedNow = DateTime.utc(2026, 3, 1);
        final FlashcardModel flashcardModel = FlashcardModel(
          FSRSScheduler(),
          clock: () => fixedNow,
        );
        final UserProgressModel progressModel = UserProgressModel(
          CompletionRulesEngine(),
          SyncQueueManager(_InstantFakeProgressSyncService()),
          _testOutline,
          clock: () => fixedNow,
        );
        final _SpyUserProgressController spy = _SpyUserProgressController()
          ..setModel(progressModel);

        flashcardModel.loadCards(_threeCards);
        final FlashcardProgressBridge bridge = FlashcardProgressBridge(
          flashcardModel: flashcardModel,
          progressController: spy,
          progressModel: progressModel,
          classId: 'cX',
        );

        expect(() => _completeDeck(flashcardModel), returnsNormally);
        expect(spy.calls, isEmpty);

        bridge.dispose();
      },
    );

    test(
      'SRS-3.2.6.2-SR-1: bridge built before deck load tracks loaded deck size and records on completion',
      () {
        final DateTime fixedNow = DateTime.utc(2026, 3, 1);
        final FlashcardModel flashcardModel = FlashcardModel(
          FSRSScheduler(),
          clock: () => fixedNow,
        );
        final UserProgressModel progressModel = UserProgressModel(
          CompletionRulesEngine(),
          SyncQueueManager(_InstantFakeProgressSyncService()),
          _testOutline,
          clock: () => fixedNow,
        );
        final _SpyUserProgressController spy = _SpyUserProgressController()
          ..setModel(progressModel);

        progressModel.loadProgress('u1');
        final FlashcardProgressBridge bridge = FlashcardProgressBridge(
          flashcardModel: flashcardModel,
          progressController: spy,
          progressModel: progressModel,
          classId: 'cX',
        );

        flashcardModel.loadCards(_threeCards);
        expect(spy.calls, isEmpty);

        _completeDeck(flashcardModel);
        expect(spy.calls, <(String, dynamic)>[
          ('recordClass', (classId: 'cX', completedItems: 3)),
        ]);

        bridge.dispose();
      },
    );
  });

  group('SRS-3.2.6.3-PCR-1', () {
    test(
      'SRS-3.2.6.3-PCR-1: repeating a completed deck preserves sticky completion timestamp and sync count',
      () {
        DateTime currentNow = DateTime.utc(2026, 3, 1);
        final FlashcardModel flashcardModel = FlashcardModel(
          FSRSScheduler(),
          clock: () => currentNow,
        );
        final UserProgressModel progressModel = UserProgressModel(
          CompletionRulesEngine(),
          SyncQueueManager(_InstantFakeProgressSyncService()),
          _testOutline,
          clock: () => currentNow,
        );
        final _SpyUserProgressController spy = _SpyUserProgressController()
          ..setModel(progressModel);

        progressModel.loadProgress('u1');
        flashcardModel.loadCards(_threeCards);
        final FlashcardProgressBridge bridge = FlashcardProgressBridge(
          flashcardModel: flashcardModel,
          progressController: spy,
          progressModel: progressModel,
          classId: 'cX',
        );

        _completeDeck(flashcardModel);
        final DateTime firstCompletedAt = progressModel
            .getUserProgress()!
            .moduleCompletions
            .single
            .lessons
            .single
            .classes
            .single
            .completedAt;

        currentNow = DateTime.utc(2026, 3, 2);
        flashcardModel.loadCards(_threeCards);
        _completeDeck(flashcardModel);

        expect(
          spy.calls.where((c) => c.$1 == 'recordClass').length,
          2,
        );
        expect(progressModel.isClassComplete('cX'), isTrue);
        final DateTime secondCompletedAt = progressModel
            .getUserProgress()!
            .moduleCompletions
            .single
            .lessons
            .single
            .classes
            .single
            .completedAt;
        expect(secondCompletedAt, firstCompletedAt);
        expect(progressModel.getPendingSyncCount(), 1);

        bridge.dispose();
      },
    );

    test(
      'SRS-3.2.6.3-PCR-1: reloading completed deck allows further review while remaining complete',
      () {
        final DateTime fixedNow = DateTime.utc(2026, 3, 1);
        final FlashcardModel flashcardModel = FlashcardModel(
          FSRSScheduler(),
          clock: () => fixedNow,
        );
        final UserProgressModel progressModel = UserProgressModel(
          CompletionRulesEngine(),
          SyncQueueManager(_InstantFakeProgressSyncService()),
          _testOutline,
          clock: () => fixedNow,
        );
        final _SpyUserProgressController spy = _SpyUserProgressController()
          ..setModel(progressModel);

        progressModel.loadProgress('u1');
        flashcardModel.loadCards(_threeCards);
        final FlashcardProgressBridge bridge = FlashcardProgressBridge(
          flashcardModel: flashcardModel,
          progressController: spy,
          progressModel: progressModel,
          classId: 'cX',
        );

        _completeDeck(flashcardModel);
        flashcardModel.loadCards(_threeCards);

        expect(flashcardModel.getCurrentCard(), isNotNull);
        expect(flashcardModel.getRemainingCount(), 3);
        expect(progressModel.isClassComplete('cX'), isTrue);

        bridge.dispose();
      },
    );
  });

  group('CONTRACT-BridgeLifecycle', () {
    test(
      'CONTRACT-BridgeLifecycle: dispose stops listening and is idempotent',
      () {
        final DateTime fixedNow = DateTime.utc(2026, 3, 1);
        final FlashcardModel flashcardModel = FlashcardModel(
          FSRSScheduler(),
          clock: () => fixedNow,
        );
        final UserProgressModel progressModel = UserProgressModel(
          CompletionRulesEngine(),
          SyncQueueManager(_InstantFakeProgressSyncService()),
          _testOutline,
          clock: () => fixedNow,
        );
        final _SpyUserProgressController spy = _SpyUserProgressController()
          ..setModel(progressModel);

        progressModel.loadProgress('u1');
        flashcardModel.loadCards(_threeCards);
        final FlashcardProgressBridge bridge = FlashcardProgressBridge(
          flashcardModel: flashcardModel,
          progressController: spy,
          progressModel: progressModel,
          classId: 'cX',
        );

        bridge.dispose();
        _completeDeck(flashcardModel);

        expect(spy.calls, isEmpty);
        expect(() => bridge.dispose(), returnsNormally);
      },
    );
  });
}
