import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/user_progress_controller.dart';
import 'package:pontis/src/model/progress/completion_rules_engine.dart';
import 'package:pontis/src/model/progress/curriculum_outline.dart';
import 'package:pontis/src/model/progress/progress_sync_service.dart';
import 'package:pontis/src/model/progress/sync_queue_manager.dart';
import 'package:pontis/src/model/progress/user_progress_model.dart';
import 'package:pontis/src/view/user_progress_view.dart';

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
            OutlineClass(id: 'c1', classType: 'flashcard', itemCount: 2),
            OutlineClass(id: 'c2', classType: 'fillInBlank', itemCount: 2),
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
          id: 'l2',
          classes: <OutlineClass>[
            OutlineClass(id: 'c3', classType: 'pronunciation', itemCount: 1),
          ],
        ),
      ],
    ),
  ],
);

class FakeProgressSyncService implements ProgressSyncService {
  final List<List<SyncQueueItem>> received = <List<SyncQueueItem>>[];
  Completer<void>? gate;
  Object? errorToThrow;

  @override
  Future<void> pushRecords(List<SyncQueueItem> items) async {
    received.add(List<SyncQueueItem>.unmodifiable(items));
    if (gate != null) {
      await gate!.future;
    }
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
  }
}

class SpyUserProgressController extends UserProgressController {
  final List<(String action, dynamic parameter)> calls =
      <(String action, dynamic parameter)>[];

  @override
  void operation(String action, [dynamic parameter]) {
    calls.add((action, parameter));
    super.operation(action, parameter);
  }
}

Future<
    ({
      UserProgressModel model,
      SpyUserProgressController controller,
      FakeProgressSyncService sync,
      UserProgressView view,
    })> _pumpView(WidgetTester tester) async {
  final FakeProgressSyncService sync = FakeProgressSyncService();
  final SyncQueueManager queue = SyncQueueManager(sync);
  final UserProgressModel model = UserProgressModel(
    CompletionRulesEngine(),
    queue,
    _testOutline,
    clock: () => DateTime.utc(2026, 3, 1),
  );
  final SpyUserProgressController controller = SpyUserProgressController()
    ..setModel(model);
  final UserProgressView view = UserProgressView(
    controller: controller,
    model: model,
    outline: _testOutline,
  );

  await tester.pumpWidget(MaterialApp(home: view));

  return (model: model, controller: controller, sync: sync, view: view);
}

bool _syncButtonEnabled(WidgetTester tester) {
  return tester
          .widget<ButtonStyleButton>(
            find.byKey(const Key('progress_sync_button')),
          )
          .onPressed !=
      null;
}

String? _textOf(WidgetTester tester, String key) {
  return tester.widget<Text>(find.byKey(Key(key))).data;
}

