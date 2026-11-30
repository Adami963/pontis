# PACKET 20: Edge case — microphone permission denial (Phase 7, Step 14; non-RED test packet)

## CRITICAL RULES
- Follow AGENTS.md. Create EXACTLY two new files:
  1. integration_test/support/mic_denial_driver.dart
  2. integration_test/edge/mic_denial_test.dart
- Do NOT modify, rename or delete any other file. Never touch lib/, test/, scripts/, pubspec.*,
  lib/src/contract/domain_contract.dart, or any existing file under integration_test/ (all frozen).
- Never run: git add, git commit, scripts/freeze_tests.sh, scripts/run_verify.sh, scripts/run_acceptance.sh.
- Allowed commands only: `dart format <the two new files>`,
  `flutter analyze integration_test/edge/mic_denial_test.dart integration_test/support/mic_denial_driver.dart`,
  `flutter test --no-pub integration_test/edge/mic_denial_test.dart -d linux`.
- These tests are written against WORKING code. If an assertion specified below fails, STOP and report the
  failure verbatim. Do not weaken, remove or reword any specified assertion, and never change lib/ to make a test pass.
  You may only fix your own mistakes (typos, imports, finder construction).
- Requirement IDs are given below. Do NOT grep or open the SRS to find IDs.
- Input only through taps via the helpers (tapKey). Never call any controller's `operation` and never call any
  model mutator; wiring models are used for GETTER assertions only.
- Never use pumpAndSettle, Future.delayed, Timer or sleep. Use pumpFrames / pumpUntil only.
- Do not import anything under lib/src/data/demo/ (no DEMO imports). Use string literals from this packet.
- The group() label must contain no requirement ID.

## Reusable frozen API (import, never edit)
integration_test/support/scenario_driver.dart: pumpFrames(tester,[n=2]), pumpUntil(tester, finder,{maxFrames:40}),
tapKey(tester, key,{frames:2}), textOf(tester, key), scrollTextOf(tester, key), isEnabled(tester, key),
signUpAndOnboard(tester), completeFlashcards(tester), completeFillInBlank(tester), openProgress(tester).
integration_test/support/fake_progress_sync_service.dart: FakeProgressSyncService (pushCount).
lib getters you may use: wiring.speechModel.getStatus(), getLastFailure(), getCurrentIndex(), getCompletedCount(),
isSetComplete(); wiring.progressModel.isClassComplete(id), getTestLock(id), getPendingSyncCount().
Enums: package:pontis/src/model/pronunciation/speech_session_state.dart (SpeechSessionStatus, SpeechFailure).

## File 1: integration_test/support/mic_denial_driver.dart (write exactly this)
```dart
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
```

## File 2: integration_test/edge/mic_denial_test.dart
Imports: package:flutter/material.dart, package:flutter_test/flutter_test.dart,
package:integration_test/integration_test.dart, package:pontis/src/entrypoint/pontis_app_main.dart,
package:pontis/src/model/pronunciation/speech_session_state.dart, ../support/fake_progress_sync_service.dart,
../support/scenario_driver.dart, ../support/mic_denial_driver.dart.
main(): IntegrationTestWidgetsFlutterBinding.ensureInitialized(); one group('Microphone denial edge cases', ...)
with exactly three testWidgets, names EXACTLY as below. Type each app variable as
`final ({PontisAppWiring wiring, FakeProgressSyncService sync}) app = await buildMicDenialApp(...)`.
Use find.descendant(of: find.byKey(const Key('spe_failure')), matching: find.text(micDeniedTitle)) for the title.

### T1 — comment line above it: `// Also covers SRS-3.2.3.3-PMFF-1 and SRS-4.2-2.`
Name: 'SRS-4.2-3: microphone denial shows a non-blocking message with Retry and Skip and keeps the user on the same phrase'
1. app = buildMicDenialApp(tester, denyAt: 0); signUpAndOnboard; openPronunciation.
2. expect textOf spe_counter == 'Phrase 1 of 4'; textOf spe_prompt == 'hola'.
3. tapMicExpectDenied.
4. expect: spe_failure findsOneWidget; title finder findsOneWidget; find.byType(AlertDialog) findsNothing;
   micLabel('Record') findsOneWidget; spe_status findsNothing; spe_result_pass and spe_result_fail findsNothing;
   textOf spe_counter == 'Phrase 1 of 4'; textOf spe_prompt == 'hola';
   isEnabled btn_failure_retry isTrue; isEnabled btn_skip isTrue; isEnabled btn_next isFalse.
