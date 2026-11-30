# PACKET 19: Scenario C acceptance — module-test gating for Spanish m-es-1 (non-RED test packet)

## Limits (read first)
- You create exactly two NEW files and nothing else:
  1. integration_test/support/module_test_driver.dart
  2. integration_test/scenarios/scenario_c_module_test_gating_test.dart
- Never edit or create anything else. Frozen, never touch: everything in lib/, test/, scripts/, packets/ (read only), and every existing file under integration_test/ (scenario_driver.dart, fake_progress_sync_service.dart, flaky_progress_sync_service.dart, offline_driver.dart, scenario_a_spanish_test.dart, scenario_b_offline_sync_test.dart), test/.test_manifest.sha256, pubspec.yaml, pubspec.lock. lib/src/contract/domain_contract.dart must never be modified.
- Never run: git add, git commit, git stash, git checkout, git reset, or any git command that writes; ./scripts/freeze_tests.sh; ./scripts/run_verify.sh; flutter pub get/upgrade.
- You may run only: `flutter analyze`, `flutter test integration_test/scenarios/scenario_c_module_test_gating_test.dart -d linux`, and read-only commands (cat, sed -n, grep, ls, wc, git status, git diff).
- The test IDs below are final. Do not search the SRS for them.
- Never use pumpAndSettle, real sleeps, Future.delayed or Timer.
- Never call controller.operation or any model mutator. Read models only through query getters (getTestHistory, getPendingSyncCount). All input goes through tester.tap / tester.pageBack and the frozen helpers.
- Never import anything from lib/src/data/ (DEMO data). State DEMO facts as constants with a comment.
- Build every Key from a string literal. Keys that contain the module id use interpolation: `const String moduleId = 'm-es-1';` then `Key('progress_module_${moduleId}_test')`, `Key('progress_module_${moduleId}_test_lock')`, `Key('progress_module_${moduleId}_percent')`, `Key('progress_module_${moduleId}_badge')`. Option keys: `Key('mt_option_$i')`, `Key('mt_correct_$i')`. Never `Key(variable)` and never `Key(cond ? 'a' : 'b')`.

## Stop rule
If an expected value below does not hold when the app runs, STOP. Do not change the expected value and do not touch lib/. Report the test, the expected value, the actual value, and the lib/ code that produces it. You may fix only test mechanics inside your two files: finders (`.hitTestable()` if a key matches more than one widget), scrolling, frame counts (each pumpUntil maxFrames <= 40). Also STOP and report if any "Read first" check fails.

## Read first (read-only)
1. integration_test/support/scenario_driver.dart: reuse buildApp, signUpAndOnboard, completeFlashcards, completeFillInBlank, completePronunciation, openProgress, pumpFrames, pumpUntil, tapKey and the text-reading helper exactly as declared (do not copy them). B2 in scenario_b_offline_sync_test.dart proves that after openProgress, `await tester.pageBack();` + pumpFrames returns to where the next complete* helper or nav button can be used. Use the same pattern after leaving the module test screen.
2. scenario_a_spanish_test.dart and scenario_b_offline_sync_test.dart: copy their file structure and how they read progress texts and badges.
3. lib/src/view/test_scoring_view.dart (keys and texts listed in Facts), lib/src/view/app_flow_shell.dart (nav_module_test opens the module test screen).
4. lib/src/view/user_progress_view.dart: confirm the progress_module_<id>_test and _test_lock texts, and read the exact text of progress_module_<id>_badge for a module whose test is passed (expected 'Complete'). If it is not 'Complete', STOP and report.
5. lib/src/model/progress/user_progress_model.dart: confirm recordTestAttempt appends to getTestHistory() in order and enqueues one sync item per attempt. If not, STOP and report.

## Facts (confirmed by discovery)
- DEMO test t-es-1: 4 questions, passingScore 70; the correct answer of every question is option index 0 (key mt_option_0); options are shown in fixed order. Question 4 is an audio question; its play button is disabled; answering works normally.
- Scores: 4/4 = 100, 3/4 = 75 (pass), 2/4 = 50 (fail).
- Test screen intro: mt_title; mt_info text `4 questions · passing score 70%`; when locked: mt_lock text `Test locked: complete <classId>` and no btn_start; when unlocked: btn_start ('Start test').
- Question screen: mt_counter `Question N of 4`; options mt_option_<i>; btn_submit (enabled after a selection); after submit: mt_result_correct ('Correct') or mt_result_incorrect ('Incorrect') and mt_correct_<i> on the correct option; btn_next on questions 1–3, btn_finish on question 4.
- Summary: mt_summary card; mt_final_score `Score: N%`; mt_outcome `Passed` / `Failed`; mt_summary_passing `Passing score: 70%`; btn_retake. Reopening the test screen after finishing shows the summary again.
- Lock = first incomplete class id in outline order: c-es-1, then c-es-2, then c-es-3, then none.
- My Progress: progress_module_m-es-1_test_lock = `Test locked: complete <classId>` or `Test unlocked`; progress_module_m-es-1_test = `Test: not taken` or `Test: best <bestScore>, <attempts> attempts` (literal, including `1 attempts`); progress_module_m-es-1_percent `75%` after the three classes; badge `In progress` before the test is passed. pending counts: 3 after the three classes, +1 per test attempt.
- Finishing a test records the attempt in progress immediately (TestProgressBridge). No sync happens.

