import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';

import 'completion_rules_engine.dart';
import 'curriculum_outline.dart';
import 'sync_queue_manager.dart';

/// MVC Model tracking learner curriculum progress and offline synchronization
/// (rulings P4-P8, C2-C4, L1-L12).
class UserProgressModel extends AbstractModel {
  /// Business rules engine evaluating class, lesson and module completion.
  final CompletionRulesEngine _rulesEngine;

  /// Queue manager coordinating offline-first synchronization.
  final SyncQueueManager _syncQueueManager;

  /// Curriculum structure progress is measured against.
  final CurriculumOutline _outline;

  /// Injected clock for completion timestamps and record ids.
  final DateTime Function() _clock;

  /// Lookup table from class id to its outline definition.
  final Map<String, OutlineClass> _classesById = <String, OutlineClass>{};

  /// Lookup table from module test id to its owning outline module.
  final Map<String, OutlineModule> _modulesByTestId =
      <String, OutlineModule>{};

  /// Currently loaded learner id, or `null` before [loadProgress] is called.
  String? _userId;

  /// Completion timestamps keyed by completed class id (sticky per user load).
  final Map<String, DateTime> _completedAt = <String, DateTime>{};

  /// Chronological list of recorded module test attempts for the loaded user.
  final List<TestAttempt> _history = <TestAttempt>[];

  /// Module ids whose end-of-module test has been passed (sticky per user load).
  final Set<String> _passedModules = <String>{};

  /// Whether [syncPendingProgress] is currently flushing the sync queue.
  bool _syncing = false;

  /// Most recent [Exception] thrown by [syncPendingProgress], if any.
  Exception? _lastSyncError;

  /// Creates a [UserProgressModel]; [clock] defaults to the system clock.
  UserProgressModel(
    this._rulesEngine,
    this._syncQueueManager,
    this._outline, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    for (final OutlineModule module in _outline.modules) {
      _modulesByTestId[module.testId] = module;
      for (final OutlineLesson lesson in module.lessons) {
        for (final OutlineClass studyClass in lesson.classes) {
          _classesById[studyClass.id] = studyClass;
        }
      }
    }
  }

  /// Loads progress for [userId].
  ///
  /// Reloading the same user is a no-op with no event. Switching to a new user
  /// resets in-memory progress and test history without touching the offline
  /// sync queue, then emits a `'loadProgress'` event (ruling P5).
  void loadProgress(String userId) {
    if (userId == _userId) return;
    _userId = userId;
    _completedAt.clear();
    _history.clear();
    _passedModules.clear();
    _emit('loadProgress');
  }

  /// Records that [completedItems] items of [classId] are done.
  ///
  /// Evaluates completion via [CompletionRulesEngine] according to the
  /// outline's class type. Completion is sticky once reached; newly completed
  /// classes record a timestamp, enqueue an offline sync item, and emit a
  /// `'recordClassProgress'` event (rulings P5, P7, P8, C2-C4, L5-L9).
  ///
  /// Throws [StateError] if no user is loaded or if the outline configures an
  /// unsupported class type.
  /// Throws [ArgumentError] if [classId] is unknown or [completedItems] < 0.
  void recordClassProgress(String classId, int completedItems) {
    if (_userId == null) {
      throw StateError('Progress must be loaded before recording class work.');
    }
    final OutlineClass? outlineClass = _classesById[classId];
    if (outlineClass == null) {
      throw ArgumentError.value(classId, 'classId', 'Unknown class id');
    }
    if (completedItems < 0) {
      throw ArgumentError.value(
        completedItems,
        'completedItems',
        'Completed items cannot be negative',
      );
    }
    if (_completedAt.containsKey(classId)) return;

    final bool isComplete = switch (outlineClass.classType) {
      'flashcard' => _rulesEngine.isFlashcardClassComplete(
          completedItems,
          outlineClass.itemCount,
        ),
      'fillInBlank' => _rulesEngine.isFillInBlankClassComplete(
          completedItems,
          outlineClass.itemCount,
        ),
      'pronunciation' => _rulesEngine.isPronunciationClassComplete(
          completedItems,
          outlineClass.itemCount,
        ),
      _ => throw StateError(
          'Unsupported outline classType: ${outlineClass.classType}',
        ),
    };

    if (!isComplete) return;

    final DateTime t = _clock();
    _completedAt[classId] = t;
    _enqueue('class', classId, 'complete', t);
    _emit('recordClassProgress');
  }