5. getters: speechModel.getStatus() == SpeechSessionStatus.idle; getLastFailure() == SpeechFailure.microphone;
   getCurrentIndex() == 0; getCompletedCount() == 0; isSetComplete() isFalse;
   progressModel.isClassComplete('c-es-3') isFalse; getPendingSyncCount() == 0; app.sync.pushCount == 0.

### T2 — comment line above it: `// Also covers SRS-4.2-3.`
Name: 'SRS-3.2.3.3-PMFF-2: Retry after microphone denial records normally, fails then passes, and Next advances to phrase 2'
1. app = buildMicDenialApp(tester, denyAt: 0); signUpAndOnboard; openPronunciation; tapMicExpectDenied.
2. tapKey btn_failure_retry; pumpUntil micLabel('Stop').
3. expect spe_failure findsNothing; textOf spe_status == 'Recording…' (U+2026);
   speechModel.getStatus() == SpeechSessionStatus.recording; getLastFailure() isNull.
4. tapKey btn_mic; pumpUntil spe_result_fail. expect textOf spe_score == 'Score: 50%';
   textOf spe_heard == 'We heard: ho'; isEnabled btn_next isFalse; spe_failure findsNothing.
5. recordAndStop(tester, const Key('spe_result_pass')). expect textOf spe_score == 'Score: 100%';
   isEnabled btn_next isTrue; spe_failure findsNothing; getCompletedCount() == 1; getLastFailure() isNull.
6. tapKey btn_next; pumpUntil find.text('Phrase 2 of 4'). expect textOf spe_prompt == 'buenos días';
   getCurrentIndex() == 1; app.sync.pushCount == 0.

### T3 — comment line above it: `// Also covers SRS-3.2.3.3-PMFF-2 (skip without halting progression) and SRS-4.2-3.`
Name: 'SRS-3.2.6.3-HCR-3: skipping the denied last phrase completes class c-es-3 and unlocks module test t-es-1'
1. app = buildMicDenialApp(tester, denyAt: 3); signUpAndOnboard; completeFlashcards; completeFillInBlank;
   openPronunciation.
2. For i = 1..3 with phrases ['hola', 'buenos días', 'gracias']: expect spe_counter == 'Phrase $i of 4' and
   spe_prompt == phrases[i-1]; recordAndStop(spe_result_fail); recordAndStop(spe_result_pass);
   expect spe_failure findsNothing; tapKey btn_next; pumpUntil find.text('Phrase ${i + 1} of 4').
3. expect spe_prompt == 'por favor'; tapMicExpectDenied; expect title finder findsOneWidget;
   textOf spe_counter == 'Phrase 4 of 4'; isEnabled btn_skip isTrue.
4. tapKey btn_skip; pumpUntil spe_set_complete. expect find.text('4 of 4 phrases done') findsOneWidget;
   spe_failure findsNothing.
5. getters: speechModel.isSetComplete() isTrue; getCompletedCount() == 4;
   progressModel.isClassComplete('c-es-1'), ('c-es-2'), ('c-es-3') all isTrue; getTestLock('t-es-1') isNull;
   getPendingSyncCount() == 3; app.sync.pushCount == 0.
6. await tester.pageBack(); pumpFrames(tester, 8); pumpUntil nav_progress; openProgress.
7. expect await scrollTextOf(tester, const Key('progress_class_c-es-3_badge')) == 'Complete';
   await scrollTextOf(tester, const Key('progress_module_m-es-1_test_lock')) == 'Test unlocked';
   await scrollTextOf(tester, const Key('progress_pending_count')) == 'Pending sync: 3'.

## Finish
Run dart format and flutter analyze on the two files (expect "No issues found!"), then run the single test file
once. Report: the analyze output, the test summary line, and the list of files you created. Stop. Do not stage anything.
