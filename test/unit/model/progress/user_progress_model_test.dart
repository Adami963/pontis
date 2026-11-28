import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/progress/completion_rules_engine.dart';
import 'package:pontis/src/model/progress/curriculum_outline.dart';
import 'package:pontis/src/model/progress/progress_sync_service.dart';
import 'package:pontis/src/model/progress/sync_queue_manager.dart';
import 'package:pontis/src/model/progress/user_progress_model.dart';

class FakeProgressSyncService implements ProgressSyncService {
  final List<List<SyncQueueItem>> received = <List<SyncQueueItem>>[];
  Completer<void>? gate;
  Object? errorToThrow;

  @override
  Future<void> pushRecords(List<SyncQueueItem> items) async {
    received.add(items);
    final Completer<void>? currentGate = gate;
    if (currentGate != null) {
      await currentGate.future;
    }
    final Object? error = errorToThrow;
    if (error != null) {
      throw error;
    }
  }
}

typedef ProgressSnapshot = ({
  String message,
  Object source,
  bool syncing,
  Exception? error,
  int pendingCount,
});

class SnapshotListener implements ModelListener {
  SnapshotListener(this.model);

  final UserProgressModel model;
  final List<ModelEvent> events = <ModelEvent>[];
  final List<ProgressSnapshot> snapshots = <ProgressSnapshot>[];

  @override
  void modelChanged(ModelEvent event) {
    events.add(event);
    snapshots.add((
      message: event.message,
      source: event.source,
      syncing: model.isSyncing(),
      error: model.getLastSyncError(),
      pendingCount: model.getPendingSyncCount(),
    ));
  }
}

TestAttempt makeAttempt(
  String id,
  String testId, {
  int score = 80,
  bool passed = true,
  String userId = 'u1',
}) {
  return TestAttempt(
    id: id,
    testId: testId,
    userId: userId,
    startedAt: DateTime.utc(2026, 3, 1),
    score: score,
    passed: passed,
  );
}

const CurriculumOutline _outline = CurriculumOutline(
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
            OutlineClass(id: 'c1', classType: 'flashcard', itemCount: 10),
            OutlineClass(id: 'c2', classType: 'fillInBlank', itemCount: 5),
          ],
        ),
        OutlineLesson(
          id: 'l2',
          classes: <OutlineClass>[
            OutlineClass(id: 'c3', classType: 'pronunciation', itemCount: 4),
          ],
        ),
      ],
    ),
    OutlineModule(
      id: 'm2',
      languageCode: 'fr',
      title: 'French 1',
      testId: 't2',
      lessons: <OutlineLesson>[
        OutlineLesson(
          id: 'l3',
          classes: <OutlineClass>[
            OutlineClass(id: 'c4', classType: 'flashcard', itemCount: 2),
          ],
        ),
      ],
    ),
    OutlineModule(
      id: 'm3',
      languageCode: 'es',
      title: 'Spanish 2',
      testId: 't3',
      lessons: <OutlineLesson>[
        OutlineLesson(
          id: 'l4',
          classes: <OutlineClass>[
            OutlineClass(id: 'c5', classType: 'flashcard', itemCount: 3),
          ],
        ),
      ],
    ),
  ],
);

