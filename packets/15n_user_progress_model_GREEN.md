# PACKET 15N-GREEN: UserProgressModel Implementation

### CRITICAL REQUIREMENTS ###
You are an expert Dart engineer operating on Fedora Linux in a STRICT GREEN SESSION.
Strictly adhere to the policies in AGENTS.md.
The tests in test/unit/model/progress/user_progress_model_test.dart are FROZEN. Do NOT modify ANY file under test/.
You may modify ONLY: lib/src/model/progress/user_progress_model.dart
You may READ: lib/src/contract/domain_contract.dart, every file in lib/src/model/progress/,
lib/src/model/auth/auth_session_model.dart (event-emission pattern ONLY), packages/mvc_framework/lib/src/*.dart,
and the frozen test file above.
Do NOT modify lib/src/contract/ (the domain contract is NEVER changed), scripts/, packages/, or any other file.
Do NOT change any public name, parameter, return type or the constructor signature. The ONLY signature change allowed
is adding `async` to syncPendingProgress (return type stays Future<void>). Private members and a constructor body are allowed.
Do NOT import package:flutter (model layer must stay Flutter-independent). No DateTime.now(); use the injected clock.
Do NOT run git add, git commit, scripts/freeze_tests.sh or scripts/run_verify.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: State (private)
- String? _userId (null = not loaded); Map<String, DateTime> _completedAt (classId -> completedAt);
  List<TestAttempt> _history; Set<String> _passedModules (moduleIds, sticky); bool _syncing; Exception? _lastSyncError.
- Lookup maps built once in the constructor body from the outline: classId -> its OutlineClass;
  testId -> its OutlineModule. (Outline ids are assumed unique, ruling L3; do NOT validate.)
- Events: emit exactly like auth_session_model.dart does (same notify method, ModelEvent with source: this and
  message: the mutator name). One helper `_emit(String message)`.

## Step 2: Mutators (rulings P5, P7, P8, C2-C4, L5-L9)
loadProgress(userId): if userId == _userId return (no event). Else set _userId, clear _completedAt, _history and
  _passedModules (NEVER touch the sync queue), _emit('loadProgress').
recordClassProgress(classId, completedItems), checks in THIS order:
  _userId == null -> StateError; unknown classId -> ArgumentError; completedItems < 0 -> ArgumentError.
  If _completedAt contains classId -> return (sticky, no event, nothing queued).
  Rule by classType: 'flashcard' -> isFlashcardClassComplete(completedItems, itemCount); 'fillInBlank' ->
  isFillInBlankClassComplete; 'pronunciation' -> isPronunciationClassComplete; any other classType -> StateError
  (outline configuration error). If not complete -> return (no event, nothing queued).
  Else: final t = _clock(); _completedAt[classId] = t; _enqueue('class', classId, 'complete', t);
  _emit('recordClassProgress').
recordTestAttempt(attempt), checks in THIS order:
  _userId == null -> StateError; attempt.testId not in the outline -> ArgumentError; attempt.userId != _userId -> ArgumentError.
  _history.add(attempt); if _rulesEngine.isModuleComplete(attempt.passed) add the module id to _passedModules (never removed);
  final t = _clock(); _enqueue('testAttempt', attempt.id, attempt.passed ? 'passed' : 'failed', t); _emit('recordTestAttempt').
_enqueue(entityType, entityId, status, t): id = '${_userId}_${entityType}_${entityId}_${t.microsecondsSinceEpoch}';
  ProgressRecord(id: id, userId: _userId!, entityId: entityId, entityType: entityType, status: status, timestamp: t);
  _syncQueueManager.enqueue(SyncQueueItem(id: id, record: record, createdAt: t)).
syncPendingProgress() async:
  if (_syncing || _syncQueueManager.getPendingItems().isEmpty) return;   // no event
  _lastSyncError = null; _syncing = true; _emit('syncPendingProgress');
  try { await _syncQueueManager.flushQueue(); }
  on Exception catch (e) { _lastSyncError = e; }
  finally { _syncing = false; _emit('syncPendingProgress'); }
  (A non-Exception Error therefore propagates unchanged after the finally block. Works before loadProgress.)

## Step 3: Getters (rulings P4, P6, L1, L2, L4, L5, L11, L12)
getUserProgress(): null if _userId == null. Else UserProgress(userId: _userId!, moduleCompletions: one ModuleCompletion
  per outline module IN OUTLINE ORDER, built fresh on every call:
  - lessons: one LessonCompletion per outline lesson IN OUTLINE ORDER; classes = ClassCompletion(classId, isComplete: true,
    completedAt: _completedAt[id]!) for completed classes only, IN OUTLINE ORDER; isComplete =
    _rulesEngine.isLessonComplete(every class of that lesson is in _completedAt).
  - testPassed = _passedModules.contains(module.id).
  - testResult = null if no history entry has module.testId; else TestResult(testId, bestScore: max score, attempts: count).
  - percentComplete = _percent([module]).)
getModuleProgress(moduleId): the matching entry of getUserProgress()?.moduleCompletions, else null.
getOverallPercent(): _percent(all modules). getLanguagePercent(code): _percent(modules with languageCode == code).
_percent(modules): 0.0 if _userId == null; units = sum(classes + 1); done = completed classes + passed tests;
  units == 0 -> 0.0; else done / units * 100 (NO rounding).
isClassComplete(id): _userId != null && _completedAt.containsKey(id).
getTestHistory(): List<TestAttempt>.unmodifiable(_history).
getPendingSyncCount(): _syncQueueManager.getPendingItems().length. isSyncing(): _syncing. getLastSyncError(): _lastSyncError.
Remove ALL 13 `throw UnimplementedError` lines. Add short doc comments on the public members stating the rulings above.

## Step 4: Verification (run ONLY these)
```bash
flutter analyze
flutter test test/unit/model/progress/user_progress_model_test.dart
flutter test test/unit/controller/user_progress_controller_test.dart
./scripts/verify_frozen.sh
```
Expected: "No issues found!"; 44/44 pass; controller 30/30 pass; FROZEN TEST CHECK PASSED.
If a test fails, fix lib/src/model/progress/user_progress_model.dart ONLY. NEVER edit a test.
If a test cannot pass without changing a test, the contract or a public signature, STOP and report the test name and reason.

### CRITICAL REQUIREMENTS ###
Do NOT modify test/, lib/src/contract/, scripts/, packages/, or any file other than user_progress_model.dart.
Do NOT run git add, git commit, freeze_tests.sh or run_verify.sh.
Report: "GREEN MODEL COMPLETE: UserProgressModel 44/44 passing. Awaiting human gate."
### CRITICAL REQUIREMENTS ###
