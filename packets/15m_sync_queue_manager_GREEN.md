# PACKET 15M-GREEN: SyncQueueManager Implementation

### CRITICAL REQUIREMENTS ###
You are an expert Dart engineer operating on Fedora Linux in a STRICT GREEN SESSION.
Strictly adhere to the policies in AGENTS.md.
The tests in test/unit/model/progress/sync_queue_manager_test.dart are FROZEN. Do NOT modify ANY file under test/.
You may modify ONLY: lib/src/model/progress/sync_queue_manager.dart
You may READ: lib/src/contract/domain_contract.dart, lib/src/model/progress/progress_sync_service.dart,
lib/src/model/progress/sync_queue_manager.dart, and the frozen test file above.
Do NOT modify lib/src/contract/ (the domain contract is NEVER changed), scripts/, packages/, or any other file.
Do NOT change any public name, parameter or return type. The ONLY signature change allowed is adding the
`async` keyword to flushQueue (return type stays Future<void>).
Do NOT run git add, git commit, scripts/freeze_tests.sh or scripts/run_verify.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: Implementation (approved rulings P3, C1, M1-M3)
In SyncQueueManager (keep the constructor SyncQueueManager(this._service)):
1. Add `final List<SyncQueueItem> _pending = <SyncQueueItem>[];`.
2. `void enqueue(SyncQueueItem item)` -> `_pending.add(item);` (never calls the service).
3. `List<SyncQueueItem> getPendingItems()` -> `List<SyncQueueItem>.unmodifiable(_pending)`.
4. `Future<void> flushQueue() async`:
   - if `_pending.isEmpty` return immediately (no service call);
   - BEFORE any await: `final List<SyncQueueItem> batch = List<SyncQueueItem>.unmodifiable(_pending);`
     and `final int n = batch.length;`
   - `try { await _service.pushRecords(batch); } on Object catch (_) { ... rethrow; }`
   - in the catch block, for i in 0..n-1 replace `_pending[i]` with
     `SyncQueueItem(id: old.id, record: old.record, createdAt: old.createdAt, retryCount: old.retryCount + 1)`
     (use the CONSTRUCTOR; do not edit the contract), then `rethrow;` (same instance, ruling M1: ANY thrown object);
   - after a successful await: `_pending.removeRange(0, n);`
5. Add a doc comment on flushQueue stating: pushes a snapshot of pending items; items enqueued during the push
   stay pending; on any failure the pushed items get retryCount + 1 in place and the error is rethrown unchanged;
   concurrent flushQueue calls are unsupported (ruling M2; the caller, UserProgressModel, prevents them).
6. Remove all three `throw UnimplementedError` lines. No DateTime.now(), no print, no new imports beyond what the
   file needs (dart:async is NOT required).

## Step 2: Verification (run ONLY these)
```bash
flutter analyze
flutter test test/unit/model/progress/sync_queue_manager_test.dart
./scripts/verify_frozen.sh
```
Expected: "No issues found!"; all 19 tests pass; FROZEN TEST CHECK PASSED.
If a test fails, fix lib/src/model/progress/sync_queue_manager.dart ONLY. NEVER edit a test.
If a test cannot pass without changing a test or the contract, STOP and report the test name and the reason.

### CRITICAL REQUIREMENTS ###
Do NOT modify test/, lib/src/contract/, scripts/, packages/, or any file other than sync_queue_manager.dart.
Do NOT run git add, git commit, freeze_tests.sh or run_verify.sh.
Report: "GREEN MODEL COMPLETE: SyncQueueManager 19/19 passing. Awaiting human gate."
### CRITICAL REQUIREMENTS ###
