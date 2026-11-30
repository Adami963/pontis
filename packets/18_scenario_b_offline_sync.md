# PACKET 18: Scenario B acceptance — offline sync for Spanish m-es-1 (non-RED test packet)

## Limits (read first)
- You create exactly three NEW files and nothing else:
  1. integration_test/support/flaky_progress_sync_service.dart
  2. integration_test/support/offline_driver.dart
  3. integration_test/scenarios/scenario_b_offline_sync_test.dart
- Never edit or create anything else. Frozen, never touch: everything in lib/, test/, scripts/, packets/ (other than reading), integration_test/support/scenario_driver.dart, integration_test/support/fake_progress_sync_service.dart, integration_test/scenarios/scenario_a_spanish_test.dart, test/.test_manifest.sha256, pubspec.yaml, pubspec.lock. lib/src/contract/domain_contract.dart must never be modified.
- Never run: git add, git commit, git stash, git checkout, git reset, or any git command that writes; ./scripts/freeze_tests.sh; ./scripts/run_verify.sh; flutter pub get/upgrade.
- You may run only: `flutter analyze`, `flutter test integration_test/scenarios/scenario_b_offline_sync_test.dart -d linux`, and read-only commands (cat, sed -n, grep, ls, wc, git status, git diff).
- The test IDs below are final. Do not search the SRS for them.
- Never use pumpAndSettle, real sleeps, Future.delayed or Timer in any of your files.
- Never call controller.operation or any model mutator. Read models only through query getters (getPendingSyncCount, isSyncing, getLastSyncError). All input goes through tester.tap / tester.enterText / tester.pageBack and the frozen helpers.

## Stop rule
If an expected value below does not hold when the app runs, STOP. Do not change the expected value and do not touch lib/. Report the test, the expected value, the actual value, and the lib/ code that produces it. You may fix only test mechanics inside your three files: finders, scrolling, frame counts (each pumpUntil maxFrames <= 40). Also STOP and report if any "Read first" check fails.

## Read first (read-only)
1. integration_test/support/scenario_driver.dart. Reuse its helpers exactly as declared (do not copy or re-implement them): pumpFrames, pumpUntil, tapKey, scrollTextOf, signUpAndOnboard, completeFlashcards, completeFillInBlank, completePronunciation, openProgress. Note tapKey's exact parameters.
   Check: scenario_a_spanish_test.dart calls completeFlashcards -> completeFillInBlank -> completePronunciation -> openProgress in sequence. Confirm from the helper code that after openProgress, `await tester.pageBack();` followed by pumping returns to the screen where completeFillInBlank can start. If not, STOP and report.
2. integration_test/scenarios/scenario_a_spanish_test.dart: copy its file structure (imports, IntegrationTestWidgetsFlutterBinding.ensureInitialized(), how it reads progress texts and badges, how it builds class-badge keys).
3. lib/src/view/user_progress_view.dart: confirm progress_sync_button ('Sync now', disabled while syncing or pending == 0), the progress_sync_error text, and what is rendered for progress_pending_count when pending is 0 (text "Pending sync: 0", or no widget).
4. lib/src/model/progress/user_progress_model.dart (syncPendingProgress, getPendingSyncCount, getLastSyncError, the SyncQueueItem enqueue near the end) and lib/src/model/progress/sync_queue_manager.dart. Confirm that a completed class enqueues one item whose record.entityId is the class id (c-es-1, c-es-2, c-es-3). If not, STOP and report.

## Facts (confirmed by discovery)
- Sync runs only when progress_sync_button is tapped. flushQueue pushes one snapshot of all pending items. On failure each pushed item gets retryCount + 1, stays queued, and the error is rethrown and stored (getLastSyncError). On success the pushed items are removed. Each new attempt clears the stored error first.
- Alert text for SyncNetworkException, exact:
  `No internet connection. Your progress is saved on this device and will sync when you reconnect.`
  Key progress_sync_error. It is a Text below the sync button, not a dialog.
- After c-es-1, c-es-2 and c-es-3 are complete, 3 items are pending (one per class). After c-es-1 only, 1 item is pending.
- Exercise views never sync. Nothing auto-syncs.

## File 1: integration_test/support/flaky_progress_sync_service.dart
- `class FlakyProgressSyncService implements ProgressSyncService` (import package:pontis/src/model/progress/progress_sync_service.dart and package:pontis/src/contract/domain_contract.dart).
- Constructor `FlakyProgressSyncService({int failFirstPushes = 1})`. Throw ArgumentError if failFirstPushes < 0.
- `pushRecords(List<SyncQueueItem> items) async`: store an unmodifiable copy in attempts. If failures remain, decrement and `throw const SyncNetworkException('offline-fake', 'simulated offline');`. Otherwise store the same copy in successfulPushes. No await, no delay, no timer.
- Getters: `List<List<SyncQueueItem>> get attempts`, `List<List<SyncQueueItem>> get successfulPushes` (both unmodifiable), `int get attemptCount`, `int get successCount`.
- Use a `///` doc comment saying it is a test fake. No other members.

