import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pontis/src/entrypoint/pontis_app_main.dart';

import 'flaky_progress_sync_service.dart';
import 'scenario_driver.dart';

const String offlineAlertText =
    'No internet connection. Your progress is saved on this device and will sync when you reconnect.';

Future<({PontisAppWiring wiring, FlakyProgressSyncService sync})>
    buildOfflineApp(
  WidgetTester tester, {
  int failFirstPushes = 1,
}) async {
  final FlakyProgressSyncService sync = FlakyProgressSyncService(
    failFirstPushes: failFirstPushes,
  );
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

Future<void> tapSyncNow(WidgetTester tester) async {
  await tapKey(tester, const Key('progress_sync_button'));
  await pumpFrames(tester, 3);
}

bool syncButtonEnabled(WidgetTester tester) {
  return tester
      .widget<ButtonStyleButton>(find.byKey(const Key('progress_sync_button')))
      .enabled;
}
