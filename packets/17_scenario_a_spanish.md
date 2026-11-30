# Packet 17: Scenario A acceptance (Spanish m-es-1). Non-RED test packet.

## 0. Role, limits, stop rule
- You create EXACTLY three new files and nothing else:
  1. integration_test/support/fake_progress_sync_service.dart
  2. integration_test/support/scenario_driver.dart
  3. integration_test/scenarios/scenario_a_spanish_test.dart
- Do NOT modify anything under lib/, test/, scripts/, packets/, pubspec.yaml or pubspec.lock.
  lib/src/contract/domain_contract.dart must never be modified.
- Never run: git add, git commit, scripts/freeze_tests.sh, scripts/run_verify.sh.
- Commands you MAY run: `flutter analyze` and
  `flutter test integration_test/scenarios/scenario_a_spanish_test.dart -d linux`.
  You may read any file.
- Do NOT grep docs/srs for test IDs. The IDs are given below and are derived.
- STOP RULE: if a test fails because the app shows a value different from an expected value
  in this packet, do NOT change the expected value and do NOT touch lib/. Stop and report:
  test name, expected, actual. You may only fix the mechanics of your own three files
  (finders, pumping, imports, typing).

## 1. Verified facts you rely on
- Entry point: `package:pontis/src/entrypoint/pontis_app_main.dart` exports
  `PontisAppMain.build([PontisAppConfig])` returning `PontisAppWiring`
  {app, authModel, onboardingModel, flashcardModel, fillInBlankModel, speechModel, testModel, progressModel}.
- `ProgressSyncService` (package:pontis/src/model/progress/progress_sync_service.dart):
  `Future<void> pushRecords(List<SyncQueueItem> items)`. SyncQueueItem is in
  package:pontis/src/contract/domain_contract.dart.
- Recording progress only enqueues; nothing pushes unless the user taps Sync. Completion is sticky.
- Rating keys are `btn_rate_${rating.name}`; read the Rating enum in the contract (read-only)
  and use the key for Good.
- Timers on this path exist only in DEMO services; the config below removes or zeroes them.

## 2. File 1: integration_test/support/fake_progress_sync_service.dart
`class FakeProgressSyncService implements ProgressSyncService`:
- `final List<List<SyncQueueItem>> pushes = <List<SyncQueueItem>>[];`
- `int get pushCount => pushes.length;`
- `pushRecords(items)` is `async`, adds `List<SyncQueueItem>.of(items)`, returns immediately (no delay).
- One `///` doc comment on the class: test fake for Phase 7 Scenario A (ruling S-A1).

## 3. File 2: integration_test/support/scenario_driver.dart
Rules for this file:
- Never call a controller (`operation(`) and never call a model mutator. Interact only through
  `tester.tap`, `tester.enterText`, `tester.ensureVisible`, `tester.pageBack`.
- Models may be read only through query methods (is.../get...).
- No `pumpAndSettle`, no `Future.delayed`, no sleeps.
- Every key is written as a literal `Key('...')` or `const Key('...')` (interpolation such as
  `Key('fib_tile_$id')` is fine). Helpers take `Key` or `Finder` parameters, never a String
  that is turned into a Key.
- Do NOT import anything from lib/src/data/demo/. Expected DEMO answers are hard-coded below.

Constants:
- `const String scenarioEmail = 'scenario.a@pontis.test';`
- `const String scenarioPassword = 'secret123';`

Pumping helpers:
- `Future<void> pumpFrames(WidgetTester tester, [int n = 2])`: n x `await tester.pump(const Duration(milliseconds: 50))`.
- `Future<void> pumpUntil(WidgetTester tester, Finder finder, {int maxFrames = 40})`:
  loop: pump 50 ms, return as soon as `finder.evaluate().isNotEmpty`; after maxFrames call
  `fail('pumpUntil: $finder not found after $maxFrames frames')`.
- `Future<void> tapKey(WidgetTester tester, Key key, {int frames = 2})`: expect findsOneWidget,
  `ensureVisible`, `tap`, `pumpFrames(frames)`.
- `String textOf(WidgetTester tester, Key key)`: `tester.widget<Text>(find.byKey(key)).data ?? ''`.
- `bool isEnabled(WidgetTester tester, Key key)`: widget is a `ButtonStyleButton`; return `onPressed != null`.