## File 2: integration_test/support/offline_driver.dart
- `Future<({PontisAppWiring wiring, FlakyProgressSyncService sync})> buildOfflineApp(WidgetTester tester, {int failFirstPushes = 1})`. Build exactly:
  `PontisAppMain.build(PontisAppConfig(authDelay: Duration.zero, speechLatency: Duration.zero, denyFirstMicStartAtPhraseIndex: null, progressSyncService: sync))`
  (no clock argument). Then `await tester.pumpWidget(wiring.app);` and `await pumpUntil(tester, find.byKey(const Key('field_email')));`, mirroring buildApp in scenario_driver.dart.
- `Future<void> tapSyncNow(WidgetTester tester)`: tap progress_sync_button using the frozen tapKey helper, then `await pumpFrames(tester, 3);`.
- `bool syncButtonEnabled(WidgetTester tester)`: returns `tester.widget<ButtonStyleButton>(find.byKey(const Key('progress_sync_button'))).enabled`.
- `const String offlineAlertText = 'No internet connection. Your progress is saved on this device and will sync when you reconnect.';`

## File 3: integration_test/scenarios/scenario_b_offline_sync_test.dart
- One `group('Scenario B offline sync m-es-1', ...)` with exactly 4 testWidgets, named exactly as below. Each test calls buildOfflineApp (fresh app), then signUpAndOnboard.
- "Alert shown" means: `await pumpUntil(tester, find.byKey(const Key('progress_sync_error')));` and its text equals offlineAlertText (read it the way scenario A reads texts; scrollTextOf if needed).
- "Alert gone" means: `find.byKey(const Key('progress_sync_error'))` findsNothing while progress_sync_button findsOneWidget.
- "Pending N" means: `wiring.progressModel.getPendingSyncCount() == N` and the progress_pending_count text equals `Pending sync: N`. For N == 0, assert what user_progress_view.dart renders (see Read first 3) and say which in your report.

### B1 `SRS-4.2-1: a failed sync shows the non-blocking offline alert on My Progress`
failFirstPushes 1. completeFlashcards, completeFillInBlank, completePronunciation, openProgress. Expect pending 3, sync button enabled, alert absent. tapSyncNow. Expect: alert shown; `find.byType(AlertDialog)` and `find.byType(Dialog)` findsNothing; progress_sync_button findsOneWidget; syncButtonEnabled true; pending 3; `getLastSyncError()` isA<SyncNetworkException>(); `isSyncing()` false; attemptCount 1; attempts[0].length 3; successCount 0.

### B2 `SRS-4.2-2: after a failed sync the user keeps working and no progress is discarded`
failFirstPushes 1. completeFlashcards, openProgress. Expect pending 1. tapSyncNow. Expect alert shown, attemptCount 1, attempts[0].length 1. Then `await tester.pageBack();` and `await pumpFrames(tester);`. completeFillInBlank, completePronunciation (both must finish as in scenario A), openProgress. Expect: class badges c-es-1, c-es-2, c-es-3 read "Complete" (as scenario A reads them); pending 3; attemptCount still 1; successCount 0. Do not assert whether the alert is still shown here.

### B3 `SRS-4.1-6: retrying sync after reconnect (manual trigger) uploads every queued record`
failFirstPushes 1. Full flow (three classes), openProgress, tapSyncNow, alert shown. tapSyncNow again. Expect: alert gone; pending 0; syncButtonEnabled false; getLastSyncError() isNull; attemptCount 2; successCount 1; successfulPushes[0].length 3; the set of item ids in successfulPushes[0] has 3 elements and equals the set of item ids in attempts[0]; every item in successfulPushes[0] has retryCount 1; the set of record.entityId equals {'c-es-1', 'c-es-2', 'c-es-3'}.

### B4 `CONTRACT-P7-B1: two failed syncs then a success push each class record exactly once`
failFirstPushes 2. Full flow, openProgress. tapSyncNow -> alert shown. tapSyncNow -> alert shown, pending 3. tapSyncNow -> alert gone. Expect: attemptCount 3; successCount 1; each of attempts[0..2] has 3 items with the same id set; successfulPushes[0] has 3 unique ids, each retryCount 2; entityId set {'c-es-1', 'c-es-2', 'c-es-3'}; pending 0; syncButtonEnabled false.

## Done criteria
- `flutter analyze` reports no issues.
- `flutter test integration_test/scenarios/scenario_b_offline_sync_test.dart -d linux` passes 4/4.
- Report: the three files with line counts, the test summary, how pending 0 is rendered, the entityId confirmation, and any test-mechanics fix you made. Then stop. Do not freeze, verify or commit.
