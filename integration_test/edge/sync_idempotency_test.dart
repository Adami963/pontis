import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/entrypoint/pontis_app_main.dart';

import '../support/fake_progress_sync_service.dart';
import '../support/gated_progress_sync_service.dart';
import '../support/module_test_driver.dart';
import '../support/offline_driver.dart';
import '../support/scenario_driver.dart';
import '../support/sync_idempotency_driver.dart';

Future<void> _leaveScreen(WidgetTester tester, Key gone) async {
  await tester.pageBack();
  for (int i = 0; i < 40; i++) {
    await tester.pump(const Duration(milliseconds: 50));
    if (find.byKey(gone).evaluate().isEmpty) {
      await pumpFrames(tester);
      return;
    }
  }
  fail('_leaveScreen: $gone still present after 40 frames');
}

Future<({PontisAppWiring wiring, GatedProgressSyncService sync})>
    _startInFlightFlashcardSync(WidgetTester tester) async {
  final ({PontisAppWiring wiring, GatedProgressSyncService sync}) app =
      await buildGatedApp(tester);
  await signUpAndOnboard(tester);
  await completeFlashcards(tester);
  await openProgress(tester);
  await tapSyncNow(tester);

  await pumpUntil(tester, find.byKey(const Key('progress_sync_spinner')));
  expect(app.sync.hasOpenPush, isTrue);
  expect(app.wiring.progressModel.isSyncing(), isTrue);
  expect(isEnabled(tester, const Key('progress_sync_button')), isFalse);
  expect(app.sync.attemptCount, 1);
  return app;
}

