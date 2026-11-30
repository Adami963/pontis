import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pontis/src/entrypoint/pontis_app_main.dart';

import '../support/fake_progress_sync_service.dart';
import '../support/scenario_driver.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Scenario A Spanish m-es-1', () {
    // Also covers SRS-3.2.5.2-SR-1 and SR-2.
    testWidgets(
      'SRS-3.2.5.2-SR-3: new DEMO account signs up and completes Spanish onboarding, reaching the dashboard with progress loaded',
      (WidgetTester tester) async {
        final ({PontisAppWiring wiring, FakeProgressSyncService sync}) app =
            await buildApp(tester);
        await signUpAndOnboard(tester);

        expect(find.byKey(const Key('nav_progress')), findsOneWidget);
        expect(find.byKey(const Key('nav_fill_in_blank')), findsOneWidget);
        expect(find.byKey(const Key('nav_pronunciation')), findsOneWidget);
        expect(find.byKey(const Key('nav_module_test')), findsOneWidget);
        expect(find.text('Hola'), findsOneWidget);
        expect(
          textOf(tester, const Key('flashcard_remaining')),
          '3 cards remaining',
        );

        expect(app.wiring.authModel.isAuthenticated(), isTrue);
        expect(
          app.wiring.authModel.getCurrentUser()?.email,
          scenarioEmail,
        );
        expect(
          app.wiring.onboardingModel.getPreferences().selectedLanguageCode,
          'es',
        );
        expect(
          app.wiring.onboardingModel.getPreferences().experienceLevel,
          'complete_beginner',
        );
        expect(app.wiring.progressModel.getUserProgress(), isNotNull);
        expect(app.wiring.progressModel.getPendingSyncCount(), 0);
        expect(app.sync.pushCount, 0);
      },
    );

    testWidgets(
      'SRS-3.2.6.3-HCR-1: rating every card of the DEMO deck once completes flashcard class c-es-1',
      (WidgetTester tester) async {
        final ({PontisAppWiring wiring, FakeProgressSyncService sync}) app =
            await buildApp(tester);
        await signUpAndOnboard(tester);
        await completeFlashcards(tester);

        expect(app.wiring.progressModel.isClassComplete('c-es-1'), isTrue);
        expect(app.wiring.progressModel.isClassComplete('c-es-2'), isFalse);
        expect(app.wiring.progressModel.isClassComplete('c-es-3'), isFalse);
        expect(app.wiring.progressModel.getPendingSyncCount(), 1);
        expect(app.sync.pushCount, 0);
      },
    );

    // Also covers SRS-3.2.2.2-SR-2 and SR-4.
    testWidgets(
      'SRS-3.2.6.3-HCR-2: submitting all five fill-in-the-blank exercises completes class c-es-2',
      (WidgetTester tester) async {
        final ({PontisAppWiring wiring, FakeProgressSyncService sync}) app =
            await buildApp(tester);
        await signUpAndOnboard(tester);
        await completeFlashcards(tester);
        await completeFillInBlank(tester);

        expect(app.wiring.progressModel.isClassComplete('c-es-1'), isTrue);
        expect(app.wiring.progressModel.isClassComplete('c-es-2'), isTrue);
        expect(app.wiring.progressModel.isClassComplete('c-es-3'), isFalse);
        expect(app.wiring.progressModel.getPendingSyncCount(), 2);
        expect(app.sync.pushCount, 0);
      },
    );

    // Also covers SRS-3.2.3.2-SR-3 and unlimited retries (SRS 3.2.3.3).
    testWidgets(
      'SRS-3.2.6.3-HCR-3: passing every phrase after one failed attempt completes pronunciation class c-es-3',
      (WidgetTester tester) async {
        final ({PontisAppWiring wiring, FakeProgressSyncService sync}) app =
            await buildApp(tester);
        await signUpAndOnboard(tester);
        await completeFlashcards(tester);
        await completeFillInBlank(tester);
        await completePronunciation(tester);

        expect(app.wiring.progressModel.isClassComplete('c-es-1'), isTrue);
        expect(app.wiring.progressModel.isClassComplete('c-es-2'), isTrue);
        expect(app.wiring.progressModel.isClassComplete('c-es-3'), isTrue);
        expect(app.wiring.progressModel.getPendingSyncCount(), 3);
        expect(app.sync.pushCount, 0);
      },
    );

    // Also covers SRS-3.2.6.3-HCR-4.
    testWidgets(
      'SRS-3.2.6.2-SR-2: My Progress shows classes c-es-1 to c-es-3 complete for module m-es-1',
      (WidgetTester tester) async {
        final ({PontisAppWiring wiring, FakeProgressSyncService sync}) app =
            await buildApp(tester);
        await signUpAndOnboard(tester);
        await completeFlashcards(tester);
        await completeFillInBlank(tester);
        await completePronunciation(tester);
        await openProgress(tester);

        expect(
          await scrollTextOf(tester, const Key('progress_overall_percent')),
          'Overall: 50%',
        );
        expect(
          await scrollTextOf(tester, const Key('progress_language_es')),
          'ES: 75%',
        );
        expect(
          await scrollTextOf(
            tester,
            const Key('progress_module_m-es-1_percent'),
          ),
          '75%',
        );
        expect(
          await scrollTextOf(tester, const Key('progress_module_m-es-1_badge')),
          'In progress',
        );
        expect(
          await scrollTextOf(tester, const Key('progress_module_m-es-1_test')),
          'Test: not taken',
        );
        expect(
          await scrollTextOf(
            tester,
            const Key('progress_module_m-es-1_test_lock'),
          ),
          'Test unlocked',
        );
        expect(
          await scrollTextOf(tester, const Key('progress_lesson_l-es-1_badge')),
          'Complete',
        );
        expect(
          await scrollTextOf(tester, const Key('progress_lesson_l-es-2_badge')),
          'Complete',
        );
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
        expect(
          await scrollTextOf(tester, const Key('progress_pending_count')),
          'Pending sync: 3',
        );
        expect(app.sync.pushCount, 0);
      },
    );
  });
}
