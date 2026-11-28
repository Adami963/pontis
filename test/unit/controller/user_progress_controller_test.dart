// Trace table:
// | Requirement | Traces to |
// |---|---|
// | REQ-CTRL-PROG-01, 02 | SRS-3.2.6.2-SR-2 |
// | REQ-CTRL-PROG-03, 04 | SRS-3.2.6.2-SR-1, SRS-3.2.6.3-HCR-1, SRS-3.2.6.3-HCR-2, SRS-3.2.6.3-HCR-3 |
// | REQ-CTRL-PROG-05, 06 | SRS-3.2.6.2-SR-1, SRS-3.2.6.3-MTH-1, SRS-3.2.6.3-HCR-5 |
// | REQ-CTRL-PROG-07 | SRS-3.2.6.2-SR-3, SRS-3.2.6.3-OPS-2 (manual trigger, ruling D4) |
// | REQ-CTRL-PROG-08 | CONTRACT-ErrorPropagation |
// | REQ-CTRL-PROG-09 | CONTRACT-ControllerDispatch |
// | REQ-CTRL-PROG-10 | CONTRACT-ModelInjection |

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/user_progress_controller.dart';
import 'package:pontis/src/model/progress/completion_rules_engine.dart';
import 'package:pontis/src/model/progress/curriculum_outline.dart';
import 'package:pontis/src/model/progress/progress_sync_service.dart';
import 'package:pontis/src/model/progress/sync_queue_manager.dart';
import 'package:pontis/src/model/progress/user_progress_model.dart';

