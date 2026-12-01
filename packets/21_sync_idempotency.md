# Packet 21 — Sync idempotency edge cases (Phase 7 Step 15; non-RED test packet)

Rulings: S-F1..S-F7 (approved). Read this whole packet before writing anything.

## Hard rules
- Create EXACTLY these 3 files and nothing else:
  1. integration_test/support/gated_progress_sync_service.dart (File 1, verbatim)
  2. integration_test/support/sync_idempotency_driver.dart (File 2, verbatim)
  3. integration_test/edge/sync_idempotency_test.dart (File 3, you write it to
     the spec below)
- Do NOT modify any existing file. In particular never touch lib/,
  lib/src/contract/domain_contract.dart, test/, scripts/, or any existing file
  under integration_test/ (all frozen).
- Do NOT run git add, git commit, scripts/freeze_tests.sh or
  scripts/run_verify.sh. You MAY run only:
  `flutter test --no-pub integration_test/edge/sync_idempotency_test.dart -d linux`
  and `flutter analyze --no-pub` on the 3 new files.
- Test IDs below are given; do not grep the SRS for IDs.
- Files 1 and 2 must be byte-identical to the blocks below (they are diffed).

## Read first (do not edit)
- integration_test/support/scenario_driver.dart (buildApp, signUpAndOnboard,
  completeFlashcards, completeFillInBlank, completePronunciation, openProgress,
  pumpUntil, pumpFrames, tapKey, textOf, isEnabled)
- integration_test/support/offline_driver.dart (offlineAlertText, tapSyncNow)
- integration_test/support/module_test_driver.dart
- integration_test/scenarios/scenario_b_offline_sync_test.dart (style,
  SyncQueueItem assertions)
- integration_test/scenarios/scenario_c_module_test_gating_test.dart (how a
  failed attempt then a retake is driven, and how the test screen is left)

## File 1 — integration_test/support/gated_progress_sync_service.dart

```dart
import 'dart:async';

import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/progress/progress_sync_service.dart';

/// Test fake for Phase 7 Step 15 sync idempotency edge cases (ruling S-F4).
///
/// Every push stays open until the test calls [releaseNext] or [failNext].
/// Uses no timers. A second push while one is open throws [StateError].
class GatedProgressSyncService implements ProgressSyncService {
  final List<List<SyncQueueItem>> _attempts = <List<SyncQueueItem>>[];
  final List<List<SyncQueueItem>> _successfulPushes =
      <List<SyncQueueItem>>[];
  Completer<void>? _open;

  /// All push attempts recorded in chronological order.
  List<List<SyncQueueItem>> get attempts =>
      List<List<SyncQueueItem>>.unmodifiable(_attempts);

  /// All successful push batches recorded in chronological order.
  List<List<SyncQueueItem>> get successfulPushes =>
      List<List<SyncQueueItem>>.unmodifiable(_successfulPushes);

  /// Total number of push attempts made so far.
  int get attemptCount => _attempts.length;

  /// Total number of successful pushes made so far.
  int get successCount => _successfulPushes.length;

  /// Whether a push is currently held open.
  bool get hasOpenPush => _open != null;

  @override
  Future<void> pushRecords(List<SyncQueueItem> items) async {
    if (_open != null) {
      throw StateError('GatedProgressSyncService: concurrent push');
    }
    final List<SyncQueueItem> copy = List<SyncQueueItem>.unmodifiable(items);
    _attempts.add(copy);
    final Completer<void> gate = Completer<void>();
    _open = gate;
    await gate.future;
    _successfulPushes.add(copy);
  }

  /// Completes the open push successfully.
  void releaseNext() {
    _take().complete();
  }

  /// Fails the open push with a [SyncNetworkException].
  void failNext() {
    _take().completeError(
      const SyncNetworkException('gated-fake', 'simulated offline'),
    );
  }

  Completer<void> _take() {
    final Completer<void>? gate = _open;
    if (gate == null) {
      throw StateError('GatedProgressSyncService: no open push');
    }
    _open = null;
    return gate;
  }
}
```

## File 2 — integration_test/support/sync_idempotency_driver.dart

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/entrypoint/pontis_app_main.dart';

import 'gated_progress_sync_service.dart';
import 'scenario_driver.dart';