## File 1: integration_test/support/module_test_driver.dart
Reuse frozen helpers via import of scenario_driver.dart. Provide:
- `Future<void> openModuleTest(WidgetTester tester)`: tap nav_module_test, then pumpUntil mt_title.
- `Future<void> startModuleTest(WidgetTester tester)`: tap btn_start, then pumpUntil mt_counter.
- `Future<void> retakeModuleTest(WidgetTester tester)`: tap btn_retake, then pumpUntil mt_counter.
- `Future<void> selectAndSubmit(WidgetTester tester, int optionIndex)`: tap `Key('mt_option_$optionIndex')`, pumpFrames, tap btn_submit, then pumpUntil a finder matching mt_result_correct OR mt_result_incorrect (find.byWidgetPredicate comparing keys to the two const Keys).
- `Future<void> goToNextQuestion(WidgetTester tester)`: tap btn_next, pumpFrames.
- `Future<void> finishModuleTest(WidgetTester tester)`: tap btn_finish, pumpUntil mt_summary.
- `Future<void> answerModuleTest(WidgetTester tester, List<int> optionIndexes)`: for each index call selectAndSubmit; then goToNextQuestion if not the last, else finishModuleTest.
- `///` doc comments; no other members.

## File 2: integration_test/scenarios/scenario_c_module_test_gating_test.dart
- One `group('Scenario C module test gating m-es-1', ...)` with exactly 3 testWidgets named exactly as below. Each test: `final app = await buildApp(tester);` then signUpAndOnboard.
- A constant comment: correct option index for all four t-es-1 questions is 0 (DEMO data, lib/src/data/demo/demo_module_test.dart; not imported per ruling G1).
- After every test: `app.sync.pushCount` == 0.
- "Leave a screen" = `await tester.pageBack();` + `await pumpFrames(tester);`.

### C1 `SRS-3.2.4.2-SR-1: the module test stays locked until every class is complete, then unlocks`
openModuleTest -> mt_lock text `Test locked: complete c-es-1`; btn_start findsNothing. Leave. openProgress -> test_lock `Test locked: complete c-es-1`; test `Test: not taken`. Leave. completeFlashcards; openProgress -> test_lock `Test locked: complete c-es-2`. Leave. completeFillInBlank; openProgress -> `Test locked: complete c-es-3`. Leave. completePronunciation; openProgress -> test_lock `Test unlocked`; test `Test: not taken`. Leave. openModuleTest -> btn_start findsOneWidget; mt_lock findsNothing; mt_info `4 questions · passing score 70%`. `app.wiring.progressModel.getTestHistory()` isEmpty.

### C2 `SRS-3.2.6.3-HCR-5: passing the unlocked module test at its passing score completes module m-es-1`
completeFlashcards, completeFillInBlank, completePronunciation. openModuleTest, startModuleTest; mt_counter `Question 1 of 4`. selectAndSubmit 0, goToNextQuestion; selectAndSubmit 0, goToNextQuestion; selectAndSubmit 0, goToNextQuestion; selectAndSubmit 1 -> mt_result_incorrect findsOneWidget and `Key('mt_correct_0')` findsOneWidget; finishModuleTest. Summary: mt_final_score `Score: 75%`; mt_outcome `Passed`; mt_summary_passing `Passing score: 70%`. Leave. openProgress -> percent `100%`; badge `Complete`; test `Test: best 75, 1 attempts`; test_lock `Test unlocked`; progress_pending_count `Pending sync: 4`. History: length 1; [0].testId 't-es-1'; [0].score 75; [0].passed true.

### C3 `SRS-3.2.6.2-SR-1: a failed attempt leaves the module incomplete and a passing retake completes it with history`
Three classes as in C2. openModuleTest, startModuleTest, answerModuleTest [0, 0, 1, 1] -> `Score: 50%`, `Failed`. Leave. openProgress -> percent `75%`; badge `In progress`; test `Test: best 50, 1 attempts`; test_lock `Test unlocked`; `Pending sync: 4`. Leave. openModuleTest -> mt_summary findsOneWidget; retakeModuleTest; answerModuleTest [0, 0, 0, 0] -> `Score: 100%`, `Passed`. Leave. openProgress -> percent `100%`; badge `Complete`; test `Test: best 100, 2 attempts`; `Pending sync: 5`. History: length 2; [0].score 50, [0].passed false; [1].score 100, [1].passed true.

## Done criteria
- `flutter analyze` reports no issues.
- `flutter test integration_test/scenarios/scenario_c_module_test_gating_test.dart -d linux` passes 3/3.
- Report: both files with line counts, the test summary, the badge text and history/enqueue confirmations from Read first 4–5, and any test-mechanics fix. Then stop. Do not freeze, verify or commit.
