import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/progress/progress_sync_service.dart';
import 'package:pontis/src/model/progress/sync_queue_manager.dart';

class FakeProgressSyncService implements ProgressSyncService {
  final List<List<SyncQueueItem>> received = <List<SyncQueueItem>>[];
  final List<List<SyncQueueItem>> receivedAtCall = <List<SyncQueueItem>>[];
  Completer<void>? gate;
  Object? errorToThrow;

  @override
  Future<void> pushRecords(List<SyncQueueItem> items) async {
    received.add(items);
    receivedAtCall.add(List<SyncQueueItem>.of(items));
    final Completer<void>? g = gate;
    if (g != null) await g.future;
    final Object? e = errorToThrow;
    if (e != null) throw e;
  }
}

SyncQueueItem makeItem(String n, {int retryCount = 0}) => SyncQueueItem(
      id: 'q$n',
      record: ProgressRecord(
        id: 'r$n',
        userId: 'u1',
        entityId: 'c$n',
        entityType: 'class',
        status: 'complete',
        timestamp: DateTime.utc(2026, 1, 1),
      ),
      createdAt: DateTime.utc(2026, 1, 1, 0, 0, int.parse(n)),
      retryCount: retryCount,
    );

void main() {
  late FakeProgressSyncService service;
  late SyncQueueManager manager;
  late SyncQueueItem a;
  late SyncQueueItem b;
  late SyncQueueItem c;

  setUp(() {
    service = FakeProgressSyncService();
    manager = SyncQueueManager(service);
    a = makeItem('1');
    b = makeItem('2');
    c = makeItem('3');
  });

  group('SRS-3.2.6.3-OPS-1', () {
    test('SRS-3.2.6.3-OPS-1: fresh manager getPendingItems() is empty', () {
      expect(manager.getPendingItems(), isEmpty);
    });

    test(
      'SRS-3.2.6.3-OPS-1: after enqueue a, b, c, getPendingItems() equals [a, b, c] with identical instances',
      () {
        manager.enqueue(a);
        manager.enqueue(b);
        manager.enqueue(c);

        final List<SyncQueueItem> pending = manager.getPendingItems();
        expect(pending, equals(<SyncQueueItem>[a, b, c]));
        expect(pending[0], same(a));
        expect(pending[1], same(b));
        expect(pending[2], same(c));
      },
    );

    test(
      'SRS-3.2.6.3-OPS-1: enqueue a and b makes zero service calls',
      () {
        manager.enqueue(a);
        manager.enqueue(b);

        expect(service.received, isEmpty);
      },
    );
  });

  group('CONTRACT-PendingSnapshot', () {
    test(
      'CONTRACT-PendingSnapshot: getPendingItems().add(c) throws UnsupportedError',
      () {
        manager.enqueue(a);

        expect(() => manager.getPendingItems().add(c), throwsUnsupportedError);
      },
    );

    test(
      'CONTRACT-PendingSnapshot: snapshot returned before enqueue(b) retains length 1 while new snapshot has length 2',
      () {
        manager.enqueue(a);
        final List<SyncQueueItem> before = manager.getPendingItems();

        manager.enqueue(b);

        expect(before, hasLength(1));
        expect(manager.getPendingItems(), hasLength(2));
      },
    );
  });

  group('CONTRACT-EmptyFlush', () {
    test(
      'CONTRACT-EmptyFlush: flushQueue() on an empty queue completes normally without calling service',
      () async {
        await expectLater(manager.flushQueue(), completes);
        expect(service.received, isEmpty);
      },
    );
  });

  group('SRS-3.2.6.3-OPS-2', () {
    test(
      'SRS-3.2.6.3-OPS-2: flushQueue() pushes [a, b] once and clears pending items',
      () async {
        manager.enqueue(a);
        manager.enqueue(b);

        await manager.flushQueue();

        expect(service.received, hasLength(1));
        expect(service.received.single, equals(<SyncQueueItem>[a, b]));
        expect(manager.getPendingItems(), isEmpty);
      },
    );

    test(
      'SRS-3.2.6.3-OPS-2: flushQueue() completes only after service future completes and keeps items pending until then',
      () async {
        final Completer<void> gate = Completer<void>();
        service.gate = gate;
        manager.enqueue(a);
        manager.enqueue(b);

        bool completed = false;
        final Future<void> future = manager.flushQueue().then((_) {
          completed = true;
        });
        await Future<void>.delayed(Duration.zero);

        expect(completed, isFalse);
        expect(manager.getPendingItems(), equals(<SyncQueueItem>[a, b]));

        gate.complete();
        await future;

        expect(completed, isTrue);
        expect(manager.getPendingItems(), isEmpty);
      },
    );

    test(
      'SRS-3.2.6.3-OPS-2: after a successful flush of [a], enqueue b and flush again pushes [b] and clears pending',
      () async {
        manager.enqueue(a);
        await manager.flushQueue();

        manager.enqueue(b);
        await manager.flushQueue();

        expect(service.received, hasLength(2));
        expect(service.received[1], equals(<SyncQueueItem>[b]));
        expect(manager.getPendingItems(), isEmpty);
      },
    );
  });

  group('CONTRACT-SyncSnapshot', () {
    test(
      'CONTRACT-SyncSnapshot: items enqueued during an in-flight push remain pending after flush completes',
      () async {
        final Completer<void> gate = Completer<void>();
        service.gate = gate;
        manager.enqueue(a);
        manager.enqueue(b);

        final Future<void> future = manager.flushQueue();
        await Future<void>.delayed(Duration.zero);
        manager.enqueue(c);
        gate.complete();
        await future;

        expect(manager.getPendingItems(), equals(<SyncQueueItem>[c]));
      },
    );

    test(
      'CONTRACT-SyncSnapshot: pushed list snapshot passed to service does not grow when c is enqueued mid-push',
      () async {
        final Completer<void> gate = Completer<void>();
        service.gate = gate;
        manager.enqueue(a);
        manager.enqueue(b);

        final Future<void> future = manager.flushQueue();
        await Future<void>.delayed(Duration.zero);
        manager.enqueue(c);
        gate.complete();
        await future;

        expect(service.received.single, hasLength(2));
        expect(service.received.single, equals(service.receivedAtCall.single));
      },
    );
  });

  group('CONTRACT-SyncRetry', () {
    test(
      'CONTRACT-SyncRetry: failed flush throws the same SyncNetworkException instance',
      () async {
        const SyncNetworkException error =
            SyncNetworkException('progress', 'offline');
        service.errorToThrow = error;
        manager.enqueue(a);
        manager.enqueue(b);

        await expectLater(manager.flushQueue(), throwsA(same(error)));
      },
    );

    test(
      'CONTRACT-SyncRetry: after failure, pending items are replaced in place with copies having retryCount 1',
      () async {
        const SyncNetworkException error =
            SyncNetworkException('progress', 'offline');
        service.errorToThrow = error;
        manager.enqueue(a);
        manager.enqueue(b);

        await expectLater(manager.flushQueue(), throwsA(same(error)));

        final List<SyncQueueItem> pending = manager.getPendingItems();
        expect(pending, hasLength(2));
        expect(pending[0].id, equals(a.id));
        expect(pending[0].record, same(a.record));
        expect(pending[0].createdAt, equals(a.createdAt));
        expect(pending[0].retryCount, equals(1));
        expect(pending[0], isNot(same(a)));
        expect(pending[1].id, equals(b.id));
        expect(pending[1].record, same(b.record));
        expect(pending[1].createdAt, equals(b.createdAt));
        expect(pending[1].retryCount, equals(1));
        expect(pending[1], isNot(same(b)));
      },
    );

    test(
      'CONTRACT-SyncRetry: after failure, pending ids remain in original order',
      () async {
        const SyncNetworkException error =
            SyncNetworkException('progress', 'offline');
        service.errorToThrow = error;
        manager.enqueue(a);
        manager.enqueue(b);

        await expectLater(manager.flushQueue(), throwsA(same(error)));

        expect(
          manager
              .getPendingItems()
              .map((SyncQueueItem item) => item.id)
              .toList(),
          equals(<String>['q1', 'q2']),
        );
      },
    );

    test(
      'CONTRACT-SyncRetry: item enqueued during failed push stays after retried items untouched',
      () async {
        final Completer<void> gate = Completer<void>();
        const SyncNetworkException error =
            SyncNetworkException('progress', 'offline');
        service.gate = gate;
        service.errorToThrow = error;
        manager.enqueue(a);
        manager.enqueue(b);

        final Future<void> future = manager.flushQueue();
        await Future<void>.delayed(Duration.zero);
        manager.enqueue(c);
        final Future<void> expectation = expectLater(
          future,
          throwsA(same(error)),
        );
        gate.complete();
        await expectation;

        final List<SyncQueueItem> pending = manager.getPendingItems();
        expect(
          pending.map((SyncQueueItem item) => item.id).toList(),
          equals(<String>['q1', 'q2', 'q3']),
        );
        expect(pending[2], same(c));
        expect(pending[2].retryCount, equals(0));
      },
    );

    test(
      'CONTRACT-SyncRetry: two consecutive failed flushes increment retryCount to 2',
      () async {
        const SyncNetworkException error =
            SyncNetworkException('progress', 'offline');
        service.errorToThrow = error;
        manager.enqueue(a);

        await expectLater(manager.flushQueue(), throwsA(same(error)));
        await expectLater(manager.flushQueue(), throwsA(same(error)));

        expect(manager.getPendingItems().single.retryCount, equals(2));
      },
    );

    test(
      'CONTRACT-SyncRetry: item with retryCount 3 has retryCount 4 after one failed flush',
      () async {
        const SyncNetworkException error =
            SyncNetworkException('progress', 'offline');
        service.errorToThrow = error;
        manager.enqueue(makeItem('1', retryCount: 3));

        await expectLater(manager.flushQueue(), throwsA(same(error)));

        expect(manager.getPendingItems().single.retryCount, equals(4));
      },
    );

    test(
      'CONTRACT-SyncRetry: successful flush after failure sends retryCount 1 and clears pending',
      () async {
        const SyncNetworkException error =
            SyncNetworkException('progress', 'offline');
        service.errorToThrow = error;
        manager.enqueue(a);

        await expectLater(manager.flushQueue(), throwsA(same(error)));

        service.errorToThrow = null;
        await manager.flushQueue();

        expect(service.received[1].single.retryCount, equals(1));
        expect(service.received[1].single.id, equals('q1'));
        expect(manager.getPendingItems(), isEmpty);
      },
    );

    test(
      'CONTRACT-SyncRetry: non-Exception StateError rethrows same instance and increments retryCount',
      () async {
        final StateError error = StateError('backend bug');
        service.errorToThrow = error;
        manager.enqueue(a);

        await expectLater(manager.flushQueue(), throwsA(same(error)));

        expect(manager.getPendingItems().single.retryCount, equals(1));
      },
    );
  });
}