Future<void> _completeFillInBlankWhileSyncOpen(
  WidgetTester tester,
  ({PontisAppWiring wiring, GatedProgressSyncService sync}) app,
) async {
  await _leaveScreen(tester, const Key('progress_overall_percent'));
  await completeFillInBlank(tester);
  expect(app.wiring.progressModel.getPendingSyncCount(), 2);
  expect(app.wiring.progressModel.isSyncing(), isTrue);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Sync idempotency edge cases', () {
    // Also covers SRS-3.2.6.3-OPS-2.
    testWidgets(
      'SRS-4.1-6: two successful syncs with new work between push each class record exactly once',
      (WidgetTester tester) async {
        final ({PontisAppWiring wiring, FakeProgressSyncService sync}) app =
            await buildApp(tester);
        await signUpAndOnboard(tester);
        await completeFlashcards(tester);
        await openProgress(tester);

        expect(
          textOf(tester, const Key('progress_pending_count')),
          pendingText(1),
        );
        await tapSyncNow(tester);
        await pumpUntil(tester, find.text(pendingText(0)));
        expect(app.sync.pushCount, 1);

        await _leaveScreen(tester, const Key('progress_overall_percent'));
        await completeFillInBlank(tester);
        await openProgress(tester);
        expect(
          textOf(tester, const Key('progress_pending_count')),
          pendingText(1),
        );

        await tapSyncNow(tester);
        await pumpUntil(tester, find.text(pendingText(0)));

        expect(app.sync.pushCount, 2);
        expect(entityIdsOf(app.sync.pushes[0]), <String>['c-es-1']);
        expect(entityIdsOf(app.sync.pushes[1]), <String>['c-es-2']);
        expect(
          idsOf(app.sync.pushes[0]).intersection(idsOf(app.sync.pushes[1])),
          isEmpty,
        );
        for (final List<SyncQueueItem> batch in app.sync.pushes) {
          for (final SyncQueueItem item in batch) {
            expect(item.record.entityType, 'class');
            expect(item.record.status, 'complete');
          }
        }
        expect(app.wiring.progressModel.getPendingSyncCount(), 0);
        expect(app.wiring.progressModel.isSyncing(), isFalse);
      },
    );

    // Also covers SRS-4.1-6 and SRS-3.2.6.3-OPS-2.
    testWidgets(
      'CONTRACT-P7-F1: work recorded while a sync is in flight is kept and pushed once in the next sync',
      (WidgetTester tester) async {
        final ({PontisAppWiring wiring, GatedProgressSyncService sync}) app =
            await _startInFlightFlashcardSync(tester);

        await tapKey(tester, const Key('progress_sync_button'));
        expect(app.sync.attemptCount, 1);

        await _completeFillInBlankWhileSyncOpen(tester, app);

        app.sync.releaseNext();
        await pumpFrames(tester, 3);
        expect(app.sync.successCount, 1);
        expect(app.wiring.progressModel.isSyncing(), isFalse);
        expect(app.wiring.progressModel.getPendingSyncCount(), 1);

        await openProgress(tester);
        expect(
          textOf(tester, const Key('progress_pending_count')),
          pendingText(1),
        );
        expect(find.byKey(const Key('progress_sync_spinner')), findsNothing);
        expect(isEnabled(tester, const Key('progress_sync_button')), isTrue);

        await tapSyncNow(tester);
        expect(app.sync.attemptCount, 2);
        app.sync.releaseNext();
        await pumpUntil(tester, find.text(pendingText(0)));

        expect(app.sync.successCount, 2);
        expect(
          entityIdsOf(app.sync.successfulPushes[0]),
          <String>['c-es-1'],
        );
        expect(
          entityIdsOf(app.sync.successfulPushes[1]),
          <String>['c-es-2'],
        );
        expect(app.sync.attempts[0].length, 1);
        expect(
          idsOf(app.sync.successfulPushes[0])
              .intersection(idsOf(app.sync.successfulPushes[1])),
          isEmpty,
        );
        expect(app.sync.hasOpenPush, isFalse);
      },
    );

    // Also covers SRS-4.2-1, SRS-4.2-2 and SRS-4.1-6.
    testWidgets(
      'CONTRACT-P7-F2: an in-flight sync that fails retries only its own records and keeps new work unchanged',
      (WidgetTester tester) async {
        final ({PontisAppWiring wiring, GatedProgressSyncService sync}) app =
            await _startInFlightFlashcardSync(tester);

        await _completeFillInBlankWhileSyncOpen(tester, app);

        app.sync.failNext();
        await pumpFrames(tester, 3);
        expect(app.wiring.progressModel.isSyncing(), isFalse);
        expect(app.wiring.progressModel.getPendingSyncCount(), 2);
        expect(app.sync.successCount, 0);

        await openProgress(tester);
        expect(
          textOf(tester, const Key('progress_pending_count')),
          pendingText(2),
        );
        expect(
          textOf(tester, const Key('progress_sync_error')),
          offlineAlertText,
        );
        expect(find.byType(AlertDialog), findsNothing);
        expect(isEnabled(tester, const Key('progress_sync_button')), isTrue);

        await tapSyncNow(tester);
        app.sync.releaseNext();
        await pumpUntil(tester, find.text(pendingText(0)));

        expect(app.sync.attemptCount, 2);
        expect(app.sync.successCount, 1);
        expect(app.sync.attempts[0].length, 1);
        expect(app.sync.attempts[0][0].retryCount, 0);
        expect(app.sync.successfulPushes[0].length, 2);
        expect(app.sync.successfulPushes[0][0].record.entityId, 'c-es-1');
        expect(
          app.sync.successfulPushes[0][0].id,
          app.sync.attempts[0][0].id,
        );
        expect(app.sync.successfulPushes[0][0].retryCount, 1);
        expect(app.sync.successfulPushes[0][1].record.entityId, 'c-es-2');
        expect(app.sync.successfulPushes[0][1].retryCount, 0);
        expect(idsOf(app.sync.successfulPushes[0]).length, 2);
        expect(find.byKey(const Key('progress_sync_error')), findsNothing);
        expect(app.sync.hasOpenPush, isFalse);
      },
    );

    // Also covers SRS-3.2.6.3-OPS-1 and SRS-3.2.6.3-MTH-1.
    testWidgets(
      'CONTRACT-P7-F3: a failed attempt and a retake sync as two distinct test records with each class once',
      (WidgetTester tester) async {
        final ({PontisAppWiring wiring, FakeProgressSyncService sync}) app =
            await buildApp(tester);
        await signUpAndOnboard(tester);
        await completeFlashcards(tester);
        await completeFillInBlank(tester);
        await completePronunciation(tester);

        await openModuleTest(tester);
        await startModuleTest(tester);
        await answerModuleTest(tester, <int>[0, 0, 1, 1]);
        expect(
          textOf(tester, const Key('mt_final_score')),
          'Score: 50%',
        );
        expect(textOf(tester, const Key('mt_outcome')), 'Failed');
        await _leaveScreen(tester, const Key('mt_summary'));

        await openModuleTest(tester);
        expect(find.byKey(const Key('mt_summary')), findsOneWidget);
        await retakeModuleTest(tester);
        await answerModuleTest(tester, <int>[0, 0, 0, 1]);
        expect(
          textOf(tester, const Key('mt_final_score')),
          'Score: 75%',
        );
        expect(textOf(tester, const Key('mt_outcome')), 'Passed');
        await _leaveScreen(tester, const Key('mt_summary'));

        await openProgress(tester);
        expect(
          textOf(tester, const Key('progress_pending_count')),
          pendingText(5),
        );
        await tapSyncNow(tester);
        await pumpUntil(tester, find.text(pendingText(0)));

        expect(app.sync.pushCount, 1);
        final List<SyncQueueItem> pushed = app.sync.pushes[0];
        expect(pushed.length, 5);
        expect(
          entityIdsOf(pushed).sublist(0, 3),
          <String>['c-es-1', 'c-es-2', 'c-es-3'],
        );
        for (int i = 0; i < 3; i++) {
          expect(pushed[i].record.entityType, 'class');
          expect(pushed[i].record.status, 'complete');
        }
        expect(pushed[3].record.entityType, 'testAttempt');
        expect(pushed[3].record.status, 'failed');
        expect(pushed[4].record.entityType, 'testAttempt');
        expect(pushed[4].record.status, 'passed');

        final List<TestAttempt> history =
            app.wiring.progressModel.getTestHistory();
        expect(history.length, 2);
        expect(history[0].passed, isFalse);
        expect(history[1].passed, isTrue);
        expect(pushed[3].record.entityId, history[0].id);
        expect(pushed[4].record.entityId, history[1].id);
        expect(history[0].id, isNot(history[1].id));
        expect(idsOf(pushed).length, 5);
      },
    );
  });
}
