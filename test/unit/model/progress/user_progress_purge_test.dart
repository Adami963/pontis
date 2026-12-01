import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/progress/completion_rules_engine.dart';
import 'package:pontis/src/model/progress/curriculum_outline.dart';
import 'package:pontis/src/model/progress/progress_sync_service.dart';
import 'package:pontis/src/model/progress/sync_queue_manager.dart';
import 'package:pontis/src/model/progress/user_progress_model.dart';

DateTime _fixedClock() => DateTime.utc(2026, 6, 1);

const CurriculumOutline _unitOutline = CurriculumOutline(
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
            OutlineClass(id: 'c1', classType: 'flashcard', itemCount: 1),
            OutlineClass(id: 'c2', classType: 'flashcard', itemCount: 1),
          ],
        ),
      ],
    ),
  ],
);

class _FakeProgressSyncService implements ProgressSyncService {
  final List<List<({String id, String userId})>> pushedBatches =
      <List<({String id, String userId})>>[];
  Completer<void>? gate;
  Object? errorToThrow;

  @override
  Future<void> pushRecords(List<SyncQueueItem> items) async {
    pushedBatches.add(
      items
          .map(
            (SyncQueueItem item) => (id: item.id, userId: item.record.userId),
          )
          .toList(),
    );
    final Completer<void>? activeGate = gate;
    if (activeGate != null) {
      await activeGate.future;
    }
    final Object? error = errorToThrow;
    if (error != null) {
      throw error;
    }
  }
}

class _RecordingListener implements ModelListener {
  final List<String> messages = <String>[];

  @override
  void modelChanged(ModelEvent event) {
    messages.add(event.message);
  }
}

SyncQueueItem _makeItem(String id, String userId) {
  final DateTime t = _fixedClock();
  return SyncQueueItem(
    id: id,
    record: ProgressRecord(
      id: 'rec_$id',
      userId: userId,
      entityId: 'c1',
      entityType: 'class',
      status: 'complete',
      timestamp: t,
    ),
    createdAt: t,
  );
}

TestAttempt _makeAttempt({
  String id = 'a1',
  String testId = 't1',
  String userId = 'u1',
  int score = 100,
  bool passed = true,
}) {
  return TestAttempt(
    id: id,
    testId: testId,
    userId: userId,
    startedAt: _fixedClock(),
    score: score,
    passed: passed,
  );
}