void main() {
  late DateTime now;
  late FakeProgressSyncService service;
  late SyncQueueManager queue;
  late CompletionRulesEngine engine;
  late UserProgressModel model;
  late SnapshotListener listener;

  setUp(() {
    now = DateTime.utc(2026, 3, 1, 9);
    service = FakeProgressSyncService();
    queue = SyncQueueManager(service);
    engine = CompletionRulesEngine();
    model = UserProgressModel(engine, queue, _outline, clock: () => now);
    listener = SnapshotListener(model);
    model.addModelListener(listener);
  });

  group('CONTRACT-ProgressLoad', () {
    test(
      'CONTRACT-ProgressLoad: before load returns null progress, zero percents, incomplete class, and empty history',
      () {
        expect(model.getUserProgress(), isNull);
        expect(model.getModuleProgress('m1'), isNull);
        expect(model.getOverallPercent(), equals(0.0));
        expect(model.getLanguagePercent('es'), equals(0.0));
        expect(model.isClassComplete('c1'), isFalse);
        expect(model.getTestHistory(), isEmpty);
      },
    );

    test(
      'CONTRACT-ProgressLoad: after loadProgress initializes userId, ordered modules, zero percent, false testPassed, and null testResult',
      () {
        model.loadProgress('u1');

        final UserProgress? progress = model.getUserProgress();
        expect(progress, isNotNull);
        expect(progress!.userId, equals('u1'));
        expect(
          progress.moduleCompletions
              .map((ModuleCompletion m) => m.moduleId)
              .toList(),
          equals(<String>['m1', 'm2', 'm3']),
        );
        for (final ModuleCompletion module in progress.moduleCompletions) {
          expect(module.percentComplete, equals(0.0));
          expect(module.testPassed, isFalse);
          expect(module.testResult, isNull);
        }
      },
    );

    test(
      'CONTRACT-ProgressLoad: after load initializes ordered lessons with isComplete false and empty classes',
      () {
        model.loadProgress('u1');

        final ModuleCompletion m1 = model.getModuleProgress('m1')!;
        expect(
          m1.lessons.map((LessonCompletion l) => l.lessonId).toList(),
          equals(<String>['l1', 'l2']),
        );
        for (final LessonCompletion lesson in m1.lessons) {
          expect(lesson.isComplete, isFalse);
          expect(lesson.classes, isEmpty);
        }

        final ModuleCompletion m3 = model.getModuleProgress('m3')!;
        expect(
          m3.lessons.map((LessonCompletion l) => l.lessonId).toList(),
          equals(<String>['l4']),
        );
      },
    );

    test(
      'CONTRACT-ProgressLoad: getModuleProgress returns matching module or null for unknown id',
      () {
        model.loadProgress('u1');

        expect(model.getModuleProgress('m2')?.moduleId, equals('m2'));
        expect(model.getModuleProgress('nope'), isNull);
      },
    );

    test(
      'CONTRACT-ProgressLoad: loadProgress emits exactly one event with message loadProgress and source model',
      () {
        model.loadProgress('u1');

        expect(listener.events, hasLength(1));
        expect(listener.events.single.message, equals('loadProgress'));
        expect(listener.events.single.source, same(model));
      },
    );

    test(
      'CONTRACT-ProgressLoad: reloading the same user is a no-op with no new event and preserves progress',
      () {
        model.loadProgress('u1');
        model.recordClassProgress('c1', 10);
        final int eventsBefore = listener.events.length;

        model.loadProgress('u1');

        expect(listener.events.length, equals(eventsBefore));
        expect(model.isClassComplete('c1'), isTrue);
      },
    );

    test(
      'CONTRACT-ProgressLoad: loading a different user resets progress and test history and emits one event',
      () {
        model.loadProgress('u1');
        model.recordClassProgress('c1', 10);
        model.recordTestAttempt(makeAttempt('a1', 't1'));
        final int eventsBefore = listener.events.length;

        model.loadProgress('u2');

        expect(listener.events.length - eventsBefore, equals(1));
        expect(listener.events.last.message, equals('loadProgress'));
        expect(listener.events.last.source, same(model));
        expect(model.isClassComplete('c1'), isFalse);
        expect(model.getOverallPercent(), equals(0.0));
        expect(model.getTestHistory(), isEmpty);
        expect(model.getUserProgress()!.userId, equals('u2'));
      },
    );

    test(
      'CONTRACT-ProgressLoad: loading a different user preserves pending sync queue items',
      () {
        model.loadProgress('u1');
        model.recordClassProgress('c1', 10);

        model.loadProgress('u2');

        expect(model.getPendingSyncCount(), equals(1));
      },
    );
  });

  group('CONTRACT-ProgressPreconditions', () {
    test(
      'CONTRACT-ProgressPreconditions: recordClassProgress before load throws StateError with no event and nothing queued',
      () {
        expect(() => model.recordClassProgress('c1', 10), throwsStateError);
        expect(listener.events, isEmpty);
        expect(model.getPendingSyncCount(), equals(0));
      },
    );

    test(
      'CONTRACT-ProgressPreconditions: recordTestAttempt before load throws StateError',
      () {
        expect(
          () => model.recordTestAttempt(makeAttempt('a1', 't1')),
          throwsStateError,
        );
      },
    );

    test(
      'CONTRACT-ProgressPreconditions: recordClassProgress with unknown classId throws ArgumentError with no event and nothing queued',
      () {
        model.loadProgress('u1');
        final int eventsBefore = listener.events.length;

        expect(() => model.recordClassProgress('nope', 1), throwsArgumentError);
        expect(listener.events.length, equals(eventsBefore));
        expect(model.getPendingSyncCount(), equals(0));
      },
    );

    test(
      'CONTRACT-ProgressPreconditions: recordClassProgress with negative count throws ArgumentError',
      () {
        model.loadProgress('u1');

        expect(() => model.recordClassProgress('c1', -1), throwsArgumentError);
      },
    );

    test(
      'CONTRACT-ProgressPreconditions: recordTestAttempt with unknown testId throws ArgumentError',
      () {
        model.loadProgress('u1');

        expect(
          () => model.recordTestAttempt(makeAttempt('a1', 'tX')),
          throwsArgumentError,
        );
      },
    );

    test(
      'CONTRACT-ProgressPreconditions: recordTestAttempt for mismatched userId throws ArgumentError and leaves history empty',
      () {
        model.loadProgress('u1');

        expect(
          () => model.recordTestAttempt(makeAttempt('a1', 't1', userId: 'u2')),
          throwsArgumentError,
        );
        expect(model.getTestHistory(), isEmpty);
      },
    );
  });

  group('SRS-3.2.6.3-HCR-1', () {
    test(
      'SRS-3.2.6.3-HCR-1: flashcard class below itemCount stays incomplete with no new event and nothing queued',
      () {
        model.loadProgress('u1');
        final int eventsBefore = listener.events.length;

        model.recordClassProgress('c1', 9);

        expect(model.isClassComplete('c1'), isFalse);
        expect(listener.events.length, equals(eventsBefore));
        expect(model.getPendingSyncCount(), equals(0));
      },
    );

    test(
      'SRS-3.2.6.3-HCR-1: flashcard class reaching itemCount becomes complete and emits one recordClassProgress event',
      () {
        model.loadProgress('u1');
        final int eventsBefore = listener.events.length;

        model.recordClassProgress('c1', 10);

        expect(model.isClassComplete('c1'), isTrue);
        expect(listener.events.length - eventsBefore, equals(1));
        expect(listener.events.last.message, equals('recordClassProgress'));
      },
    );
  });

  group('SRS-3.2.6.3-HCR-2', () {
    test(
      'SRS-3.2.6.3-HCR-2: fill-in-the-blank class requires all exercises submitted before completion',
      () {
        model.loadProgress('u1');

        model.recordClassProgress('c2', 4);
        expect(model.isClassComplete('c2'), isFalse);

        model.recordClassProgress('c2', 5);
        expect(model.isClassComplete('c2'), isTrue);
      },
    );
  });

  group('SRS-3.2.6.3-HCR-3', () {
    test(
      'SRS-3.2.6.3-HCR-3: pronunciation class requires all phrases evaluated before completion',
      () {
        model.loadProgress('u1');

        model.recordClassProgress('c3', 3);
        expect(model.isClassComplete('c3'), isFalse);

        model.recordClassProgress('c3', 4);
        expect(model.isClassComplete('c3'), isTrue);
      },
    );
  });

  group('SRS-3.2.6.3-HCR-4', () {
    test(
      'SRS-3.2.6.3-HCR-4: completing one class of two leaves lesson incomplete and records ClassCompletion with clock timestamp',
      () {
        model.loadProgress('u1');

        model.recordClassProgress('c1', 10);

        final LessonCompletion l1 =
            model.getModuleProgress('m1')!.lessons.first;
        expect(l1.isComplete, isFalse);
        expect(l1.classes, hasLength(1));
        expect(l1.classes.single.classId, equals('c1'));
        expect(l1.classes.single.isComplete, isTrue);
        expect(l1.classes.single.completedAt, equals(now));
      },
    );

    test(
      'SRS-3.2.6.3-HCR-4: completing classes out of order completes lesson and stores classes in outline order',
      () {
        model.loadProgress('u1');

        model.recordClassProgress('c2', 5);
        model.recordClassProgress('c1', 10);

        final ModuleCompletion m1 = model.getModuleProgress('m1')!;
        expect(m1.lessons[0].isComplete, isTrue);
        expect(
          m1.lessons[0].classes
              .map((ClassCompletion c) => c.classId)
              .toList(),
          equals(<String>['c1', 'c2']),
        );
        expect(m1.lessons[1].isComplete, isFalse);
      },
    );
  });

  group('SRS-3.2.6.3-HCR-5', () {
    test(
      'SRS-3.2.6.3-HCR-5: passing module test with no classes complete sets testPassed true',
      () {
        model.loadProgress('u1');

        model.recordTestAttempt(makeAttempt('a1', 't1', passed: true));

        expect(model.getModuleProgress('m1')!.testPassed, isTrue);
      },
    );

    test(
      'SRS-3.2.6.3-HCR-5: failing module test attempt leaves testPassed false',
      () {
        model.loadProgress('u1');

        model.recordTestAttempt(
          makeAttempt('a1', 't1', score: 40, passed: false),
        );

        expect(model.getModuleProgress('m1')!.testPassed, isFalse);
      },
    );

    test(
      'SRS-3.2.6.3-HCR-5: testPassed stays true after a subsequent failing attempt',
      () {
        model.loadProgress('u1');

        model.recordTestAttempt(makeAttempt('a1', 't1', passed: true));
        model.recordTestAttempt(
          makeAttempt('a2', 't1', score: 40, passed: false),
        );

        expect(model.getModuleProgress('m1')!.testPassed, isTrue);
      },
    );
  });

  group('CONTRACT-StickyCompletion', () {
    test(
      'CONTRACT-StickyCompletion: completed class remains complete with unchanged completedAt, no new event, and unchanged queue',
      () {
        model.loadProgress('u1');
        final DateTime completedTime = now;
        model.recordClassProgress('c1', 10);

        now = now.add(const Duration(hours: 1));
        final int eventsBefore = listener.events.length;

        model.recordClassProgress('c1', 3);

        expect(model.isClassComplete('c1'), isTrue);
        expect(
          model
              .getModuleProgress('m1')!
              .lessons
              .first
              .classes
              .single
              .completedAt,
          equals(completedTime),
        );
        expect(listener.events.length, equals(eventsBefore));
        expect(model.getPendingSyncCount(), equals(1));
      },
    );
  });

  group('SRS-3.2.6.3-PDV-1', () {
    test(
      'SRS-3.2.6.3-PDV-1: completing one class updates module, overall, and language percentages without rounding',
      () {
        model.loadProgress('u1');

        model.recordClassProgress('c1', 10);

        expect(
          model.getModuleProgress('m1')!.percentComplete,
          closeTo(25.0, 1e-9),
        );
        expect(model.getOverallPercent(), closeTo(12.5, 1e-9));
        expect(model.getLanguagePercent('es'), closeTo(100 / 6, 1e-9));
        expect(model.getLanguagePercent('fr'), closeTo(0.0, 1e-9));
        expect(model.getLanguagePercent('de'), closeTo(0.0, 1e-9));
      },
    );

    test(
      'SRS-3.2.6.3-PDV-1: passing module test alone contributes one unit to module and overall percentages',
      () {
        model.loadProgress('u1');

        model.recordTestAttempt(makeAttempt('a1', 't1'));

        expect(
          model.getModuleProgress('m1')!.percentComplete,
          closeTo(25.0, 1e-9),
        );
        expect(model.getOverallPercent(), closeTo(12.5, 1e-9));
      },
    );

    test(
      'SRS-3.2.6.3-PDV-1: completing all classes and test in m2 reaches 100 percent for m2 and French',
      () {
        model.loadProgress('u1');

        model.recordClassProgress('c4', 2);
        model.recordTestAttempt(makeAttempt('a1', 't2'));

        expect(
          model.getModuleProgress('m2')!.percentComplete,
          closeTo(100.0, 1e-9),
        );
        expect(model.getLanguagePercent('fr'), closeTo(100.0, 1e-9));
        expect(model.getOverallPercent(), closeTo(25.0, 1e-9));
        expect(model.getLanguagePercent('es'), closeTo(0.0, 1e-9));
      },
    );

    test(
      'SRS-3.2.6.3-PDV-1: completing all three classes in m1 without test yields 75 percent and incomplete module test',
      () {
        model.loadProgress('u1');

        model.recordClassProgress('c1', 10);
        model.recordClassProgress('c2', 5);
        model.recordClassProgress('c3', 4);

        final ModuleCompletion m1 = model.getModuleProgress('m1')!;
        expect(m1.percentComplete, closeTo(75.0, 1e-9));
        expect(m1.lessons[0].isComplete, isTrue);
        expect(m1.lessons[1].isComplete, isTrue);
        expect(m1.testPassed, isFalse);
      },
    );
  });

  group('SRS-3.2.6.3-MLT-1', () {
    test(
      'SRS-3.2.6.3-MLT-1: progress aggregates across multiple modules of the same language while keeping other languages independent',
      () {
        model.loadProgress('u1');

        model.recordClassProgress('c1', 10);
        model.recordClassProgress('c5', 3);

        expect(
          model.getModuleProgress('m3')!.percentComplete,
          closeTo(50.0, 1e-9),
        );
        expect(
          model.getModuleProgress('m1')!.percentComplete,
          closeTo(25.0, 1e-9),
        );
        expect(model.getLanguagePercent('es'), closeTo(200 / 6, 1e-9));
        expect(model.getLanguagePercent('fr'), closeTo(0.0, 1e-9));
      },
    );
  });

  group('SRS-3.2.6.3-MTH-1', () {
    test(
      'SRS-3.2.6.3-MTH-1: getTestHistory preserves identical TestAttempt instances in submission order',
      () {
        model.loadProgress('u1');
        final TestAttempt a1 = makeAttempt('a1', 't1');
        final TestAttempt a2 = makeAttempt('a2', 't2');
        final TestAttempt a3 = makeAttempt('a3', 't1');

        model.recordTestAttempt(a1);
        model.recordTestAttempt(a2);
        model.recordTestAttempt(a3);

        final List<TestAttempt> history = model.getTestHistory();
        expect(history, hasLength(3));
        expect(history[0], same(a1));
        expect(history[1], same(a2));
        expect(history[2], same(a3));
      },
    );

    test(
      'SRS-3.2.6.3-MTH-1: getTestHistory returns an unmodifiable snapshot',
      () {
        model.loadProgress('u1');
        final TestAttempt a1 = makeAttempt('a1', 't1');
        final TestAttempt a2 = makeAttempt('a2', 't2');

        model.recordTestAttempt(a1);
        final List<TestAttempt> before = model.getTestHistory();

        expect(() => before.add(a2), throwsUnsupportedError);

        model.recordTestAttempt(a2);
        expect(before, hasLength(1));
      },
    );

    test(
      'SRS-3.2.6.3-MTH-1: tracks bestScore and attempt count per module test independently',
      () {
        model.loadProgress('u1');

        model.recordTestAttempt(
          makeAttempt('a1', 't1', score: 60, passed: false),
        );
        model.recordTestAttempt(
          makeAttempt('a2', 't1', score: 40, passed: false),
        );

        final TestResult? m1Result = model.getModuleProgress('m1')!.testResult;
        expect(m1Result, isNotNull);
        expect(m1Result!.testId, equals('t1'));
        expect(m1Result.bestScore, equals(60));
        expect(m1Result.attempts, equals(2));
        expect(model.getModuleProgress('m2')!.testResult, isNull);
      },
    );

    test(
      'SRS-3.2.6.3-MTH-1: failing test attempt emits one event with message recordTestAttempt and source model',
      () {
        model.loadProgress('u1');
        final int eventsBefore = listener.events.length;

        model.recordTestAttempt(
          makeAttempt('a1', 't1', score: 40, passed: false),
        );

        expect(listener.events.length - eventsBefore, equals(1));
        expect(listener.events.last.message, equals('recordTestAttempt'));
        expect(listener.events.last.source, same(model));
      },
    );
  });

  group('SRS-3.2.6.3-OPS-1', () {
    test(
      'SRS-3.2.6.3-OPS-1: completing a class enqueues one SyncQueueItem with deterministic id and clock timestamps',
      () {
        model.loadProgress('u1');

        model.recordClassProgress('c1', 10);

        final List<SyncQueueItem> pending = queue.getPendingItems();
        expect(pending, hasLength(1));

        final SyncQueueItem item = pending.single;
        final String expectedId = 'u1_class_c1_${now.microsecondsSinceEpoch}';
        expect(item.id, equals(expectedId));
        expect(item.createdAt, equals(now));
        expect(item.retryCount, equals(0));
        expect(item.record.id, equals(expectedId));
        expect(item.record.userId, equals('u1'));
        expect(item.record.entityId, equals('c1'));
        expect(item.record.entityType, equals('class'));
        expect(item.record.status, equals('complete'));
        expect(item.record.timestamp, equals(now));
      },
    );

    test(
      'SRS-3.2.6.3-OPS-1: incomplete class progress enqueues nothing',
      () {
        model.loadProgress('u1');

        model.recordClassProgress('c1', 9);

        expect(queue.getPendingItems(), isEmpty);
      },
    );

    test(
      'SRS-3.2.6.3-OPS-1: test attempts enqueue testAttempt records with passed and failed statuses',
      () {
        model.loadProgress('u1');

        model.recordTestAttempt(makeAttempt('a1', 't1', passed: true));
        model.recordTestAttempt(
          makeAttempt('a2', 't1', score: 40, passed: false),
        );

        final List<SyncQueueItem> pending = queue.getPendingItems();
        expect(pending, hasLength(2));
        expect(
          pending.map((SyncQueueItem i) => i.record.entityType).toList(),
          equals(<String>['testAttempt', 'testAttempt']),
        );
        expect(
          pending.map((SyncQueueItem i) => i.record.entityId).toList(),
          equals(<String>['a1', 'a2']),
        );
        expect(
          pending.map((SyncQueueItem i) => i.record.status).toList(),
          equals(<String>['passed', 'failed']),
        );
      },
    );

    test(
      'SRS-3.2.6.3-OPS-1: getPendingSyncCount matches queue pending length',
      () {
        model.loadProgress('u1');

        model.recordClassProgress('c1', 10);
        model.recordTestAttempt(makeAttempt('a1', 't1'));

        expect(model.getPendingSyncCount(), equals(2));
        expect(queue.getPendingItems(), hasLength(2));
      },
    );
  });

  group('SRS-3.2.6.3-OPS-2', () {
    test(
      'SRS-3.2.6.3-OPS-2: syncPendingProgress on empty queue is a no-op with no service call or event',
      () async {
        model.loadProgress('u1');
        final int eventsBefore = listener.events.length;

        await model.syncPendingProgress();

        expect(service.received, isEmpty);
        expect(listener.events.length, equals(eventsBefore));
        expect(model.isSyncing(), isFalse);
      },
    );

    test(
      'SRS-3.2.6.3-OPS-2: successful sync emits two syncPendingProgress events reflecting busy transition and clears queue',
      () async {
        model.loadProgress('u1');
        model.recordClassProgress('c1', 10);
        final int eventsBefore = listener.events.length;

        await model.syncPendingProgress();

        final List<ModelEvent> newEvents = listener.events.sublist(eventsBefore);
        final List<ProgressSnapshot> newSnapshots =
            listener.snapshots.sublist(eventsBefore);
        expect(newEvents, hasLength(2));
        expect(
          newEvents.map((ModelEvent e) => e.message).toList(),
          equals(<String>['syncPendingProgress', 'syncPendingProgress']),
        );
        expect(newSnapshots[0].syncing, isTrue);
        expect(newSnapshots[0].error, isNull);
        expect(newSnapshots[1].syncing, isFalse);
        expect(newSnapshots[1].pendingCount, equals(0));
        expect(service.received, hasLength(1));
      },
    );

    test(
      'SRS-3.2.6.3-OPS-2: concurrent syncPendingProgress while busy is a no-op until active sync finishes',
      () async {
        model.loadProgress('u1');
        model.recordClassProgress('c1', 10);
        final int eventsBefore = listener.events.length;
        final Completer<void> gate = Completer<void>();
        addTearDown(() {
          if (!gate.isCompleted) {
            gate.complete();
          }
        });
        service.gate = gate;

        final Future<void> first = model.syncPendingProgress();
        await Future<void>.delayed(Duration.zero);

        expect(model.isSyncing(), isTrue);
        await model.syncPendingProgress();
        expect(service.received, hasLength(1));
        expect(listener.events.length - eventsBefore, equals(1));

        gate.complete();
        await first;

        expect(listener.events.length - eventsBefore, equals(2));
      },
    );

    test(
      'SRS-3.2.6.3-OPS-2: SyncNetworkException is recorded in getLastSyncError and completes normally with item still pending',
      () async {
        model.loadProgress('u1');
        model.recordClassProgress('c1', 10);
        const SyncNetworkException error =
            SyncNetworkException('progress', 'offline');
        service.errorToThrow = error;
        final int eventsBefore = listener.events.length;

        await expectLater(model.syncPendingProgress(), completes);

        expect(model.getLastSyncError(), same(error));
        expect(model.isSyncing(), isFalse);
        expect(model.getPendingSyncCount(), equals(1));
        expect(listener.events.length - eventsBefore, equals(2));
      },
    );

    test(
      'SRS-3.2.6.3-OPS-2: subsequent sync clears previous error immediately while syncing and leaves queue empty on success',
      () async {
        model.loadProgress('u1');
        model.recordClassProgress('c1', 10);
        service.errorToThrow =
            const SyncNetworkException('progress', 'offline');
        await model.syncPendingProgress();

        service.errorToThrow = null;
        final Completer<void> gate = Completer<void>();
        addTearDown(() {
          if (!gate.isCompleted) {
            gate.complete();
          }
        });
        service.gate = gate;

        final Future<void> retry = model.syncPendingProgress();
        await Future<void>.delayed(Duration.zero);

        expect(model.isSyncing(), isTrue);
        expect(model.getLastSyncError(), isNull);

        gate.complete();
        await retry;

        expect(model.getLastSyncError(), isNull);
        expect(model.getPendingSyncCount(), equals(0));
      },
    );

    test(
      'SRS-3.2.6.3-OPS-2: non-Exception Error propagates unchanged while resetting syncing state and emitting two events',
      () async {
        model.loadProgress('u1');
        model.recordClassProgress('c1', 10);
        final StateError error = StateError('backend bug');
        service.errorToThrow = error;
        final int eventsBefore = listener.events.length;

        await expectLater(
          model.syncPendingProgress(),
          throwsA(same(error)),
        );

        expect(model.isSyncing(), isFalse);
        expect(model.getLastSyncError(), isNull);
        expect(listener.events.length - eventsBefore, equals(2));
      },
    );

    test(
      'SRS-3.2.6.3-OPS-2: syncPendingProgress pushes directly enqueued items even before loadProgress',
      () async {
        queue.enqueue(
          SyncQueueItem(
            id: 'u1_class_c1_${now.microsecondsSinceEpoch}',
            record: ProgressRecord(
              id: 'u1_class_c1_${now.microsecondsSinceEpoch}',
              userId: 'u1',
              entityId: 'c1',
              entityType: 'class',
              status: 'complete',
              timestamp: now,
            ),
            createdAt: now,
          ),
        );

        await model.syncPendingProgress();

        expect(service.received, hasLength(1));
        expect(model.getPendingSyncCount(), equals(0));
      },
    );
  });
}