`Future<({PontisAppWiring wiring, FakeProgressSyncService sync})> buildApp(WidgetTester tester)`:
- `final sync = FakeProgressSyncService();`
- `PontisAppMain.build(PontisAppConfig(authDelay: Duration.zero, speechLatency: Duration.zero,
  denyFirstMicStartAtPhraseIndex: null, progressSyncService: sync))` (clock stays null: S-A1).
- `await tester.pumpWidget(wiring.app);` then `pumpUntil` the email field.

`Future<void> signUpAndOnboard(WidgetTester tester)`:
1. Expect btn_sign_in, btn_sign_up and btn_forgot_password each findsOneWidget.
2. enterText field_email = scenarioEmail; enterText field_password = scenarioPassword; pumpFrames.
3. Expect isEnabled(btn_sign_up); tapKey btn_sign_up; pumpUntil onboarding_step;
   expect textOf(onboarding_step) == 'Step 1 of 3'.
4. tapKey lang_es; expect isEnabled(btn_next); tapKey btn_next; pumpUntil find.text('Step 2 of 3').
5. tapKey exp_complete_beginner; tapKey btn_next; pumpUntil onboarding_curriculum_intro;
   expect textOf(onboarding_step) == 'Step 3 of 3'.
6. tapKey btn_finish; pumpUntil nav_progress.

`Future<void> completeFlashcards(WidgetTester tester)`:
For (front, back, remaining) in ('Hola','Hello',3), ('Gracias','Thank you',2), ('Por favor','Please',1):
- expect textOf(flashcard_remaining) == '3 cards remaining' / '2 cards remaining' / '1 card remaining';
- expect find.text(front) findsOneWidget;
- tapKey flashcard_card_gesture; pumpUntil the Good rating key; expect find.text(back) findsOneWidget;
- tapKey the Good rating key.
Then pumpUntil flashcard_session_complete.

`Future<void> completeFillInBlank(WidgetTester tester)`:
- tapKey nav_fill_in_blank; pumpUntil fib_counter.
- Exercises in order (tile ids to tap, in this order):
  1: fib-es-2-1-bebo | 2: fib-es-2-2-vive | 3: fib-es-2-3-hablamos | 4: fib-es-2-4-bebe |
  5: fib-es-2-5-come then fib-es-2-5-compra
- For exercise i (1..5): expect textOf(fib_counter) == 'Exercise i of 5'; tapKey Key('fib_tile_$id')
  for each tile; expect isEnabled(btn_fib_submit); tapKey btn_fib_submit; pumpUntil fib_feedback;
  expect textOf(fib_feedback) == 'Correct!'; expect fib_slot_0_correct findsOneWidget
  (exercise 5 also fib_slot_1_correct); expect fib_correct_sentence findsNothing.
  If i < 5: tapKey btn_fib_next; pumpUntil find.text('Exercise ${i+1} of 5').
  If i == 5: pumpUntil fib_set_complete; expect btn_fib_next findsNothing.
- tester.pageBack(); pumpUntil nav_progress.

`Future<void> completePronunciation(WidgetTester tester)`:
- tapKey nav_pronunciation; pumpUntil spe_prompt.
- Phrases in order: 'hola', 'buenos días', 'gracias', 'por favor'.
- One attempt = tapKey btn_mic (Record); pumpUntil find.text('Stop'); tapKey btn_mic (Stop);
  pumpUntil the result icon key.
- For phrase i (1..4): expect textOf(spe_counter) == 'Phrase i of 4'; textOf(spe_prompt) == phrase.
  Attempt 1 -> pumpUntil spe_result_fail; expect isEnabled(btn_next) == false.
    For phrase 1 only: textOf(spe_score) == 'Score: 50%' and textOf(spe_heard) == 'We heard: ho'.
  Attempt 2 -> pumpUntil spe_result_pass; textOf(spe_score) == 'Score: 100%'; expect isEnabled(btn_next).
  tapKey btn_next; if i < 4 pumpUntil find.text('Phrase ${i+1} of 4');
  if i == 4 pumpUntil spe_set_complete and expect find.text('4 of 4 phrases done') findsOneWidget.