/// Builds the app with the S-A1 config and a [GatedProgressSyncService].
Future<({PontisAppWiring wiring, GatedProgressSyncService sync})>
    buildGatedApp(WidgetTester tester) async {
  final GatedProgressSyncService sync = GatedProgressSyncService();
  final PontisAppWiring wiring = PontisAppMain.build(
    PontisAppConfig(
      authDelay: Duration.zero,
      speechLatency: Duration.zero,
      denyFirstMicStartAtPhraseIndex: null,
      progressSyncService: sync,
    ),
  );
  await tester.pumpWidget(wiring.app);
  await pumpUntil(tester, find.byKey(const Key('field_email')));
  return (wiring: wiring, sync: sync);
}

/// Label shown by progress_pending_count for [n] pending items.
String pendingText(int n) => 'Pending sync: $n';

/// Entity ids of [items], in order.
List<String> entityIdsOf(List<SyncQueueItem> items) =>
    <String>[for (final SyncQueueItem i in items) i.record.entityId];

/// Queue item ids of [items].
Set<String> idsOf(List<SyncQueueItem> items) =>
    <String>{for (final SyncQueueItem i in items) i.id};
```

## File 3 — integration_test/edge/sync_idempotency_test.dart (spec)

Structure: `void main()` with
`IntegrationTestWidgetsFlutterBinding.ensureInitialized();`, then ONE
`group('Sync idempotency edge cases', () { ... })` containing exactly 4
`testWidgets`, in this order, with these exact names. Put each
`// Also covers ...` comment on the line directly above its testWidgets
(Scenario A style). Every test name contains exactly one ID.

Allowed imports only: package:flutter/material.dart,
package:flutter_test/flutter_test.dart,
package:integration_test/integration_test.dart,
package:pontis/src/contract/domain_contract.dart,
package:pontis/src/entrypoint/pontis_app_main.dart, and relative
../support/{fake_progress_sync_service, gated_progress_sync_service,
module_test_driver, offline_driver, scenario_driver,
sync_idempotency_driver}.dart. No lib/src/data/demo imports, no demo_ files.

Conduct (S-F5/S-F6): input only via the support helpers / tapKey taps;
read state only via wiring getters (getPendingSyncCount, isSyncing,
getTestHistory, isClassComplete), widget text (textOf), and the fakes'
records. Never call a model or controller method that changes state. Never
use pumpAndSettle, Future.delayed or Timer. Never assert timestamps or the
id format; only id equality/distinctness, retryCount, record.entityId,
record.entityType ('class' / 'testAttempt'), record.status ('complete' /
'failed' / 'passed'). Every gated push must be released or failed before
the test ends. No findsWidgets, no skip.

Common moves:
- go to My Progress: `await openProgress(tester);`
- leave My Progress: `await tester.pageBack(); await pumpFrames(tester);`
- wait for a pending label: `await pumpUntil(tester, find.text(pendingText(n)));`
- pending key: `const Key('progress_pending_count')`;
  button `const Key('progress_sync_button')`;
  spinner `const Key('progress_sync_spinner')`;
  alert `const Key('progress_sync_error')`.

### T1 — name: `SRS-4.1-6: two successful syncs with new work between push each class record exactly once`
Comment above: `// Also covers SRS-3.2.6.3-OPS-2.`
App: `buildApp(tester)` (FakeProgressSyncService).
1. signUpAndOnboard; completeFlashcards; openProgress.
2. textOf(progress_pending_count) == pendingText(1); tapSyncNow;
   pumpUntil pendingText(0); expect sync.pushCount == 1.
3. leave My Progress; completeFillInBlank; openProgress;
   textOf(progress_pending_count) == pendingText(1).
4. tapSyncNow; pumpUntil pendingText(0).
Assert: pushCount == 2; entityIdsOf(pushes[0]) == ['c-es-1'];
entityIdsOf(pushes[1]) == ['c-es-2']; idsOf(pushes[0]) and idsOf(pushes[1])
are disjoint (intersection isEmpty); every pushed record has entityType
'class' and status 'complete'; getPendingSyncCount() == 0;
isSyncing() isFalse.