  /// Records a finished module test [attempt].
  ///
  /// Appends [attempt] to history, marks the owning module passed permanently
  /// when [CompletionRulesEngine.isModuleComplete] holds, enqueues an offline
  /// sync item, and emits `'recordTestAttempt'` (rulings P5, P7, P8, L5-L9).
  ///
  /// Throws [StateError] if no user is loaded.
  /// Throws [ArgumentError] if [TestAttempt.testId] is not in the outline or
  /// [TestAttempt.userId] does not match the loaded user.
  void recordTestAttempt(TestAttempt attempt) {
    if (_userId == null) {
      throw StateError('Progress must be loaded before recording test attempts.');
    }
    final OutlineModule? module = _modulesByTestId[attempt.testId];
    if (module == null) {
      throw ArgumentError.value(
        attempt.testId,
        'attempt.testId',
        'Unknown test id',
      );
    }
    if (attempt.userId != _userId) {
      throw ArgumentError.value(
        attempt.userId,
        'attempt.userId',
        'Attempt userId does not match loaded user',
      );
    }

    _history.add(attempt);
    if (_rulesEngine.isModuleComplete(attempt.passed)) {
      _passedModules.add(module.id);
    }

    final DateTime t = _clock();
    _enqueue(
      'testAttempt',
      attempt.id,
      attempt.passed ? 'passed' : 'failed',
      t,
    );
    _emit('recordTestAttempt');
  }

  /// Purges the progress data of [userId] after account deletion
  /// (SRS-3.2.5.3-ADE-4; rulings S-H2, S-H5).
  ///
  /// Discards the user's pending sync items. If [userId] is the loaded user,
  /// also clears the loaded user, class completions, test history, passed
  /// modules and the last sync error. Emits one `'purgeUserData'` event when
  /// anything changed, none otherwise.
  ///
  /// Throws [ArgumentError] if [userId] is blank.
  void purgeUserData(String userId) {
    if (userId.trim().isEmpty) {
      throw ArgumentError.value(userId, 'userId', 'Must not be blank.');
    }
    bool changed = _syncQueueManager.discardUserItems(userId) > 0;
    if (userId == _userId) {
      _userId = null;
      _completedAt.clear();
      _history.clear();
      _passedModules.clear();
      _lastSyncError = null;
      changed = true;
    }
    if (changed) _emit('purgeUserData');
  }

  /// Pushes queued progress records through the sync queue.
  ///
  /// No-op with no events if already syncing or if the queue is empty. Emits
  /// `'syncPendingProgress'` when starting and again when finished, captures
  /// any [Exception] in [getLastSyncError], and lets non-[Exception] errors
  /// propagate after resetting syncing state (rulings P7, P8). Works even
  /// before [loadProgress] is called.
  Future<void> syncPendingProgress() async {
    if (_syncing || _syncQueueManager.getPendingItems().isEmpty) return;

    _lastSyncError = null;
    _syncing = true;
    _emit('syncPendingProgress');
    try {
      await _syncQueueManager.flushQueue();
    } on Exception catch (e) {
      _lastSyncError = e;
    } finally {
      _syncing = false;
      _emit('syncPendingProgress');
    }
  }

  /// Returns the current [UserProgress] snapshot built fresh in outline order,
  /// or `null` before [loadProgress] (rulings P4, P6, L1, L2, L4, L5, L11, L12).
  UserProgress? getUserProgress() {
    final String? userId = _userId;
    if (userId == null) return null;

    final List<ModuleCompletion> moduleCompletions = <ModuleCompletion>[
      for (final OutlineModule module in _outline.modules)
        _buildModuleCompletion(module),
    ];

    return UserProgress(
      userId: userId,
      moduleCompletions: moduleCompletions,
    );
  }

  /// Returns the completion record for [moduleId], if available (ruling L11).
  ModuleCompletion? getModuleProgress(String moduleId) {
    final UserProgress? progress = getUserProgress();
    if (progress == null) return null;
    for (final ModuleCompletion module in progress.moduleCompletions) {
      if (module.moduleId == moduleId) {
        return module;
      }
    }
    return null;
  }

  /// Returns overall completion percentage (0.0 - 100.0) without rounding
  /// (rulings P6, L1, L2).
  double getOverallPercent() => _percent(_outline.modules);

  /// Returns completion percentage (0.0 - 100.0) for [languageCode] without
  /// rounding (rulings P6, L1, L2).
  double getLanguagePercent(String languageCode) {
    return _percent(
      _outline.modules.where(
        (OutlineModule module) => module.languageCode == languageCode,
      ),
    );
  }

