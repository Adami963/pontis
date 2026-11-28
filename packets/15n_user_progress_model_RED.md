# PACKET 15N-RED: UserProgressModel Model Tests

### CRITICAL REQUIREMENTS ###
You are an expert Dart test engineer operating on Fedora Linux in a STRICT RED SESSION.
Strictly adhere to the policies in AGENTS.md.
You may READ ONLY: lib/src/contract/domain_contract.dart,
lib/src/model/progress/user_progress_model.dart, curriculum_outline.dart, progress_sync_service.dart,
sync_queue_manager.dart and completion_rules_engine.dart in lib/src/model/progress/ (public signatures only),
packages/mvc_framework/lib/src/*.dart (listener/event API),
docs/srs/SRS_Project_Description.md section 3.2.6 (context only),
and test/unit/model/auth/auth_session_model_test.dart as a pattern reference (SnapshotListener, Completer gate, injected clock).
Do NOT modify ANY file except the one test file you create:
test/unit/model/progress/user_progress_model_test.dart
Every test name MUST start with its requirement ID exactly as given below.
The SRS IDs are DERIVED; they do NOT appear in the SRS text. Do NOT grep the SRS for them.
Tests must compile and FAIL against the unimplemented UserProgressModel stub.
Do NOT run git add, git commit, scripts/freeze_tests.sh or scripts/run_verify.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: Behaviour under test (approved rulings P4-P8, C2-C4, L1-L12)
- UserProgressModel(CompletionRulesEngine engine, SyncQueueManager queue, CurriculumOutline outline, {DateTime Function()? clock}).
- Before loadProgress: getUserProgress() null; getModuleProgress(any) null; getOverallPercent() 0.0; getLanguagePercent(any) 0.0;
  isClassComplete(any) false; getTestHistory() empty.
- loadProgress(userId): first load or different user -> fresh progress and empty test history, ONE event 'loadProgress';
  same user -> no-op, NO event; never clears the sync queue.
- Shape after load (L2): getUserProgress().userId == loaded user; moduleCompletions has one entry per outline module in
  outline order; each ModuleCompletion has one LessonCompletion per outline lesson in outline order; getModuleProgress(id)
  returns that module's entry; unknown id -> null. Fresh: percentComplete 0.0, testPassed false, testResult null,
  lessons isComplete false with empty classes.
- recordClassProgress(classId, completedItems): before load StateError; unknown classId or negative count ArgumentError
  (no event, nothing queued). Engine rule by classType: 'flashcard' isFlashcardClassComplete, 'fillInBlank'
  isFillInBlankClassComplete, 'pronunciation' isPronunciationClassComplete (count, itemCount).
  Newly complete -> ClassCompletion(classId, isComplete true, completedAt clock()); LessonCompletion.classes holds ONLY
  completed classes, in OUTLINE order (L1); lesson isComplete = engine.isLessonComplete(all lesson classes complete);
  enqueue one record; ONE event 'recordClassProgress'. Not complete, or already complete -> no-op, NO event (sticky).
- recordTestAttempt(attempt): before load StateError; unknown testId or attempt.userId != loaded user ArgumentError.
  Appends to history (identical instance); TestResult(testId, bestScore = max score, attempts = count for that test);
  testPassed |= engine.isModuleComplete(attempt.passed) (sticky, independent of lessons, C4); enqueue one record;
  ONE event 'recordTestAttempt' (also for failed attempts).
- Percent (P6, L11): module units = its classes + 1 test unit (done when testPassed); percentComplete = done/total*100;
  overall and language percent over the same units; NO rounding; unknown language 0.0.
- Queued records (L6, C2), read via the injected SyncQueueManager.getPendingItems():
  class -> entityType 'class', entityId classId, status 'complete';
  test  -> entityType 'testAttempt', entityId attempt.id, status 'passed' or 'failed';
  record.userId = loaded user; record.id and item.id = '<userId>_<entityType>_<entityId>_<clock().microsecondsSinceEpoch>';
  record.timestamp and item.createdAt = clock(); retryCount 0. getPendingSyncCount() == queue.getPendingItems().length.
- syncPendingProgress() (P8, L8, L9): no-op (no service call, NO event) if busy or queue empty; otherwise clear last error,
  busy true, event, await queue.flushQueue(); on Exception record it in getLastSyncError() and complete normally;
  in all cases busy false and a second event (finally); a non-Exception Error is rethrown (same instance) after that.
  Works before loadProgress. Both events have message 'syncPendingProgress'.
- Every event: source is the model, message is the mutator name (C3).
- Not specified, do NOT test: duplicate outline ids (L3), counts above itemCount or itemCount 0 (L10),
  whether earlier UserProgress values change later.

## Step 2: Test doubles and fixtures (use EXACTLY this shape)
Imports: dart:async, package:flutter_test/flutter_test.dart, package:pontis/src/contract/domain_contract.dart,
the mvc_framework import used by auth_session_model_test.dart, and the five lib/src/model/progress/ files above.

- FakeProgressSyncService implements ProgressSyncService: List<List<SyncQueueItem>> received; Completer<void>? gate;
  Object? errorToThrow; pushRecords adds items to received, awaits gate if set, throws errorToThrow if set.
- SnapshotListener (same pattern as auth_session_model_test.dart): records for every event a snapshot with
  message, source, isSyncing(), getLastSyncError(), getPendingSyncCount().
- Clock: `DateTime now = DateTime.utc(2026, 3, 1, 9);` passed as `clock: () => now`. Tests advance `now` by
  reassigning it. Never use DateTime.now().
- makeAttempt(String id, String testId, {int score = 80, bool passed = true, String userId = 'u1'}) ->
  TestAttempt(id: id, testId: testId, userId: userId, startedAt: DateTime.utc(2026, 3, 1), score: score, passed: passed).
- Outline (const):
  m1 (languageCode 'es', title 'Spanish 1', testId 't1'):
     l1: c1 flashcard 10, c2 fillInBlank 5;  l2: c3 pronunciation 4
  m2 (languageCode 'fr', title 'French 1', testId 't2'):
     l3: c4 flashcard 2
  m3 (languageCode 'es', title 'Spanish 2', testId 't3'):
     l4: c5 flashcard 3
- setUp: fresh service, SyncQueueManager(service), CompletionRulesEngine(), model, SnapshotListener added to the model.
  Do NOT call loadProgress in setUp.
- Percent assertions use closeTo(expected, 1e-9). Event counts are compared before/after an action.
- Let a held sync start with `await Future<void>.delayed(Duration.zero);`. Always complete any gate you create.
  Assert async failures with `await expectLater(model.syncPendingProgress(), throwsA(same(error)));`.

## Step 3: Tests (exactly 44; group name = the ID; test names in SINGLE quotes starting with '<ID>: ')
CONTRACT-ProgressLoad (8):
 1. before load: getUserProgress null, getModuleProgress('m1') null, overall 0.0, getLanguagePercent('es') 0.0,
    isClassComplete('c1') false, getTestHistory() empty.
 2. after loadProgress('u1'): userId 'u1'; moduleIds ['m1','m2','m3']; each percent 0.0, testPassed false, testResult null.
 3. after load: m1 lesson ids ['l1','l2'], each isComplete false with empty classes; m3 lesson ids ['l4'].
 4. getModuleProgress('m2').moduleId == 'm2'; getModuleProgress('nope') is null.
 5. loadProgress emits exactly one event with message 'loadProgress' and source same(model).
 6. load u1, complete c1 (10), load u1 again: no new event, isClassComplete('c1') still true.
 7. load u1, complete c1, record a t1 attempt, load u2: one new event; isClassComplete('c1') false; overall 0.0;
    history empty; userId 'u2'.
 8. load u1, complete c1, load u2: getPendingSyncCount() still 1.
CONTRACT-ProgressPreconditions (6):
 9. recordClassProgress('c1', 10) before load throws StateError; no event; pending 0.
10. recordTestAttempt(makeAttempt('a1','t1')) before load throws StateError.
11. after load, recordClassProgress('nope', 1) throws ArgumentError; no new event; pending 0.
12. after load, recordClassProgress('c1', -1) throws ArgumentError.
13. after load, recordTestAttempt(makeAttempt('a1','tX')) throws ArgumentError.
14. after load u1, recordTestAttempt(makeAttempt('a1','t1', userId: 'u2')) throws ArgumentError; history empty.
SRS-3.2.6.3-HCR-1 (2):
15. c1 with 9 -> isClassComplete false, no new event, pending 0.
16. c1 with 10 -> isClassComplete true, exactly one new event with message 'recordClassProgress'.
SRS-3.2.6.3-HCR-2 (1):
17. c2 with 4 -> false; then c2 with 5 -> true.
SRS-3.2.6.3-HCR-3 (1):
18. c3 with 3 -> false; then c3 with 4 -> true.
SRS-3.2.6.3-HCR-4 (2):
19. complete c1 only: l1 isComplete false; l1.classes is one ClassCompletion with classId 'c1', isComplete true,
    completedAt == now (the clock value at that call).
20. complete c2 THEN c1: l1 isComplete true; l1.classes ids ['c1','c2'] (outline order); l2 isComplete false.
SRS-3.2.6.3-HCR-5 (3):
21. with no classes complete, a passing t1 attempt sets m1 testPassed true (C4).
22. a failing t1 attempt leaves m1 testPassed false.
23. passing then failing t1 attempts: testPassed stays true.
CONTRACT-StickyCompletion (1):
24. complete c1 at now; advance now by 1 hour; recordClassProgress('c1', 3): still complete, completedAt unchanged,
    no new event, pending still 1.
SRS-3.2.6.3-PDV-1 (4):
25. complete c1: m1 25.0, overall 12.5, getLanguagePercent('es') closeTo(100/6), 'fr' 0.0, 'de' 0.0.
26. passing t1 attempt only: m1 25.0, overall 12.5.
27. complete c4 and pass t2: m2 100.0, 'fr' 100.0, overall 25.0, 'es' 0.0.
28. complete c1, c2, c3 (no test): m1 75.0; l1 and l2 isComplete true; m1 testPassed false.
SRS-3.2.6.3-MLT-1 (1):
29. complete c1 and c5: m3 50.0, m1 25.0, 'es' closeTo(200/6), 'fr' 0.0.
SRS-3.2.6.3-MTH-1 (4):
30. attempts a1 (t1), a2 (t2), a3 (t1): getTestHistory() equals [a1, a2, a3] with same() instances.
31. getTestHistory().add(...) throws UnsupportedError; a history list taken before a2 still has length 1.
32. t1 attempts with scores 60 (passed false) then 40 (passed false): m1 testResult testId 't1', bestScore 60,
    attempts 2; m2 testResult null.
33. a failing attempt emits exactly one event with message 'recordTestAttempt' and source same(model).
SRS-3.2.6.3-OPS-1 (4):
34. complete c1: one pending item; record userId 'u1', entityId 'c1', entityType 'class', status 'complete',
    timestamp == now; record.id and item.id == 'u1_class_c1_${now.microsecondsSinceEpoch}'; createdAt == now; retryCount 0.
35. c1 with 9 enqueues nothing.
36. passing attempt a1 (t1) then failing attempt a2 (t1): two items; entityType 'testAttempt'; entityIds ['a1','a2'];
    statuses ['passed','failed'].
37. complete c1 and record one attempt: getPendingSyncCount() == 2 == queue.getPendingItems().length.
SRS-3.2.6.3-OPS-2 (7):
38. after load with an empty queue: syncPendingProgress completes; no service call; no new event; isSyncing false.
39. load, complete c1, sync: exactly two new events, both 'syncPendingProgress'; first snapshot isSyncing true and
    lastSyncError null; second isSyncing false and pending 0; service called once.
40. gate held: start sync without awaiting; zero-delay; isSyncing true; await a second syncPendingProgress(): it completes,
    service still called once, only one new event so far; complete gate; await first; two new events total.
41. errorToThrow = SyncNetworkException('progress', 'offline'): await syncPendingProgress() completes normally;
    getLastSyncError() same(error); isSyncing false; pending 1; two new events.
42. after the failure in 41: errorToThrow = null, gate held, start sync, zero-delay: getLastSyncError() null while
    isSyncing true; complete gate; await; still null; pending 0.
43. errorToThrow = StateError('backend bug'): syncPendingProgress() throws same(error); afterwards isSyncing false,
    getLastSyncError() null, two new events.
44. without loadProgress: enqueue one SyncQueueItem directly on the queue; syncPendingProgress pushes it once; pending 0.

## Step 4: Verification (run ONLY these)
```bash
flutter analyze test/unit/model/progress/user_progress_model_test.dart
flutter test test/unit/model/progress/user_progress_model_test.dart
```
Expected: analyze "No issues found!"; all 44 tests FAIL (0 pass) on the UnimplementedError stubs.
If analyze reports anything, fix the TEST FILE only. If any test PASSES, stop and report which one.

### CRITICAL REQUIREMENTS ###
Do NOT modify lib/, scripts/, packages/, or any other test file.
Do NOT run git add, git commit, freeze_tests.sh or run_verify.sh.
Report: "RED MODEL SUITE COMPLETE: UserProgressModel 44 tests verified failing. Awaiting human gate."
### CRITICAL REQUIREMENTS ###