void main() {
  group('sync queue discard', () {
    late _FakeProgressSyncService service;
    late SyncQueueManager manager;

    setUp(() {
      service = _FakeProgressSyncService();
      manager = SyncQueueManager(service);
    });

    test(
      "CONTRACT-P7-H1: discardUserItems removes only the given user's items, keeps the others in order and returns the count",
      () {
        manager.enqueue(_makeItem('a', 'u1'));
        manager.enqueue(_makeItem('b', 'u2'));
        manager.enqueue(_makeItem('c', 'u1'));
        manager.enqueue(_makeItem('d', 'u2'));

        final int removed = manager.discardUserItems('u1');

        expect(removed, equals(2));
        expect(
          manager.getPendingItems().map((SyncQueueItem i) => i.id).toList(),
          equals(<String>['b', 'd']),
        );
      },
    );

    test(
      'CONTRACT-P7-H2: discardUserItems with no matching items returns 0 and leaves the queue unchanged; a blank userId throws ArgumentError',
      () {
        manager.enqueue(_makeItem('a', 'u1'));

        expect(manager.discardUserItems('u9'), equals(0));
        expect(
          manager.getPendingItems().map((SyncQueueItem i) => i.id).toList(),
          equals(<String>['a']),
        );

        expect(() => manager.discardUserItems(''), throwsArgumentError);
        expect(() => manager.discardUserItems('   '), throwsArgumentError);
        expect(
          manager.getPendingItems().map((SyncQueueItem i) => i.id).toList(),
          equals(<String>['a']),
        );
      },
    );

    test(
      'CONTRACT-P7-H3: items discarded during a successful in-flight flush are not resurrected and items enqueued during the push stay pending',
      () async {
        final Completer<void> gate = Completer<void>();
        addTearDown(() {
          if (!gate.isCompleted) {
            gate.complete();
          }
        });
        service.gate = gate;
        manager.enqueue(_makeItem('a', 'u1'));
        manager.enqueue(_makeItem('b', 'u2'));

        final Future<void> flushFuture = manager.flushQueue();
        expect(manager.discardUserItems('u1'), equals(1));
        manager.enqueue(_makeItem('c', 'u2'));

        gate.complete();
        await flushFuture;

        expect(
          manager.getPendingItems().map((SyncQueueItem i) => i.id).toList(),
          equals(<String>['c']),
        );
        expect(
          service.pushedBatches.single
              .map((({String id, String userId}) item) => item.id)
              .toList(),
          equals(<String>['a', 'b']),
        );
      },
    );

    test(
      'CONTRACT-P7-H4: on a failed in-flight flush only surviving batch items get retryCount + 1 and the error is rethrown',
      () async {
        final Completer<void> gate = Completer<void>();
        addTearDown(() {
          if (!gate.isCompleted) {
            gate.complete();
          }
        });
        const SyncNetworkException error = SyncNetworkException(
          'progress',
          'offline',
        );
        service.gate = gate;
        manager.enqueue(_makeItem('a', 'u1'));
        manager.enqueue(_makeItem('b', 'u2'));

        final Future<void> flushFuture = manager.flushQueue();
        manager.discardUserItems('u1');
        manager.enqueue(_makeItem('c', 'u2'));

        service.errorToThrow = error;
        final Future<void> expectation = expectLater(
          flushFuture,
          throwsA(same(error)),
        );
        gate.complete();
        await expectation;

        final List<SyncQueueItem> pending = manager.getPendingItems();
        expect(
          pending.map((SyncQueueItem i) => i.id).toList(),
          equals(<String>['b', 'c']),
        );
        expect(
          pending.map((SyncQueueItem i) => i.retryCount).toList(),
          equals(<int>[1, 0]),
        );
      },
    );
  });

  group('progress purge', () {
    late _FakeProgressSyncService service;
    late SyncQueueManager queue;
    late UserProgressModel model;
    late _RecordingListener listener;

    setUp(() {
      service = _FakeProgressSyncService();
      queue = SyncQueueManager(service);
      model = UserProgressModel(
        CompletionRulesEngine(),
        queue,
        _unitOutline,
        clock: _fixedClock,
      );
      listener = _RecordingListener();
    });

    test(
      'SRS-3.2.5.3-ADE-4: purgeUserData for the loaded user clears progress, history, sync queue items and last sync error with one purgeUserData event',
      () async {
        model.loadProgress('u1');
        model.recordClassProgress('c1', 1);
        model.recordTestAttempt(_makeAttempt());
        service.errorToThrow = const SyncNetworkException(
          'progress',
          'offline',
        );
        await model.syncPendingProgress();
        expect(model.getLastSyncError(), isNotNull);
        expect(model.getPendingSyncCount(), equals(2));

        model.addModelListener(listener);
        model.purgeUserData('u1');

        expect(listener.messages, equals(<String>['purgeUserData']));
        expect(model.getUserProgress(), isNull);
        expect(model.getPendingSyncCount(), equals(0));
        expect(model.getTestHistory(), isEmpty);
        expect(model.isClassComplete('c1'), isFalse);
        expect(model.getOverallPercent(), equals(0.0));
        expect(model.getTestLock('t1'), isNotNull);
        expect(model.getLastSyncError(), isNull);
        expect(model.isSyncing(), isFalse);
      },
    );

    test(
      "CONTRACT-P7-H5: purgeUserData for a user who is not loaded discards only that user's queued items and keeps the loaded user's progress",
      () async {
        model.loadProgress('u1');
        model.recordClassProgress('c1', 1);
        model.loadProgress('u2');
        model.recordClassProgress('c2', 1);
        expect(model.getPendingSyncCount(), equals(2));

        model.addModelListener(listener);
        model.purgeUserData('u1');

        expect(listener.messages, equals(<String>['purgeUserData']));
        expect(model.getPendingSyncCount(), equals(1));
        expect(model.getUserProgress()!.userId, equals('u2'));
        expect(model.isClassComplete('c2'), isTrue);

        await model.syncPendingProgress();
        expect(
          service.pushedBatches.single
              .map((({String id, String userId}) item) => item.userId)
              .toList(),
          equals(<String>['u2']),
        );
      },
    );

    test(
      'CONTRACT-P7-H6: purgeUserData with nothing to purge emits no event and changes nothing',
      () {
        model.addModelListener(listener);
        model.purgeUserData('u1');

        expect(listener.messages, isEmpty);
        expect(model.getUserProgress(), isNull);
        expect(model.getPendingSyncCount(), equals(0));

        model.loadProgress('u2');
        model.recordClassProgress('c1', 1);
        listener.messages.clear();

        model.purgeUserData('u1');

        expect(listener.messages, isEmpty);
        expect(model.getPendingSyncCount(), equals(1));
        expect(model.getUserProgress()!.userId, equals('u2'));
      },
    );

    test(
      'CONTRACT-P7-H7: after purgeUserData the same user can load again and starts with empty progress',
      () {
        model.loadProgress('u1');
        model.recordClassProgress('c1', 1);
        model.purgeUserData('u1');

        model.addModelListener(listener);
        model.loadProgress('u1');

        expect(listener.messages, equals(<String>['loadProgress']));
        expect(model.getUserProgress()!.userId, equals('u1'));
        expect(model.isClassComplete('c1'), isFalse);
        expect(model.getTestHistory(), isEmpty);
        expect(model.getPendingSyncCount(), equals(0));
      },
    );

    test(
      'CONTRACT-P7-H8: purgeUserData during an in-flight sync clears progress at once and the completed push leaves nothing pending',
      () async {
        final Completer<void> gate = Completer<void>();
        addTearDown(() {
          if (!gate.isCompleted) {
            gate.complete();
          }
        });
        service.gate = gate;
        model.loadProgress('u1');
        model.recordClassProgress('c1', 1);
        model.recordClassProgress('c2', 1);
        expect(model.getPendingSyncCount(), equals(2));

        final Future<void> syncFuture = model.syncPendingProgress();
        expect(model.isSyncing(), isTrue);

        model.purgeUserData('u1');
        expect(model.getUserProgress(), isNull);
        expect(model.getPendingSyncCount(), equals(0));

        gate.complete();
        await syncFuture;

        expect(model.getPendingSyncCount(), equals(0));
        expect(model.isSyncing(), isFalse);
        expect(model.getLastSyncError(), isNull);
      },
    );

    test(
      'CONTRACT-P7-H9: purgeUserData with a blank userId throws ArgumentError and emits no event',
      () {
        model.loadProgress('u1');
        model.recordClassProgress('c1', 1);
        model.addModelListener(listener);

        expect(() => model.purgeUserData(''), throwsArgumentError);
        expect(() => model.purgeUserData('   '), throwsArgumentError);
        expect(listener.messages, isEmpty);
        expect(model.getPendingSyncCount(), equals(1));
        expect(model.getUserProgress()!.userId, equals('u1'));
      },
    );
  });
}