  /// Returns whether [classId] is complete for the loaded user (ruling P5).
  bool isClassComplete(String classId) {
    return _userId != null && _completedAt.containsKey(classId);
  }

  /// Returns `null` when every class of the module that owns [testId] is
  /// complete; otherwise a [PrerequisiteNotMetException] naming the module and
  /// the first incomplete class in outline order (ruling MT2). Locked when no
  /// user is loaded; unlocked when the module has no classes.
  ///
  /// Throws [ArgumentError] if [testId] is not in the outline.
  PrerequisiteNotMetException? getTestLock(String testId) {
    final OutlineModule? module = _modulesByTestId[testId];
    if (module == null) {
      throw ArgumentError.value(testId, 'testId', 'Unknown test id');
    }
    for (final OutlineLesson lesson in module.lessons) {
      for (final OutlineClass studyClass in lesson.classes) {
        if (!isClassComplete(studyClass.id)) {
          return PrerequisiteNotMetException(module.id, studyClass.id);
        }
      }
    }
    return null;
  }

  /// Returns an unmodifiable snapshot of the loaded user's module test
  /// attempts, oldest first (ruling L4).
  List<TestAttempt> getTestHistory() {
    return List<TestAttempt>.unmodifiable(_history);
  }

  /// Returns the number of records awaiting synchronization (ruling P7).
  int getPendingSyncCount() {
    return _syncQueueManager.getPendingItems().length;
  }

  /// Returns whether a synchronization is in progress (ruling P8).
  bool isSyncing() => _syncing;

  /// Returns the error from the last failed synchronization, if any (ruling P8).
  Exception? getLastSyncError() => _lastSyncError;

  ModuleCompletion _buildModuleCompletion(OutlineModule module) {
    final List<LessonCompletion> lessons = <LessonCompletion>[
      for (final OutlineLesson lesson in module.lessons)
        _buildLessonCompletion(lesson),
    ];

    return ModuleCompletion(
      moduleId: module.id,
      testPassed: _passedModules.contains(module.id),
      percentComplete: _percent(<OutlineModule>[module]),
      lessons: lessons,
      testResult: _buildTestResult(module.testId),
    );
  }

  LessonCompletion _buildLessonCompletion(OutlineLesson lesson) {
    final List<ClassCompletion> classes = <ClassCompletion>[];
    bool allClassesComplete = true;
    for (final OutlineClass studyClass in lesson.classes) {
      final DateTime? completedAt = _completedAt[studyClass.id];
      if (completedAt != null) {
        classes.add(
          ClassCompletion(
            classId: studyClass.id,
            isComplete: true,
            completedAt: completedAt,
          ),
        );
      } else {
        allClassesComplete = false;
      }
    }

    return LessonCompletion(
      lessonId: lesson.id,
      isComplete: _rulesEngine.isLessonComplete(allClassesComplete),
      classes: classes,
    );
  }

  TestResult? _buildTestResult(String testId) {
    int attempts = 0;
    int bestScore = 0;
    for (final TestAttempt attempt in _history) {
      if (attempt.testId == testId) {
        if (attempts == 0 || attempt.score > bestScore) {
          bestScore = attempt.score;
        }
        attempts++;
      }
    }
    if (attempts == 0) return null;
    return TestResult(
      testId: testId,
      bestScore: bestScore,
      attempts: attempts,
    );
  }

  double _percent(Iterable<OutlineModule> modules) {
    if (_userId == null) return 0.0;
    int units = 0;
    int done = 0;
    for (final OutlineModule module in modules) {
      units++;
      if (_passedModules.contains(module.id)) {
        done++;
      }
      for (final OutlineLesson lesson in module.lessons) {
        for (final OutlineClass studyClass in lesson.classes) {
          units++;
          if (_completedAt.containsKey(studyClass.id)) {
            done++;
          }
        }
      }
    }
    if (units == 0) return 0.0;
    return (done / units) * 100;
  }

  void _enqueue(
    String entityType,
    String entityId,
    String status,
    DateTime t,
  ) {
    final String userId = _userId!;
    final String id =
        '${userId}_${entityType}_${entityId}_${t.microsecondsSinceEpoch}';
    final ProgressRecord record = ProgressRecord(
      id: id,
      userId: userId,
      entityId: entityId,
      entityType: entityType,
      status: status,
      timestamp: t,
    );
    _syncQueueManager.enqueue(
      SyncQueueItem(
        id: id,
        record: record,
        createdAt: t,
      ),
    );
  }

  void _emit(String message) =>
      notifyChanged(ModelEvent(source: this, message: message));
}