void main() {
  final TestAttempt validAttempt = TestAttempt(
    id: 'u1_t1_1',
    testId: 't1',
    userId: 'u1',
    startedAt: DateTime.utc(2026, 1, 1),
    score: 85,
    passed: true,
  );

  late RecordingUserProgressModel model;
  late UserProgressController controller;

  setUp(() {
    model = RecordingUserProgressModel();
    controller = UserProgressController()..setModel(model);
  });

  group('REQ-CTRL-PROG-01', () {
    for (final String userId in <String>['u1', 'learner-42']) {
      test(
        'REQ-CTRL-PROG-01: action \'load\' with \'$userId\' calls model.loadProgress once with identical value',
        () {
          controller.operation('load', userId);

          expect(
            model.calls,
            equals(<(String, Object?)>[('loadProgress', userId)]),
          );
        },
      );
    }
  });

  group('REQ-CTRL-PROG-02', () {
    final List<(String, Object?)> invalidLoadPayloads = <(String, Object?)>[
      ('null', null),
      ('int 42', 42),
      ('empty String', ''),
      ('blank String', '   '),
      ('named record (userId: \'u1\')', (userId: 'u1')),
    ];

    for (final (String label, Object? payload) in invalidLoadPayloads) {
      test(
        'REQ-CTRL-PROG-02: action \'load\' with $label throws ArgumentError and makes zero model calls',
        () {
          expect(
            () => controller.operation('load', payload),
            throwsA(isA<ArgumentError>()),
          );
          expect(model.calls, isEmpty);
        },
      );
    }
  });

  group('REQ-CTRL-PROG-03', () {
    final List<({String classId, int completedItems})> validClassPayloads =
        <({String classId, int completedItems})>[
      (classId: 'c1', completedItems: 3),
      (classId: 'c2', completedItems: 0),
      (classId: 'fib-1', completedItems: 12),
    ];

    for (final ({String classId, int completedItems}) payload
        in validClassPayloads) {
      test(
        'REQ-CTRL-PROG-03: action \'recordClass\' with (classId: \'${payload.classId}\', completedItems: ${payload.completedItems}) calls model.recordClassProgress once',
        () {
          controller.operation('recordClass', payload);

          expect(
            model.calls,
            equals(<(String, Object?)>[
              ('recordClassProgress', (payload.classId, payload.completedItems)),
            ]),
          );
        },
      );
    }
  });

  group('REQ-CTRL-PROG-04', () {
    final List<(String, Object?)> invalidClassPayloads = <(String, Object?)>[
      ('null', null),
      ('String \'c1\'', 'c1'),
      ('positional record (\'c1\', 3)', ('c1', 3)),
      ('record missing completedItems', (classId: 'c1')),
      (
        'record with String completedItems',
        (classId: 'c1', completedItems: '3'),
      ),
      ('record with empty classId', (classId: '', completedItems: 3)),
      ('record with blank classId', (classId: '   ', completedItems: 3)),
      ('record with negative completedItems', (classId: 'c1', completedItems: -1)),
    ];

    for (final (String label, Object? payload) in invalidClassPayloads) {
      test(
        'REQ-CTRL-PROG-04: action \'recordClass\' with $label throws ArgumentError and makes zero model calls',
        () {
          expect(
            () => controller.operation('recordClass', payload),
            throwsA(isA<ArgumentError>()),
          );
          expect(model.calls, isEmpty);
        },
      );
    }
  });

  group('REQ-CTRL-PROG-05', () {
    test(
      'REQ-CTRL-PROG-05: action \'recordAttempt\' with TestAttempt calls model.recordTestAttempt once with identical instance',
      () {
        controller.operation('recordAttempt', validAttempt);

        expect(model.calls, hasLength(1));
        expect(model.calls.single.$1, equals('recordTestAttempt'));
        expect(model.calls.single.$2, same(validAttempt));
      },
    );
  });

  group('REQ-CTRL-PROG-06', () {
    final List<(String, Object?)> invalidAttemptPayloads = <(String, Object?)>[
      ('null', null),
      ('String \'u1_t1_1\'', 'u1_t1_1'),
      ('Map {\'testId\': \'t1\'}', <String, Object>{'testId': 't1'}),
    ];

    for (final (String label, Object? payload) in invalidAttemptPayloads) {
      test(
        'REQ-CTRL-PROG-06: action \'recordAttempt\' with $label throws ArgumentError and makes zero model calls',
        () {
          expect(
            () => controller.operation('recordAttempt', payload),
            throwsA(isA<ArgumentError>()),
          );
          expect(model.calls, isEmpty);
        },
      );
    }
  });

  group('REQ-CTRL-PROG-07', () {
    test(
      'REQ-CTRL-PROG-07: action \'sync\' calls model.syncPendingProgress once and returns while Future is pending',
      () {
        expect(() => controller.operation('sync'), returnsNormally);
        expect(
          model.calls,
          equals(<(String, Object?)>[('syncPendingProgress', null)]),
        );
        expect(model.syncGate.isCompleted, isFalse);
        model.syncGate.complete();
      },
    );
  });

  group('REQ-CTRL-PROG-08', () {
    test(
      'REQ-CTRL-PROG-08: ArgumentError thrown synchronously by recordClassProgress propagates unchanged',
      () {
        final ArgumentError error = ArgumentError('unknown classId');
        model.errorToThrow = error;

        expect(
          () => controller.operation(
            'recordClass',
            (classId: 'c1', completedItems: 1),
          ),
          throwsA(same(error)),
        );
      },
    );

    test(
      'REQ-CTRL-PROG-08: StateError thrown synchronously by recordTestAttempt propagates unchanged',
      () {
        final StateError error = StateError('progress not loaded');
        model.errorToThrow = error;

        expect(
          () => controller.operation('recordAttempt', validAttempt),
          throwsA(same(error)),
        );
      },
    );
  });

  group('REQ-CTRL-PROG-09', () {
    for (final String action in <String>['recordCompletion', 'syncOffline', '']) {
      test(
        'REQ-CTRL-PROG-09: unknown action \'$action\' throws UnsupportedError (not UnimplementedError) with zero model calls',
        () {
          expect(
            () => controller.operation(action),
            throwsA(
              allOf(
                isA<UnsupportedError>(),
                isNot(isA<UnimplementedError>()),
              ),
            ),
          );
          expect(model.calls, isEmpty);
        },
      );
    }
  });

  group('REQ-CTRL-PROG-10', () {
    test(
      'REQ-CTRL-PROG-10: operation(\'sync\') with no model injected throws StateError',
      () {
        final UserProgressController unattached = UserProgressController();

        expect(
          () => unattached.operation('sync'),
          throwsA(isA<StateError>()),
        );
      },
    );

    test(
      'REQ-CTRL-PROG-10: operation(\'sync\') with non-UserProgressModel throws StateError',
      () {
        final UserProgressController mismatched = UserProgressController()
          ..setModel(_OtherModel());

        expect(
          () => mismatched.operation('sync'),
          throwsA(isA<StateError>()),
        );
      },
    );
  });
}

class _NoopSyncService implements ProgressSyncService {
  @override
  Future<void> pushRecords(List<SyncQueueItem> items) async {}
}

class RecordingUserProgressModel extends UserProgressModel {
  RecordingUserProgressModel()
      : super(
          CompletionRulesEngine(),
          SyncQueueManager(_NoopSyncService()),
          const CurriculumOutline(modules: <OutlineModule>[]),
        );

  final List<(String, Object?)> calls = <(String, Object?)>[];
  Object? errorToThrow;
  final Completer<void> syncGate = Completer<void>();

  void _maybeThrow() {
    final Object? error = errorToThrow;
    if (error != null) throw error;
  }

  @override
  void loadProgress(String userId) {
    calls.add(('loadProgress', userId));
    _maybeThrow();
  }

  @override
  void recordClassProgress(String classId, int completedItems) {
    calls.add(('recordClassProgress', (classId, completedItems)));
    _maybeThrow();
  }

  @override
  void recordTestAttempt(TestAttempt attempt) {
    calls.add(('recordTestAttempt', attempt));
    _maybeThrow();
  }

  @override
  Future<void> syncPendingProgress() {
    calls.add(('syncPendingProgress', null));
    return syncGate.future;
  }
}

class _OtherModel extends AbstractModel {}
