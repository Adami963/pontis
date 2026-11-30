import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/entrypoint/pontis_app_main.dart';

import '../support/flaky_progress_sync_service.dart';
import '../support/offline_driver.dart';
import '../support/scenario_driver.dart';

Future<void> _expectAlertShown(WidgetTester tester) async {
  await pumpUntil(tester, find.byKey(const Key('progress_sync_error')));
  expect(
    await scrollTextOf(tester, const Key('progress_sync_error')),
    offlineAlertText,
  );
}

void _expectAlertGone() {
  expect(find.byKey(const Key('progress_sync_error')), findsNothing);
  expect(find.byKey(const Key('progress_sync_button')), findsOneWidget);
}

void _expectPending(
  WidgetTester tester,
  PontisAppWiring wiring,
  int expectedCount,
) {
  expect(wiring.progressModel.getPendingSyncCount(), expectedCount);
  expect(
    textOf(tester, const Key('progress_pending_count')),
    'Pending sync: $expectedCount',
  );
}

Future<void> _completeAllThreeClasses(WidgetTester tester) async {
  await completeFlashcards(tester);
  await completeFillInBlank(tester);
  await completePronunciation(tester);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Scenario B offline sync m-es-1', () {
    testWidgets(
      'SRS-4.2-1: a failed sync shows the non-blocking offline alert on My Progress',
      (WidgetTester tester) async {
        final ({PontisAppWiring wiring, FlakyProgressSyncService sync}) app =
            await buildOfflineApp(tester, failFirstPushes: 1);
        await signUpAndOnboard(tester);
        await _completeAllThreeClasses(tester);
        await openProgress(tester);

        _expectPending(tester, app.wiring, 3);
        expect(syncButtonEnabled(tester), isTrue);
        expect(find.byKey(const Key('progress_sync_error')), findsNothing);

        await tapSyncNow(tester);

        await _expectAlertShown(tester);
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.byType(Dialog), findsNothing);
        expect(find.byKey(const Key('progress_sync_button')), findsOneWidget);
        expect(syncButtonEnabled(tester), isTrue);
        _expectPending(tester, app.wiring, 3);
        expect(
          app.wiring.progressModel.getLastSyncError(),
          isA<SyncNetworkException>(),
        );
        expect(app.wiring.progressModel.isSyncing(), isFalse);
        expect(app.sync.attemptCount, 1);
        expect(app.sync.attempts[0].length, 3);
        expect(app.sync.successCount, 0);
      },
    );

    testWidgets(
      'SRS-4.2-2: after a failed sync the user keeps working and no progress is discarded',
      (WidgetTester tester) async {
        final ({PontisAppWiring wiring, FlakyProgressSyncService sync}) app =
            await buildOfflineApp(tester, failFirstPushes: 1);
        await signUpAndOnboard(tester);
        await completeFlashcards(tester);
        await openProgress(tester);

        _expectPending(tester, app.wiring, 1);

        await tapSyncNow(tester);

        await _expectAlertShown(tester);
        expect(app.sync.attemptCount, 1);
        expect(app.sync.attempts[0].length, 1);

        await tester.pageBack();
        await pumpFrames(tester);

        await completeFillInBlank(tester);
        await completePronunciation(tester);
        await openProgress(tester);

        expect(
          await scrollTextOf(tester, const Key('progress_class_c-es-1_badge')),
          'Complete',
        );
        expect(
          await scrollTextOf(tester, const Key('progress_class_c-es-2_badge')),
          'Complete',
        );
        expect(
          await scrollTextOf(tester, const Key('progress_class_c-es-3_badge')),
          'Complete',
        );
        _expectPending(tester, app.wiring, 3);
        expect(app.sync.attemptCount, 1);
        expect(app.sync.successCount, 0);
      },
    );

    testWidgets(
      'SRS-4.1-6: retrying sync after reconnect (manual trigger) uploads every queued record',
      (WidgetTester tester) async {
        final ({PontisAppWiring wiring, FlakyProgressSyncService sync}) app =
            await buildOfflineApp(tester, failFirstPushes: 1);
        await signUpAndOnboard(tester);
        await _completeAllThreeClasses(tester);
        await openProgress(tester);

        await tapSyncNow(tester);
        await _expectAlertShown(tester);

        await tapSyncNow(tester);

        _expectAlertGone();
        _expectPending(tester, app.wiring, 0);
        expect(syncButtonEnabled(tester), isFalse);
        expect(app.wiring.progressModel.getLastSyncError(), isNull);
        expect(app.sync.attemptCount, 2);
        expect(app.sync.successCount, 1);
        expect(app.sync.successfulPushes[0].length, 3);

        final Set<String> pushedIds =
            app.sync.successfulPushes[0].map((SyncQueueItem e) => e.id).toSet();
        final Set<String> attempt0Ids =
            app.sync.attempts[0].map((SyncQueueItem e) => e.id).toSet();
        expect(pushedIds.length, 3);
        expect(pushedIds, attempt0Ids);
        for (final SyncQueueItem item in app.sync.successfulPushes[0]) {
          expect(item.retryCount, 1);
        }
        expect(
          app.sync.successfulPushes[0]
              .map((SyncQueueItem e) => e.record.entityId)
              .toSet(),
          <String>{'c-es-1', 'c-es-2', 'c-es-3'},
        );
      },
    );

    testWidgets(
      'CONTRACT-P7-B1: two failed syncs then a success push each class record exactly once',
      (WidgetTester tester) async {
        final ({PontisAppWiring wiring, FlakyProgressSyncService sync}) app =
            await buildOfflineApp(tester, failFirstPushes: 2);
        await signUpAndOnboard(tester);
        await _completeAllThreeClasses(tester);
        await openProgress(tester);

        await tapSyncNow(tester);
        await _expectAlertShown(tester);

        await tapSyncNow(tester);
        await _expectAlertShown(tester);
        _expectPending(tester, app.wiring, 3);

        await tapSyncNow(tester);
        _expectAlertGone();

        expect(app.sync.attemptCount, 3);
        expect(app.sync.successCount, 1);

        final Set<String> expectedIds =
            app.sync.attempts[0].map((SyncQueueItem e) => e.id).toSet();
        expect(expectedIds.length, 3);
        for (int i = 0; i < 3; i++) {
          expect(app.sync.attempts[i].length, 3);
          expect(
            app.sync.attempts[i].map((SyncQueueItem e) => e.id).toSet(),
            expectedIds,
          );
        }

        final Set<String> pushedIds =
            app.sync.successfulPushes[0].map((SyncQueueItem e) => e.id).toSet();
        expect(pushedIds.length, 3);
        for (final SyncQueueItem item in app.sync.successfulPushes[0]) {
          expect(item.retryCount, 2);
        }
        expect(
          app.sync.successfulPushes[0]
              .map((SyncQueueItem e) => e.record.entityId)
              .toSet(),
          <String>{'c-es-1', 'c-es-2', 'c-es-3'},
        );
        _expectPending(tester, app.wiring, 0);
        expect(syncButtonEnabled(tester), isFalse);
      },
    );
  });
}
