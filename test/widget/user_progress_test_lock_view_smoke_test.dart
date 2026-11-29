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

const CurriculumOutline _lockViewOutline = CurriculumOutline(
  modules: <OutlineModule>[
    OutlineModule(
      id: 'm-a',
      languageCode: 'es',
      title: 'Module A',
      testId: 't-a',
      lessons: <OutlineLesson>[
        OutlineLesson(
          id: 'l-a1',
          classes: <OutlineClass>[
            OutlineClass(id: 'c-a1', classType: 'flashcard', itemCount: 2),
            OutlineClass(id: 'c-a2', classType: 'fillInBlank', itemCount: 2),
          ],
        ),
      ],
    ),
    OutlineModule(
      id: 'm-b',
      languageCode: 'es',
      title: 'Module B',
      testId: 't-b',
      lessons: <OutlineLesson>[],
    ),
  ],
);

class _FakeProgressSyncService implements ProgressSyncService {
  Completer<void>? gate;

  @override
  Future<void> pushRecords(List<SyncQueueItem> items) async {
    if (gate != null) {
      await gate!.future;
    }
  }
}

Future<
    ({
      UserProgressModel model,
      UserProgressController controller,
      UserProgressView view,
    })> _pumpView(WidgetTester tester) async {
  final _FakeProgressSyncService sync = _FakeProgressSyncService();
  final SyncQueueManager queue = SyncQueueManager(sync);
  final UserProgressModel model = UserProgressModel(
    CompletionRulesEngine(),
    queue,
    _lockViewOutline,
    clock: () => DateTime.utc(2026, 3, 1),
  );
  final UserProgressController controller = UserProgressController()
    ..setModel(model);
  final UserProgressView view = UserProgressView(
    controller: controller,
    model: model,
    outline: _lockViewOutline,
  );

  await tester.pumpWidget(MaterialApp(home: view));

  return (model: model, controller: controller, view: view);
}

String? _textOf(WidgetTester tester, String key) {
  return tester.widget<Text>(find.byKey(Key(key))).data;
}

void main() {
  testWidgets(
    'CONTRACT-MT3 locked: no class complete shows "Test locked: complete c-a1"',
    (WidgetTester tester) async {
      final harness = await _pumpView(tester);

      harness.model.loadProgress('u1');
      await tester.pump();

      expect(
        _textOf(tester, 'progress_module_m-a_test_lock'),
        'Test locked: complete c-a1',
      );
    },
  );

  testWidgets(
    'CONTRACT-MT3 partial: c-a1 complete shows "Test locked: complete c-a2"',
    (WidgetTester tester) async {
      final harness = await _pumpView(tester);

      harness.model.loadProgress('u1');
      harness.model.recordClassProgress('c-a1', 2);
      await tester.pump();

      expect(
        _textOf(tester, 'progress_module_m-a_test_lock'),
        'Test locked: complete c-a2',
      );
    },
  );

  testWidgets(
    'CONTRACT-MT3 unlocked: all classes complete shows "Test unlocked"',
    (WidgetTester tester) async {
      final harness = await _pumpView(tester);

      harness.model.loadProgress('u1');
      harness.model.recordClassProgress('c-a1', 2);
      harness.model.recordClassProgress('c-a2', 2);
      await tester.pump();

      expect(
        _textOf(tester, 'progress_module_m-a_test_lock'),
        'Test unlocked',
      );
    },
  );

  testWidgets(
    'CONTRACT-MT3 empty module: m-b shows "Test unlocked"',
    (WidgetTester tester) async {
      final harness = await _pumpView(tester);

      harness.model.loadProgress('u1');
      await tester.pump();

      expect(
        _textOf(tester, 'progress_module_m-b_test_lock'),
        'Test unlocked',
      );
    },
  );

  testWidgets(
    'CONTRACT-MT3 live update: completing the last class after first pump flips m-a to "Test unlocked" (same widget, one pump)',
    (WidgetTester tester) async {
      final harness = await _pumpView(tester);

      harness.model.loadProgress('u1');
      harness.model.recordClassProgress('c-a1', 2);
      await tester.pump();

      expect(
        _textOf(tester, 'progress_module_m-a_test_lock'),
        'Test locked: complete c-a2',
      );

      harness.model.recordClassProgress('c-a2', 2);
      await tester.pump();

      expect(
        _textOf(tester, 'progress_module_m-a_test_lock'),
        'Test unlocked',
      );
    },
  );

  testWidgets(
    'CONTRACT-MT3 not loaded: progress_empty shown and no _test_lock key exists',
    (WidgetTester tester) async {
      await _pumpView(tester);

      expect(_textOf(tester, 'progress_empty'), 'No progress loaded yet.');
      expect(
        find.byWidgetPredicate(
          (Widget widget) =>
              widget.key is ValueKey<String> &&
              (widget.key! as ValueKey<String>).value.endsWith('_test_lock'),
        ),
        findsNothing,
      );
    },
  );

  testWidgets(
    'CONTRACT-MT3 existing row: progress_module_m-a_test still reads "Test: not taken" and progress_sync_button is found',
    (WidgetTester tester) async {
      final harness = await _pumpView(tester);

      harness.model.loadProgress('u1');
      await tester.pump();

      expect(
        _textOf(tester, 'progress_module_m-a_test'),
        'Test: not taken',
      );
      expect(
        find.byKey(const Key('progress_sync_button')),
        findsOneWidget,
      );
    },
  );
}
