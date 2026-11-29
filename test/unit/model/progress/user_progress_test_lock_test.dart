import 'package:flutter_test/flutter_test.dart';
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/progress/completion_rules_engine.dart';
import 'package:pontis/src/model/progress/curriculum_outline.dart';
import 'package:pontis/src/model/progress/progress_sync_service.dart';
import 'package:pontis/src/model/progress/sync_queue_manager.dart';
import 'package:pontis/src/model/progress/user_progress_model.dart';

const CurriculumOutline lockOutline = CurriculumOutline(
  modules: <OutlineModule>[
    OutlineModule(
      id: 'm-a',
      languageCode: 'es',
      title: 'Module A',
      testId: 't-a',
      lessons: <OutlineLesson>[
        OutlineLesson(id: 'l-a1', classes: <OutlineClass>[
          OutlineClass(id: 'c-a1', classType: 'flashcard', itemCount: 2),
          OutlineClass(id: 'c-a2', classType: 'fillInBlank', itemCount: 3),
        ]),
        OutlineLesson(id: 'l-a2', classes: <OutlineClass>[
          OutlineClass(id: 'c-a3', classType: 'pronunciation', itemCount: 1),
        ]),
      ],
    ),
    OutlineModule(
      id: 'm-b',
      languageCode: 'es',
      title: 'Module B',
      testId: 't-b',
      lessons: <OutlineLesson>[],
    ),
    OutlineModule(
      id: 'm-c',
      languageCode: 'fr',
      title: 'Module C',
      testId: 't-c',
      lessons: <OutlineLesson>[
        OutlineLesson(id: 'l-c1', classes: <OutlineClass>[
          OutlineClass(id: 'c-c1', classType: 'flashcard', itemCount: 1),
        ]),
        OutlineLesson(id: 'l-c2', classes: <OutlineClass>[]),
      ],
    ),
  ],
);

class _FakeProgressSyncService implements ProgressSyncService {
  @override
  Future<void> pushRecords(List<SyncQueueItem> items) {
    throw StateError('not used');
  }
}

class SnapshotListener implements ModelListener {
  final List<String> messages = <String>[];

  @override
  void modelChanged(ModelEvent event) {
    messages.add(event.message);
  }
}

Object? syncThrow(void Function() action) {
  try {
    action();
    return null;
  } on Object catch (e) {
    return e;
  }
}

UserProgressModel _createModel() {
  return UserProgressModel(
    CompletionRulesEngine(),
    SyncQueueManager(_FakeProgressSyncService()),
    lockOutline,
    clock: () => DateTime.utc(2026, 3, 1, 9),
  );
}

void main() {
  group('CONTRACT-MT2', () {
    test('CONTRACT-MT2: returns lock on first class when no user is loaded', () {
      final UserProgressModel model = _createModel();

      final PrerequisiteNotMetException? lock = model.getTestLock('t-a');

      expect(lock, isA<PrerequisiteNotMetException>());
      expect(lock?.moduleId, 'm-a');
      expect(lock?.uncompletedItem, 'c-a1');
    });

    test(
      'CONTRACT-MT2: returns lock on first class when loaded user has no completed classes',
      () {
        final UserProgressModel model = _createModel();
        model.loadProgress('u-1');

        final PrerequisiteNotMetException? lock = model.getTestLock('t-a');

        expect(lock, isA<PrerequisiteNotMetException>());
        expect(lock?.moduleId, 'm-a');
        expect(lock?.uncompletedItem, 'c-a1');
      },
    );

    test(
      'CONTRACT-MT2: returns lock on second class after first class is complete',
      () {
        final UserProgressModel model = _createModel();
        model.loadProgress('u-1');
        model.recordClassProgress('c-a1', 2);

        final PrerequisiteNotMetException? lock = model.getTestLock('t-a');

        expect(lock, isA<PrerequisiteNotMetException>());
        expect(lock?.moduleId, 'm-a');
        expect(lock?.uncompletedItem, 'c-a2');
      },
    );

    test(
      'CONTRACT-MT2: returns first incomplete class in outline order regardless of completion order',
      () {
        final UserProgressModel model = _createModel();
        model.loadProgress('u-1');
        model.recordClassProgress('c-a3', 1);
        model.recordClassProgress('c-a1', 2);

        final PrerequisiteNotMetException? lock = model.getTestLock('t-a');

        expect(lock, isA<PrerequisiteNotMetException>());
        expect(lock?.moduleId, 'm-a');
        expect(lock?.uncompletedItem, 'c-a2');
      },
    );

    test('CONTRACT-MT2: returns null when all classes in module are complete', () {
      final UserProgressModel model = _createModel();
      model.loadProgress('u-1');
      model.recordClassProgress('c-a1', 2);
      model.recordClassProgress('c-a2', 3);
      model.recordClassProgress('c-a3', 1);

      expect(model.getTestLock('t-a'), isNull);
    });

    test('CONTRACT-MT2: throws ArgumentError for unknown testId', () {
      final UserProgressModel model = _createModel();

      final Object? error = syncThrow(() => model.getTestLock('t-unknown'));

      expect(error, isA<ArgumentError>());
    });

    test(
      'CONTRACT-MT2: returns null when loaded for module with no lessons',
      () {
        final UserProgressModel model = _createModel();
        model.loadProgress('u-1');

        expect(model.getTestLock('t-b'), isNull);
      },
    );

    test(
      'CONTRACT-MT2: returns null when no user is loaded for module with no classes',
      () {
        final UserProgressModel model = _createModel();

        expect(model.getTestLock('t-b'), isNull);
      },
    );

    test(
      'CONTRACT-MT2: does not emit events or enqueue sync items on read',
      () {
        final UserProgressModel model = _createModel();
        final SnapshotListener listener = SnapshotListener();
        model.addModelListener(listener);
        model.loadProgress('u-1');
        model.recordClassProgress('c-a1', 2);

        final List<String> messagesBefore = List<String>.of(listener.messages);
        final int pendingBefore = model.getPendingSyncCount();

        model.getTestLock('t-a');
        model.getTestLock('t-a');

        expect(listener.messages, equals(messagesBefore));
        expect(model.getPendingSyncCount(), pendingBefore);
      },
    );

    test(
      'CONTRACT-MT2: evaluates only owning module classes and ignores empty lessons',
      () {
        final UserProgressModel model = _createModel();
        model.loadProgress('u-1');
        model.recordClassProgress('c-a1', 2);
        model.recordClassProgress('c-a2', 3);
        model.recordClassProgress('c-a3', 1);

        final PrerequisiteNotMetException? lock = model.getTestLock('t-c');

        expect(lock, isA<PrerequisiteNotMetException>());
        expect(lock?.moduleId, 'm-c');
        expect(lock?.uncompletedItem, 'c-c1');

        model.recordClassProgress('c-c1', 1);

        expect(model.getTestLock('t-c'), isNull);
      },
    );

    test(
      'CONTRACT-MT2: locks test again after switching to a different user',
      () {
        final UserProgressModel model = _createModel();
        model.loadProgress('u-1');
        model.recordClassProgress('c-a1', 2);
        model.recordClassProgress('c-a2', 3);
        model.recordClassProgress('c-a3', 1);
        expect(model.getTestLock('t-a'), isNull);

        model.loadProgress('u-2');
        final PrerequisiteNotMetException? lock = model.getTestLock('t-a');

        expect(lock, isA<PrerequisiteNotMetException>());
        expect(lock?.moduleId, 'm-a');
        expect(lock?.uncompletedItem, 'c-a1');
      },
    );
  });
}
