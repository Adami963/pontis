import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pontis/src/entrypoint/pontis_app_main.dart';
import 'package:pontis/src/model/pronunciation/speech_session_state.dart';

import '../support/fake_progress_sync_service.dart';
import '../support/mic_denial_driver.dart';
import '../support/scenario_driver.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Microphone denial edge cases', () {
    // Also covers SRS-3.2.3.3-PMFF-1 and SRS-4.2-2.
    testWidgets(
      'SRS-4.2-3: microphone denial shows a non-blocking message with Retry and Skip and keeps the user on the same phrase',
      (WidgetTester tester) async {
        final ({PontisAppWiring wiring, FakeProgressSyncService sync}) app =
            await buildMicDenialApp(tester, denyAt: 0);
        await signUpAndOnboard(tester);
        await openPronunciation(tester);

        expect(textOf(tester, const Key('spe_counter')), 'Phrase 1 of 4');
        expect(textOf(tester, const Key('spe_prompt')), 'hola');

        await tapMicExpectDenied(tester);

        final Finder titleFinder = find.descendant(
          of: find.byKey(const Key('spe_failure')),
          matching: find.text(micDeniedTitle),
        );
        expect(find.byKey(const Key('spe_failure')), findsOneWidget);
        expect(titleFinder, findsOneWidget);
        expect(find.byType(AlertDialog), findsNothing);
        expect(micLabel('Record'), findsOneWidget);
        expect(find.byKey(const Key('spe_status')), findsNothing);
        expect(find.byKey(const Key('spe_result_pass')), findsNothing);
        expect(find.byKey(const Key('spe_result_fail')), findsNothing);
        expect(textOf(tester, const Key('spe_counter')), 'Phrase 1 of 4');
        expect(textOf(tester, const Key('spe_prompt')), 'hola');
        expect(isEnabled(tester, const Key('btn_failure_retry')), isTrue);
        expect(isEnabled(tester, const Key('btn_skip')), isTrue);
        expect(isEnabled(tester, const Key('btn_next')), isFalse);

        expect(app.wiring.speechModel.getStatus(), SpeechSessionStatus.idle);
        expect(
          app.wiring.speechModel.getLastFailure(),
          SpeechFailure.microphone,
        );
        expect(app.wiring.speechModel.getCurrentIndex(), 0);
        expect(app.wiring.speechModel.getCompletedCount(), 0);
        expect(app.wiring.speechModel.isSetComplete(), isFalse);
        expect(app.wiring.progressModel.isClassComplete('c-es-3'), isFalse);
        expect(app.wiring.progressModel.getPendingSyncCount(), 0);
        expect(app.sync.pushCount, 0);
      },
    );

    // Also covers SRS-4.2-3.
    testWidgets(
      'SRS-3.2.3.3-PMFF-2: Retry after microphone denial records normally, fails then passes, and Next advances to phrase 2',
      (WidgetTester tester) async {
        final ({PontisAppWiring wiring, FakeProgressSyncService sync}) app =
            await buildMicDenialApp(tester, denyAt: 0);
        await signUpAndOnboard(tester);
        await openPronunciation(tester);
        await tapMicExpectDenied(tester);

        await tapKey(tester, const Key('btn_failure_retry'));
        await pumpUntil(tester, micLabel('Stop'));

        expect(find.byKey(const Key('spe_failure')), findsNothing);
        expect(textOf(tester, const Key('spe_status')), 'Recording…');
        expect(
          app.wiring.speechModel.getStatus(),
          SpeechSessionStatus.recording,
        );
        expect(app.wiring.speechModel.getLastFailure(), isNull);

        await tapKey(tester, const Key('btn_mic'));
        await pumpUntil(tester, find.byKey(const Key('spe_result_fail')));
        expect(textOf(tester, const Key('spe_score')), 'Score: 50%');
        expect(textOf(tester, const Key('spe_heard')), 'We heard: ho');
        expect(isEnabled(tester, const Key('btn_next')), isFalse);
        expect(find.byKey(const Key('spe_failure')), findsNothing);

        await recordAndStop(tester, const Key('spe_result_pass'));
        expect(textOf(tester, const Key('spe_score')), 'Score: 100%');
        expect(isEnabled(tester, const Key('btn_next')), isTrue);
        expect(find.byKey(const Key('spe_failure')), findsNothing);
        expect(app.wiring.speechModel.getCompletedCount(), 1);
        expect(app.wiring.speechModel.getLastFailure(), isNull);

        await tapKey(tester, const Key('btn_next'));
        await pumpUntil(tester, find.text('Phrase 2 of 4'));
        expect(textOf(tester, const Key('spe_prompt')), 'buenos días');
        expect(app.wiring.speechModel.getCurrentIndex(), 1);
        expect(app.sync.pushCount, 0);
      },
    );

    // Also covers SRS-3.2.3.3-PMFF-2 (skip without halting progression) and SRS-4.2-3.
    testWidgets(
      'SRS-3.2.6.3-HCR-3: skipping the denied last phrase completes class c-es-3 and unlocks module test t-es-1',
      (WidgetTester tester) async {
        final ({PontisAppWiring wiring, FakeProgressSyncService sync}) app =
            await buildMicDenialApp(tester, denyAt: 3);
        await signUpAndOnboard(tester);
        await completeFlashcards(tester);
        await completeFillInBlank(tester);
        await openPronunciation(tester);

        const List<String> phrases = <String>[
          'hola',
          'buenos días',
          'gracias',
        ];
        for (int i = 1; i <= phrases.length; i++) {
          expect(textOf(tester, const Key('spe_counter')), 'Phrase $i of 4');
          expect(textOf(tester, const Key('spe_prompt')), phrases[i - 1]);
          await recordAndStop(tester, const Key('spe_result_fail'));
          await recordAndStop(tester, const Key('spe_result_pass'));
          expect(find.byKey(const Key('spe_failure')), findsNothing);
          await tapKey(tester, const Key('btn_next'));
          await pumpUntil(tester, find.text('Phrase ${i + 1} of 4'));
        }

        expect(textOf(tester, const Key('spe_prompt')), 'por favor');
        await tapMicExpectDenied(tester);
        final Finder titleFinder = find.descendant(
          of: find.byKey(const Key('spe_failure')),
          matching: find.text(micDeniedTitle),
        );
        expect(titleFinder, findsOneWidget);
        expect(textOf(tester, const Key('spe_counter')), 'Phrase 4 of 4');
        expect(isEnabled(tester, const Key('btn_skip')), isTrue);

        await tapKey(tester, const Key('btn_skip'));
        await pumpUntil(tester, find.byKey(const Key('spe_set_complete')));
        expect(find.text('4 of 4 phrases done'), findsOneWidget);
        expect(find.byKey(const Key('spe_failure')), findsNothing);

        expect(app.wiring.speechModel.isSetComplete(), isTrue);
        expect(app.wiring.speechModel.getCompletedCount(), 4);
        expect(app.wiring.progressModel.isClassComplete('c-es-1'), isTrue);
        expect(app.wiring.progressModel.isClassComplete('c-es-2'), isTrue);
        expect(app.wiring.progressModel.isClassComplete('c-es-3'), isTrue);
        expect(app.wiring.progressModel.getTestLock('t-es-1'), isNull);
        expect(app.wiring.progressModel.getPendingSyncCount(), 3);
        expect(app.sync.pushCount, 0);

        await tester.pageBack();
        await pumpFrames(tester, 8);
        await pumpUntil(tester, find.byKey(const Key('nav_progress')));
        await openProgress(tester);

        expect(
          await scrollTextOf(
            tester,
            const Key('progress_class_c-es-3_badge'),
          ),
          'Complete',
        );
        expect(
          await scrollTextOf(
            tester,
            const Key('progress_module_m-es-1_test_lock'),
          ),
          'Test unlocked',
        );
        expect(
          await scrollTextOf(tester, const Key('progress_pending_count')),
          'Pending sync: 3',
        );
      },
    );
  });
}
