import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pontis/src/entrypoint/pontis_app_main.dart';

import 'fake_progress_sync_service.dart';
import 'scenario_driver.dart';

const String micDeniedTitle = 'Microphone unavailable or permission denied.';

Future<({PontisAppWiring wiring, FakeProgressSyncService sync})>
    buildMicDenialApp(
  WidgetTester tester, {
  required int denyAt,
}) async {
  final FakeProgressSyncService sync = FakeProgressSyncService();
  final PontisAppWiring wiring = PontisAppMain.build(
    PontisAppConfig(
      authDelay: Duration.zero,
      speechLatency: Duration.zero,
      denyFirstMicStartAtPhraseIndex: denyAt,
      progressSyncService: sync,
    ),
  );
  await tester.pumpWidget(wiring.app);
  await pumpUntil(tester, find.byKey(const Key('field_email')));
  return (wiring: wiring, sync: sync);
}

Finder micLabel(String label) => find.descendant(
      of: find.byKey(const Key('btn_mic')),
      matching: find.text(label),
    );

Future<void> openPronunciation(WidgetTester tester) async {
  await tapKey(tester, const Key('nav_pronunciation'));
  await pumpUntil(tester, find.byKey(const Key('spe_prompt')));
  await pumpFrames(tester, 8);
}

Future<void> recordAndStop(WidgetTester tester, Key resultKey) async {
  await tapKey(tester, const Key('btn_mic'));
  await pumpUntil(tester, micLabel('Stop'));
  await tapKey(tester, const Key('btn_mic'));
  await pumpUntil(tester, find.byKey(resultKey));
}

Future<void> tapMicExpectDenied(WidgetTester tester) async {
  await tapKey(tester, const Key('btn_mic'));
  await pumpUntil(tester, find.byKey(const Key('spe_failure')));
  await pumpFrames(tester);
}
