# PACKET 15M-RED: SyncQueueManager Model Tests

### CRITICAL REQUIREMENTS ###
You are an expert Dart test engineer operating on Fedora Linux in a STRICT RED SESSION.
Strictly adhere to the policies in AGENTS.md.
You may READ ONLY: lib/src/contract/domain_contract.dart,
lib/src/model/progress/sync_queue_manager.dart and lib/src/model/progress/progress_sync_service.dart (public signatures only),
docs/srs/SRS_Project_Description.md section 3.2.6 (context only),
and test/unit/model/auth/auth_session_model_test.dart as a pattern reference (Completer-gated fake backend).
Do NOT modify ANY file except the one test file you create:
test/unit/model/progress/sync_queue_manager_test.dart
Every test name MUST start with its requirement ID exactly as given below.
The SRS IDs are DERIVED; they do NOT appear in the SRS text. Do NOT grep the SRS for them.
Tests must compile and FAIL against the unimplemented SyncQueueManager stub.
Do NOT run git add, git commit, scripts/freeze_tests.sh or scripts/run_verify.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: Behaviour under test (approved rulings P3, C1, M1-M3)
- SyncQueueManager(ProgressSyncService service).
- void enqueue(SyncQueueItem item): appends to the pending queue; never calls the service.
- List<SyncQueueItem> getPendingItems(): unmodifiable SNAPSHOT of pending items in FIFO order (identical instances).
- Future<void> flushQueue():
  - empty queue -> completes normally WITHOUT calling the service;
  - otherwise calls service.pushRecords ONCE with a snapshot list of the items pending at call time;
  - completes only after the service future completes;
  - on success removes ONLY the pushed items (items enqueued during the push stay pending);
  - on failure (ANY thrown object, ruling M1) replaces each pushed item IN PLACE with a copy having the same id,
    the identical record instance, the same createdAt and retryCount + 1; items enqueued during the push stay
    after the copies, untouched; then rethrows the SAME error instance.
- Not specified, do NOT test: concurrent flushQueue calls (M2), duplicate ids (M3).

## Step 2: Test doubles and fixtures (use EXACTLY this shape)
Imports: dart:async, package:flutter_test/flutter_test.dart, package:pontis/src/contract/domain_contract.dart,
package:pontis/src/model/progress/progress_sync_service.dart, package:pontis/src/model/progress/sync_queue_manager.dart.

```dart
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
```
Use items a = makeItem('1'), b = makeItem('2'), c = makeItem('3'). Fresh service and manager per test (setUp).
To let a held push start, use `await Future<void>.delayed(Duration.zero);`. Never use DateTime.now().
Always complete any gate you create before the test ends. Assert async failures with
`await expectLater(manager.flushQueue(), throwsA(same(error)));`.

## Step 3: Tests (exactly 19; group name = the ID; test names in SINGLE quotes starting with '<ID>: ')
SRS-3.2.6.3-OPS-1 (3):
 1. fresh manager getPendingItems() is empty.
 2. after enqueue a, b, c, getPendingItems() equals [a, b, c] and each element is same() as the enqueued instance.
 3. enqueue a and b makes zero service calls (received is empty).
CONTRACT-PendingSnapshot (2):
 4. getPendingItems().add(c) throws UnsupportedError.
 5. a list returned before enqueue(b) still has length 1 after enqueue(b), while a new getPendingItems() has length 2.
CONTRACT-EmptyFlush (1):
 6. flushQueue() on an empty queue completes normally and received is empty.
SRS-3.2.6.3-OPS-2 (3):
 7. enqueue a, b; await flushQueue(); received has exactly one list equal to [a, b]; getPendingItems() is empty.
 8. with gate held: start flushQueue() without awaiting, record completion with .then; after one zero-delay, it is NOT
    complete and getPendingItems() still equals [a, b]; complete the gate, await the future; pending is empty.
 9. after a successful flush of [a], enqueue b and flush again; received[1] equals [b] and pending is empty.
CONTRACT-SyncSnapshot (2):
10. enqueue a, b; gate held; start flush; zero-delay; enqueue c; complete gate; await; getPendingItems() equals [c].
11. same sequence as 10; received.single has length 2 and equals receivedAtCall.single (the pushed list did not grow).
CONTRACT-SyncRetry (8):
12. errorToThrow = SyncNetworkException('progress', 'offline'); enqueue a, b; flushQueue() throws same(error).
13. after the failure in 12: pending has 2 items; each has the original id, same() record instance, equal createdAt,
    retryCount 1, and is NOT same() as the original.
14. after a failure, pending ids are in the original order ['q1', 'q2'].
15. gate held + errorToThrow set; enqueue a, b; start flush; zero-delay; enqueue c; complete gate; await failure;
    pending ids ['q1', 'q2', 'q3']; pending[2] is same(c) with retryCount 0.
16. two consecutive failed flushes of [a] give pending.single.retryCount == 2.
17. an item made with retryCount 3 has retryCount 4 after one failed flush.
18. failed flush of [a], then errorToThrow = null and flush again: received[1].single has retryCount 1 and id 'q1';
    pending is empty.
19. errorToThrow = StateError('backend bug') (ruling M1): flushQueue() throws same(error) and pending.single.retryCount is 1.

## Step 4: Verification (run ONLY these)
```bash
flutter analyze test/unit/model/progress/sync_queue_manager_test.dart
flutter test test/unit/model/progress/sync_queue_manager_test.dart
```
Expected: analyze "No issues found!"; all 19 tests FAIL (0 pass) on the UnimplementedError stubs.
If analyze reports anything, fix the TEST FILE only. If any test PASSES, stop and report which one.

### CRITICAL REQUIREMENTS ###
Do NOT modify lib/, scripts/, packages/, or any other test file.
Do NOT run git add, git commit, freeze_tests.sh or run_verify.sh.
Report: "RED MODEL SUITE COMPLETE: SyncQueueManager 19 tests verified failing. Awaiting human gate."
### CRITICAL REQUIREMENTS ###