void main() {
  group('CONTRACT-ProgressViewSetup', () {
    testWidgets(
      'CONTRACT-ProgressViewSetup: shows empty state, disabled sync button, and zero pending count before load',
      (WidgetTester tester) async {
        await _pumpView(tester);

        expect(_textOf(tester, 'progress_empty'), 'No progress loaded yet.');
        expect(_syncButtonEnabled(tester), isFalse);
        expect(_textOf(tester, 'progress_pending_count'), 'Pending sync: 0');
      },
    );

    test(
      'CONTRACT-ProgressViewSetup: setController and setModel throw UnsupportedError',
      () {
        final FakeProgressSyncService sync = FakeProgressSyncService();
        final UserProgressModel model = UserProgressModel(
          CompletionRulesEngine(),
          SyncQueueManager(sync),
          _testOutline,
          clock: () => DateTime.utc(2026, 3, 1),
        );
        final SpyUserProgressController controller = SpyUserProgressController()
          ..setModel(model);
        final UserProgressView view = UserProgressView(
          controller: controller,
          model: model,
          outline: _testOutline,
        );

        expect(() => view.setController(controller), throwsUnsupportedError);
        expect(() => view.setModel(model), throwsUnsupportedError);
      },
    );
  });

  group('SRS-3.2.6.2-SR-2', () {
    testWidgets(
      'SRS-3.2.6.2-SR-2: displays initial outline structure with zero percent and Not started badges after load',
      (WidgetTester tester) async {
        final harness = await _pumpView(tester);

        harness.model.loadProgress('u1');
        await tester.pump();

        expect(_textOf(tester, 'progress_module_m1_title'), 'Spanish 1');
        expect(_textOf(tester, 'progress_module_m2_title'), 'French 1');
        expect(_textOf(tester, 'progress_overall_percent'), 'Overall: 0%');
        expect(_textOf(tester, 'progress_module_m1_badge'), 'Not started');
        expect(_textOf(tester, 'progress_module_m2_badge'), 'Not started');
        expect(_textOf(tester, 'progress_lesson_l1_badge'), 'Not started');
        expect(_textOf(tester, 'progress_lesson_l2_badge'), 'Not started');
        expect(_textOf(tester, 'progress_class_c1_badge'), 'Not started');
        expect(_textOf(tester, 'progress_class_c2_badge'), 'Not started');
        expect(_textOf(tester, 'progress_class_c3_badge'), 'Not started');
        expect(_textOf(tester, 'progress_module_m1_test'), 'Test: not taken');
        expect(_textOf(tester, 'progress_module_m2_test'), 'Test: not taken');
      },
    );
  });

  group('SRS-3.2.6.3-PDV-1', () {
    testWidgets(
      'SRS-3.2.6.3-PDV-1: completing one class updates overall percent, module percent, and class, lesson, and module badges',
      (WidgetTester tester) async {
        final harness = await _pumpView(tester);

        harness.model.loadProgress('u1');
        harness.model.recordClassProgress('c1', 2);
        await tester.pump();

        expect(_textOf(tester, 'progress_overall_percent'), 'Overall: 20%');
        expect(_textOf(tester, 'progress_module_m1_percent'), '33%');
        expect(_textOf(tester, 'progress_class_c1_badge'), 'Complete');
        expect(_textOf(tester, 'progress_class_c2_badge'), 'Not started');
        expect(_textOf(tester, 'progress_lesson_l1_badge'), 'In progress');
        expect(_textOf(tester, 'progress_module_m1_badge'), 'In progress');
        expect(_textOf(tester, 'progress_module_m2_badge'), 'Not started');
      },
    );

    testWidgets(
      'SRS-3.2.6.3-PDV-1: completing all lesson classes marks lesson Complete and passing module test marks module Complete',
      (WidgetTester tester) async {
        final harness = await _pumpView(tester);

        harness.model.loadProgress('u1');
        harness.model.recordClassProgress('c1', 2);
        harness.model.recordClassProgress('c2', 2);
        await tester.pump();

        expect(_textOf(tester, 'progress_lesson_l1_badge'), 'Complete');
        expect(_textOf(tester, 'progress_module_m1_badge'), 'In progress');

        harness.model.recordTestAttempt(
          TestAttempt(
            id: 'a1',
            testId: 't1',
            userId: 'u1',
            startedAt: DateTime.utc(2026, 3, 1),
            score: 90,
            passed: true,
          ),
        );
        await tester.pump();

        expect(_textOf(tester, 'progress_module_m1_badge'), 'Complete');
      },
    );
  });

  group('SRS-3.2.6.3-MLT-1', () {
    testWidgets(
      'SRS-3.2.6.3-MLT-1: tracks completion percentages independently per language',
      (WidgetTester tester) async {
        final harness = await _pumpView(tester);

        harness.model.loadProgress('u1');
        harness.model.recordClassProgress('c1', 2);
        await tester.pump();

        expect(_textOf(tester, 'progress_language_es'), 'ES: 33%');
        expect(_textOf(tester, 'progress_language_fr'), 'FR: 0%');
      },
    );
  });

  group('SRS-3.2.6.3-MTH-1', () {
    testWidgets(
      'SRS-3.2.6.3-MTH-1: displays Test not taken initially and updates best score and attempt count after attempts',
      (WidgetTester tester) async {
        final harness = await _pumpView(tester);

        harness.model.loadProgress('u1');
        await tester.pump();
        expect(_textOf(tester, 'progress_module_m1_test'), 'Test: not taken');

        harness.model.recordTestAttempt(
          TestAttempt(
            id: 'a1',
            testId: 't1',
            userId: 'u1',
            startedAt: DateTime.utc(2026, 3, 1),
            score: 60,
            passed: false,
          ),
        );
        harness.model.recordTestAttempt(
          TestAttempt(
            id: 'a2',
            testId: 't1',
            userId: 'u1',
            startedAt: DateTime.utc(2026, 3, 1),
            score: 80,
            passed: false,
          ),
        );
        await tester.pump();

        expect(
          _textOf(tester, 'progress_module_m1_test'),
          'Test: best 80, 2 attempts',
        );
      },
    );
  });

  group('SRS-3.2.6.3-OPS-2', () {
    testWidgets(
      'SRS-3.2.6.3-OPS-2: tapping Sync now dispatches sync once and clears pending count',
      (WidgetTester tester) async {
        final harness = await _pumpView(tester);

        harness.model.loadProgress('u1');
        harness.model.recordClassProgress('c1', 2);
        await tester.pump();

        expect(_textOf(tester, 'progress_pending_count'), 'Pending sync: 1');
        expect(_syncButtonEnabled(tester), isTrue);

        await tester.tap(find.byKey(const Key('progress_sync_button')));
        await tester.pump();
        await tester.pump();

        expect(harness.controller.calls, <(String, dynamic)>[('sync', null)]);
        expect(_textOf(tester, 'progress_pending_count'), 'Pending sync: 0');
        expect(_syncButtonEnabled(tester), isFalse);
      },
    );

    testWidgets(
      'SRS-3.2.6.3-OPS-2: shows spinner and disables sync button while sync gate is held',
      (WidgetTester tester) async {
        final harness = await _pumpView(tester);
        final Completer<void> gate = Completer<void>();
        harness.sync.gate = gate;

        harness.model.loadProgress('u1');
        harness.model.recordClassProgress('c1', 2);
        await tester.pump();

        await tester.tap(find.byKey(const Key('progress_sync_button')));
        await tester.pump();

        expect(find.byKey(const Key('progress_sync_spinner')), findsOneWidget);
        expect(_syncButtonEnabled(tester), isFalse);

        gate.complete();
        await tester.pump();
        await tester.pump();

        expect(find.byKey(const Key('progress_sync_spinner')), findsNothing);
      },
    );

    testWidgets(
      'SRS-3.2.6.3-OPS-2: view never dispatches controller actions by itself across load and progress mutations',
      (WidgetTester tester) async {
        final harness = await _pumpView(tester);

        harness.model.loadProgress('u1');
        await tester.pump();
        harness.model.recordClassProgress('c1', 2);
        await tester.pump();
        harness.model.recordTestAttempt(
          TestAttempt(
            id: 'a1',
            testId: 't1',
            userId: 'u1',
            startedAt: DateTime.utc(2026, 3, 1),
            score: 75,
            passed: false,
          ),
        );
        await tester.pump();

        expect(harness.controller.calls, isEmpty);
      },
    );
  });

  group('CONTRACT-OfflineAlert', () {
    testWidgets(
      'CONTRACT-OfflineAlert: displays offline message on SyncNetworkException and clears error after subsequent successful sync',
      (WidgetTester tester) async {
        final harness = await _pumpView(tester);
        harness.sync.errorToThrow =
            const SyncNetworkException('progress', 'offline');

        harness.model.loadProgress('u1');
        harness.model.recordClassProgress('c1', 2);
        await tester.pump();

        await tester.tap(find.byKey(const Key('progress_sync_button')));
        await tester.pump();
        await tester.pump();

        expect(
          _textOf(tester, 'progress_sync_error'),
          'No internet connection. Your progress is saved on this device and will sync when you reconnect.',
        );
        expect(_textOf(tester, 'progress_pending_count'), 'Pending sync: 1');

        harness.sync.errorToThrow = null;
        await tester.tap(find.byKey(const Key('progress_sync_button')));
        await tester.pump();
        await tester.pump();

        expect(find.byKey(const Key('progress_sync_error')), findsNothing);
        expect(_textOf(tester, 'progress_pending_count'), 'Pending sync: 0');
      },
    );

    testWidgets(
      'CONTRACT-OfflineAlert: displays generic sync failure message on non-network Exception',
      (WidgetTester tester) async {
        final harness = await _pumpView(tester);
        harness.sync.errorToThrow = const FormatException('bad payload');

        harness.model.loadProgress('u1');
        harness.model.recordClassProgress('c1', 2);
        await tester.pump();

        await tester.tap(find.byKey(const Key('progress_sync_button')));
        await tester.pump();
        await tester.pump();

        expect(
          _textOf(tester, 'progress_sync_error'),
          'Sync failed. Your progress is saved on this device.',
        );
      },
    );
  });
}
