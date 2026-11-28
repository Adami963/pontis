# PACKET 15A-RED: UserProgressController Unit Tests

### CRITICAL REQUIREMENTS ###
You are an expert Dart test engineer operating on Fedora Linux in a STRICT RED SESSION.
Strictly adhere to the policies in AGENTS.md.
You may READ ONLY: lib/src/contract/domain_contract.dart, packages/mvc_framework/,
lib/src/model/progress/ (public signatures), docs/srs/SRS_Project_Description.md section 3.2.6 (context only),
and, as pattern references, test/unit/controller/auth_session_controller_test.dart and
test/unit/controller/onboarding_controller_test.dart.
Do NOT read or modify ANY file under lib/src/controller/.
Do NOT modify ANY file except the one test file you create:
test/unit/controller/user_progress_controller_test.dart
Every test name MUST cite its requirement ID exactly as given below.
The SRS IDs in the trace table are DERIVED; they do NOT appear in the SRS text. Do NOT grep the SRS for them.
Tests must compile and FAIL against the unimplemented controller stub.
Do NOT run git add, git commit, scripts/freeze_tests.sh or scripts/run_verify.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: Requirements
- REQ-CTRL-PROG-01: action 'load' with a non-blank String userId calls model.loadProgress(userId) exactly once with the identical value.
- REQ-CTRL-PROG-02: action 'load' with a payload that is not a non-blank String throws ArgumentError and makes zero model calls.
- REQ-CTRL-PROG-03: action 'recordClass' with a named record ({String classId, int completedItems}) calls model.recordClassProgress(classId, completedItems) exactly once with identical values; completedItems 0 is valid.
- REQ-CTRL-PROG-04: action 'recordClass' with any other payload, a blank classId, or a negative completedItems throws ArgumentError and makes zero model calls.
- REQ-CTRL-PROG-05: action 'recordAttempt' with a TestAttempt calls model.recordTestAttempt with the identical instance exactly once.
- REQ-CTRL-PROG-06: action 'recordAttempt' with a payload that is not a TestAttempt throws ArgumentError and makes zero model calls.
- REQ-CTRL-PROG-07: action 'sync' calls model.syncPendingProgress() exactly once and returns normally while the returned Future is still pending (fire-and-forget).
- REQ-CTRL-PROG-08: an exception thrown synchronously by a model mutator propagates out of operation() unchanged (same instance).
- REQ-CTRL-PROG-09: an unknown action throws UnsupportedError that is NOT an UnimplementedError, with zero model calls.
- REQ-CTRL-PROG-10: operation() with no model injected, or with a model that is not a UserProgressModel, throws StateError.

## Step 2: Trace table (include it as a comment block at the top of the test file)
| Requirement | Traces to |
|---|---|
| REQ-CTRL-PROG-01, 02 | SRS-3.2.6.2-SR-2 |
| REQ-CTRL-PROG-03, 04 | SRS-3.2.6.2-SR-1, SRS-3.2.6.3-HCR-1, SRS-3.2.6.3-HCR-2, SRS-3.2.6.3-HCR-3 |
| REQ-CTRL-PROG-05, 06 | SRS-3.2.6.2-SR-1, SRS-3.2.6.3-MTH-1, SRS-3.2.6.3-HCR-5 |
| REQ-CTRL-PROG-07 | SRS-3.2.6.2-SR-3, SRS-3.2.6.3-OPS-2 (manual trigger, ruling D4) |
| REQ-CTRL-PROG-08 | CONTRACT-ErrorPropagation |
| REQ-CTRL-PROG-09 | CONTRACT-ControllerDispatch |
| REQ-CTRL-PROG-10 | CONTRACT-ModelInjection |

## Step 3: Test doubles (use EXACTLY this shape)
Create test/unit/controller/user_progress_controller_test.dart. Imports: dart:async, package:flutter_test/flutter_test.dart,
package:mvc_framework/mvc_framework.dart, package:pontis/src/contract/domain_contract.dart,
package:pontis/src/controller/user_progress_controller.dart, and from package:pontis/src/model/progress/:
completion_rules_engine.dart, curriculum_outline.dart, progress_sync_service.dart, sync_queue_manager.dart, user_progress_model.dart.

```dart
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
```
The overrides must NOT call super. For REQ-CTRL-PROG-10's "not a UserProgressModel" case, build the wrong model the SAME way
auth_session_controller_test.dart does for REQ-CTRL-AUTH-12 (a minimal model that is not the target type).
Build one TestAttempt fixture with fixed values using the real TestAttempt constructor from the contract
(id 'u1_t1_1', testId 't1', userId 'u1', startedAt DateTime.utc(2026, 1, 1), a valid score, passed true).
Use a fresh controller and fake per test (setUp). Never use DateTime.now().

## Step 4: Tests (exactly 30; one group per REQ id, group name = the id; test names in SINGLE quotes starting with '<id>: ')
- 01 (2): 'u1'; 'learner-42'. Expect calls == [('loadProgress', <value>)].
- 02 (5): null; int 42; ''; '   '; record (userId: 'u1'). Expect throwsA(isA<ArgumentError>()) and calls empty.
- 03 (3): (classId: 'c1', completedItems: 3); (classId: 'c2', completedItems: 0); (classId: 'fib-1', completedItems: 12).
  Expect calls == [('recordClassProgress', (<id>, <count>))].
- 04 (8): null; 'c1'; positional record ('c1', 3); (classId: 'c1'); (classId: 'c1', completedItems: '3');
  (classId: '', completedItems: 3); (classId: '   ', completedItems: 3); (classId: 'c1', completedItems: -1).
  Expect throwsA(isA<ArgumentError>()) and calls empty.
- 05 (1): the fixture attempt. Expect one call named 'recordTestAttempt' whose argument is same(attempt).
- 06 (3): null; String 'u1_t1_1'; <String, Object>{'testId': 't1'}. Expect throwsA(isA<ArgumentError>()) and calls empty.
- 07 (1): expect(() => controller.operation('sync'), returnsNormally); then calls == [('syncPendingProgress', null)];
  then model.syncGate.isCompleted is false; finally complete the gate (model.syncGate.complete()).
- 08 (2): set errorToThrow = ArgumentError('unknown classId') then 'recordClass' with (classId: 'c1', completedItems: 1)
  -> throwsA(same(error)); set errorToThrow = StateError('progress not loaded') then 'recordAttempt' with the fixture
  -> throwsA(same(error)).
- 09 (3): 'recordCompletion'; 'syncOffline'; ''. Expect
  throwsA(allOf(isA<UnsupportedError>(), isNot(isA<UnimplementedError>()))) and calls empty.
- 10 (2): controller with no model, operation('sync') -> throwsA(isA<StateError>()); controller with the wrong model,
  operation('sync') -> throwsA(isA<StateError>()).

## Step 5: Verification (run ONLY these)
```bash
flutter analyze test/unit/controller/user_progress_controller_test.dart
flutter test test/unit/controller/user_progress_controller_test.dart
```
Expected: analyze reports "No issues found!"; all 30 tests FAIL (0 pass) because the controller stub throws UnimplementedError.
If analyze reports anything, fix the TEST FILE only. If any test PASSES, stop and report which one.

### CRITICAL REQUIREMENTS ###
Do NOT modify lib/, scripts/, packages/, or any other test file.
Do NOT run git add, git commit, freeze_tests.sh or run_verify.sh.
Report: "RED CONTROLLER SUITE COMPLETE: 30 tests (REQ-CTRL-PROG-01..10) verified failing. Awaiting human gate."
### CRITICAL REQUIREMENTS ###