### T2 — name: `CONTRACT-P7-F1: work recorded while a sync is in flight is kept and pushed once in the next sync`
Comment above: `// Also covers SRS-4.1-6 and SRS-3.2.6.3-OPS-2.`
App: `buildGatedApp(tester)`.
1. signUpAndOnboard; completeFlashcards; openProgress; tapSyncNow.
2. pumpUntil spinner found. Expect: sync.hasOpenPush isTrue;
   isSyncing() isTrue; isEnabled(tester, progress_sync_button) isFalse;
   sync.attemptCount == 1.
3. Tap the disabled button: `await tapKey(tester, const Key('progress_sync_button'));`
   Expect sync.attemptCount still 1.
4. leave My Progress; completeFillInBlank.
   Expect getPendingSyncCount() == 2 and isSyncing() isTrue (push still open).
5. `app.sync.releaseNext();` `await pumpFrames(tester, 3);`
   Expect sync.successCount == 1; isSyncing() isFalse;
   getPendingSyncCount() == 1.
6. openProgress; textOf(progress_pending_count) == pendingText(1);
   spinner findsNothing; isEnabled(button) isTrue.
7. tapSyncNow; expect sync.attemptCount == 2; `app.sync.releaseNext();`
   pumpUntil pendingText(0).
Assert: successCount == 2; entityIdsOf(successfulPushes[0]) == ['c-es-1'];
entityIdsOf(successfulPushes[1]) == ['c-es-2']; attempts[0].length == 1
(snapshot did not grow); ids of the two successful pushes are disjoint;
hasOpenPush isFalse.

### T3 — name: `CONTRACT-P7-F2: an in-flight sync that fails retries only its own records and keeps new work unchanged`
Comment above: `// Also covers SRS-4.2-1, SRS-4.2-2 and SRS-4.1-6.`
App: `buildGatedApp(tester)`.
1. Steps 1–4 of T2 except step 3 (no disabled tap needed).
2. `app.sync.failNext();` `await pumpFrames(tester, 3);`
   Expect isSyncing() isFalse; getPendingSyncCount() == 2;
   successCount == 0.
3. openProgress; textOf(progress_pending_count) == pendingText(2);
   textOf(progress_sync_error) == offlineAlertText;
   find.byType(AlertDialog) findsNothing; isEnabled(button) isTrue.
4. tapSyncNow; `app.sync.releaseNext();` pumpUntil pendingText(0).
Assert: attemptCount == 2; successCount == 1;
attempts[0].length == 1 and attempts[0][0].retryCount == 0;
successfulPushes[0].length == 2;
successfulPushes[0][0].record.entityId == 'c-es-1',
its id == attempts[0][0].id, its retryCount == 1;
successfulPushes[0][1].record.entityId == 'c-es-2', its retryCount == 0;
idsOf(successfulPushes[0]).length == 2;
progress_sync_error findsNothing; hasOpenPush isFalse.

### T4 — name: `CONTRACT-P7-F3: a failed attempt and a retake sync as two distinct test records with each class once`
Comment above: `// Also covers SRS-3.2.6.3-OPS-1 and SRS-3.2.6.3-MTH-1.`
App: `buildApp(tester)`.
1. signUpAndOnboard; completeFlashcards; completeFillInBlank;
   completePronunciation.
2. Take module test t-es-1 twice, driving it with module_test_driver exactly
   the way Scenario C's failed-attempt-then-retake test does (same helper
   calls in the same order, same way of leaving and reopening the test
   screen). First attempt answers `<int>[0, 0, 1, 1]` (50%, failed);
   retake answers `<int>[0, 0, 0, 1]` (75%, passed). Return to the shell
   the same way Scenario C does.
3. openProgress; textOf(progress_pending_count) == pendingText(5);
   tapSyncNow; pumpUntil pendingText(0).
Assert: pushCount == 1; pushes[0].length == 5;
entityIdsOf(pushes[0]).sublist(0, 3) == ['c-es-1', 'c-es-2', 'c-es-3'] with
entityType 'class', status 'complete';
pushes[0][3] and pushes[0][4] have entityType 'testAttempt' and status
'failed' then 'passed';
history = progressModel.getTestHistory(): length 2, history[0].passed
isFalse, history[1].passed isTrue;
pushes[0][3].record.entityId == history[0].id and
pushes[0][4].record.entityId == history[1].id;
history[0].id != history[1].id; idsOf(pushes[0]).length == 5.

## Finish
Run the single file once with the command above and report the result
lines. Then stop. Do not fix any failure by changing Files 1–2, lib/, or
assertions; report it instead.
