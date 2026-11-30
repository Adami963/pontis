import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/entrypoint/pontis_app_main.dart';

import '../support/fake_progress_sync_service.dart';
import '../support/module_test_driver.dart';
import '../support/scenario_driver.dart';

const String moduleId = 'm-es-1';

// Correct option index for all four t-es-1 questions is 0 (DEMO data,
// lib/src/data/demo/demo_module_test.dart; not imported per ruling G1).
const int correctOptionIndex = 0;
const int wrongOptionIndex = 1;

Future<void> _leaveScreen(WidgetTester tester) async {
  await tester.pageBack();
  await pumpFrames(tester);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Scenario C module test gating m-es-1', () {
    testWidgets(
      'SRS-3.2.4.2-SR-1: the module test stays locked until every class is complete, then unlocks',
      (WidgetTester tester) async {
        final ({PontisAppWiring wiring, FakeProgressSyncService sync}) app =
            await buildApp(tester);
        await signUpAndOnboard(tester);

        await openModuleTest(tester);
        expect(
          textOf(tester, const Key('mt_lock')),
          'Test locked: complete c-es-1',
        );
        expect(find.byKey(const Key('btn_start')), findsNothing);
        await _leaveScreen(tester);

        await openProgress(tester);
        expect(
          await scrollTextOf(
            tester,
            const Key('progress_module_${moduleId}_test_lock'),
          ),
          'Test locked: complete c-es-1',
        );
        expect(
          await scrollTextOf(
            tester,
            const Key('progress_module_${moduleId}_test'),
          ),
          'Test: not taken',
        );
        await _leaveScreen(tester);

        await completeFlashcards(tester);
        await openProgress(tester);
        expect(
          await scrollTextOf(
            tester,
            const Key('progress_module_${moduleId}_test_lock'),
          ),
          'Test locked: complete c-es-2',
        );
        await _leaveScreen(tester);

        await completeFillInBlank(tester);
        await openProgress(tester);
        expect(
          await scrollTextOf(
            tester,
            const Key('progress_module_${moduleId}_test_lock'),
          ),
          'Test locked: complete c-es-3',
        );
        await _leaveScreen(tester);

        await completePronunciation(tester);
        await openProgress(tester);
        expect(
          await scrollTextOf(
            tester,
            const Key('progress_module_${moduleId}_test_lock'),
          ),
          'Test unlocked',
        );
        expect(
          await scrollTextOf(
            tester,
            const Key('progress_module_${moduleId}_test'),
          ),
          'Test: not taken',
        );
        await _leaveScreen(tester);

        await openModuleTest(tester);
        expect(find.byKey(const Key('btn_start')), findsOneWidget);
        expect(find.byKey(const Key('mt_lock')), findsNothing);
        expect(
          textOf(tester, const Key('mt_info')),
          '4 questions · passing score 70%',
        );

        expect(app.wiring.progressModel.getTestHistory(), isEmpty);
        expect(app.sync.pushCount, 0);
      },
    );

    testWidgets(
      'SRS-3.2.6.3-HCR-5: passing the unlocked module test at its passing score completes module m-es-1',
      (WidgetTester tester) async {
        final ({PontisAppWiring wiring, FakeProgressSyncService sync}) app =
            await buildApp(tester);
        await signUpAndOnboard(tester);

        await completeFlashcards(tester);
        await completeFillInBlank(tester);
        await completePronunciation(tester);

        await openModuleTest(tester);
        await startModuleTest(tester);
        expect(
          textOf(tester, const Key('mt_counter')),
          'Question 1 of 4',
        );

        await selectAndSubmit(tester, correctOptionIndex);
        await goToNextQuestion(tester);
        await selectAndSubmit(tester, correctOptionIndex);
        await goToNextQuestion(tester);
        await selectAndSubmit(tester, correctOptionIndex);
        await goToNextQuestion(tester);
        await selectAndSubmit(tester, wrongOptionIndex);
        expect(find.byKey(const Key('mt_result_incorrect')), findsOneWidget);
        expect(
          find.byKey(const Key('mt_correct_$correctOptionIndex')),
          findsOneWidget,
        );
        await finishModuleTest(tester);

        expect(
          textOf(tester, const Key('mt_final_score')),
          'Score: 75%',
        );
        expect(
          textOf(tester, const Key('mt_outcome')),
          'Passed',
        );
        expect(
          textOf(tester, const Key('mt_summary_passing')),
          'Passing score: 70%',
        );
        await _leaveScreen(tester);

        await openProgress(tester);
        expect(
          await scrollTextOf(
            tester,
            const Key('progress_module_${moduleId}_percent'),
          ),
          '100%',
        );
        expect(
          await scrollTextOf(
            tester,
            const Key('progress_module_${moduleId}_badge'),
          ),
          'Complete',
        );
        expect(
          await scrollTextOf(
            tester,
            const Key('progress_module_${moduleId}_test'),
          ),
          'Test: best 75, 1 attempts',
        );
        expect(
          await scrollTextOf(
            tester,
            const Key('progress_module_${moduleId}_test_lock'),
          ),
          'Test unlocked',
        );
        expect(
          await scrollTextOf(tester, const Key('progress_pending_count')),
          'Pending sync: 4',
        );

        final List<TestAttempt> history =
            app.wiring.progressModel.getTestHistory();
        expect(history.length, 1);
        expect(history[0].testId, 't-es-1');
        expect(history[0].score, 75);
        expect(history[0].passed, isTrue);
        expect(app.sync.pushCount, 0);
      },
    );

    testWidgets(
      'SRS-3.2.6.2-SR-1: a failed attempt leaves the module incomplete and a passing retake completes it with history',
      (WidgetTester tester) async {
        final ({PontisAppWiring wiring, FakeProgressSyncService sync}) app =
            await buildApp(tester);
        await signUpAndOnboard(tester);

        await completeFlashcards(tester);
        await completeFillInBlank(tester);
        await completePronunciation(tester);

        await openModuleTest(tester);
        await startModuleTest(tester);
        await answerModuleTest(tester, <int>[
          correctOptionIndex,
          correctOptionIndex,
          wrongOptionIndex,
          wrongOptionIndex,
        ]);
        expect(
          textOf(tester, const Key('mt_final_score')),
          'Score: 50%',
        );
        expect(
          textOf(tester, const Key('mt_outcome')),
          'Failed',
        );
        await _leaveScreen(tester);

        await openProgress(tester);
        expect(
          await scrollTextOf(
            tester,
            const Key('progress_module_${moduleId}_percent'),
          ),
          '75%',
        );
        expect(
          await scrollTextOf(
            tester,
            const Key('progress_module_${moduleId}_badge'),
          ),
          'In progress',
        );
        expect(
          await scrollTextOf(
            tester,
            const Key('progress_module_${moduleId}_test'),
          ),
          'Test: best 50, 1 attempts',
        );
        expect(
          await scrollTextOf(
            tester,
            const Key('progress_module_${moduleId}_test_lock'),
          ),
          'Test unlocked',
        );
        expect(
          await scrollTextOf(tester, const Key('progress_pending_count')),
          'Pending sync: 4',
        );
        await _leaveScreen(tester);

        await openModuleTest(tester);
        expect(find.byKey(const Key('mt_summary')), findsOneWidget);
        await retakeModuleTest(tester);
        await answerModuleTest(tester, <int>[
          correctOptionIndex,
          correctOptionIndex,
          correctOptionIndex,
          correctOptionIndex,
        ]);
        expect(
          textOf(tester, const Key('mt_final_score')),
          'Score: 100%',
        );
        expect(
          textOf(tester, const Key('mt_outcome')),
          'Passed',
        );
        await _leaveScreen(tester);

        await openProgress(tester);
        expect(
          await scrollTextOf(
            tester,
            const Key('progress_module_${moduleId}_percent'),
          ),
          '100%',
        );
        expect(
          await scrollTextOf(
            tester,
            const Key('progress_module_${moduleId}_badge'),
          ),
          'Complete',
        );
        expect(
          await scrollTextOf(
            tester,
            const Key('progress_module_${moduleId}_test'),
          ),
          'Test: best 100, 2 attempts',
        );
        expect(
          await scrollTextOf(tester, const Key('progress_pending_count')),
          'Pending sync: 5',
        );

        final List<TestAttempt> history =
            app.wiring.progressModel.getTestHistory();
        expect(history.length, 2);
        expect(history[0].score, 50);
        expect(history[0].passed, isFalse);
        expect(history[1].score, 100);
        expect(history[1].passed, isTrue);
        expect(app.sync.pushCount, 0);
      },
    );
  });
}