- tester.pageBack(); pumpUntil nav_progress.

`Future<void> openProgress(WidgetTester tester)`: tapKey nav_progress; pumpUntil progress_overall_percent.
If a progress key is not yet built by the ListView, scroll it into view (scrollUntilVisible) before reading.

## 4. File 3: integration_test/scenarios/scenario_a_spanish_test.dart
- `main()` starts with `IntegrationTestWidgetsFlutterBinding.ensureInitialized();`
- One `group('Scenario A Spanish m-es-1', ...)`. The group label must NOT contain any ID.
- Exactly 5 `testWidgets`, each building a FRESH app with buildApp and replaying the scenario prefix.
  Names must be EXACTLY (each starts with its single ID; no other ID in the name):

T1 'SRS-3.2.5.2-SR-3: new DEMO account signs up and completes Spanish onboarding, reaching the dashboard with progress loaded'
   steps: buildApp; signUpAndOnboard.
   expect: nav_progress, nav_fill_in_blank, nav_pronunciation, nav_module_test findsOneWidget;
   find.text('Hola') findsOneWidget; textOf(flashcard_remaining) == '3 cards remaining';
   wiring.authModel.isAuthenticated() isTrue; wiring.authModel.getCurrentUser()?.email == scenarioEmail;
   wiring.onboardingModel.getPreferences().selectedLanguageCode == 'es';
   wiring.onboardingModel.getPreferences().experienceLevel == 'complete_beginner';
   wiring.progressModel.getUserProgress() isNotNull; getPendingSyncCount() == 0; sync.pushCount == 0.
   Comment: also covers SRS-3.2.5.2-SR-1 and SR-2.

T2 'SRS-3.2.6.3-HCR-1: rating every card of the DEMO deck once completes flashcard class c-es-1'
   steps: buildApp; signUpAndOnboard; completeFlashcards.
   expect: isClassComplete('c-es-1') true; 'c-es-2' false; 'c-es-3' false; pending 1; pushCount 0.

T3 'SRS-3.2.6.3-HCR-2: submitting all five fill-in-the-blank exercises completes class c-es-2'
   steps: buildApp; signUpAndOnboard; completeFlashcards; completeFillInBlank.
   expect: c-es-1 true; c-es-2 true; c-es-3 false; pending 2; pushCount 0.
   Comment: also covers SRS-3.2.2.2-SR-2 and SR-4.

T4 'SRS-3.2.6.3-HCR-3: passing every phrase after one failed attempt completes pronunciation class c-es-3'
   steps: buildApp; signUpAndOnboard; completeFlashcards; completeFillInBlank; completePronunciation.
   expect: c-es-1, c-es-2, c-es-3 true; pending 3; pushCount 0.
   Comment: also covers SRS-3.2.3.2-SR-3 and unlimited retries (SRS 3.2.3.3).

T5 'SRS-3.2.6.2-SR-2: My Progress shows classes c-es-1 to c-es-3 complete for module m-es-1'
   steps: full prefix as T4, then openProgress.
   expect textOf:
   progress_overall_percent == 'Overall: 50%'; progress_language_es == 'ES: 75%';
   progress_module_m-es-1_percent == '75%'; progress_module_m-es-1_badge == 'In progress';
   progress_module_m-es-1_test == 'Test: not taken'; progress_module_m-es-1_test_lock == 'Test unlocked';
   progress_lesson_l-es-1_badge == 'Complete'; progress_lesson_l-es-2_badge == 'Complete';
   progress_class_c-es-1_badge, progress_class_c-es-2_badge, progress_class_c-es-3_badge == 'Complete';
   progress_pending_count == 'Pending sync: 3'; and sync.pushCount == 0.
   Comment: also covers SRS-3.2.6.3-HCR-4.

General: never tap btn_sentence_audio, btn_reference_audio, btn_play_audio, progress_sync_button,
nav_module_test or btn_skip.

## 5. Done criteria and report
- `flutter analyze` reports no issues.
- `flutter test integration_test/scenarios/scenario_a_spanish_test.dart -d linux`: all 5 pass.
- Report: the three file paths with line counts, the final analyze line, the final test summary line,
  and any mechanics fixes you made. If the STOP RULE triggered, report it instead and stop.
