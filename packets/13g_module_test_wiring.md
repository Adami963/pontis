# Packet 13g — Module test wiring (rulings MW1, MW3, GW1–GW7)

## Scope (exactly these files)
1. CREATE lib/src/controller/test_progress_bridge.dart
2. EDIT   lib/src/view/app_flow_shell.dart   (additive only)
3. EDIT   lib/main.dart                      (additive only + doc comment)
4. CREATE test/unit/controller/test_progress_bridge_test.dart        (8 tests)
5. CREATE test/widget/app_flow_shell_module_test_smoke_test.dart     (4 tests)

Do NOT modify any existing file under test/. Do NOT modify any model,
controller other than creating the bridge, the domain contract, guards,
scripts, or demo data files. Do NOT run git add, git commit,
scripts/freeze_tests.sh, or scripts/run_verify.sh. Do NOT grep the SRS for
test IDs; the IDs are given below.

## 1. TestProgressBridge (lib/src/controller/test_progress_bridge.dart)
Copy the structure of lib/src/controller/pronunciation_progress_bridge.dart
exactly (imports style, named required params, _disposed guard, idempotent
dispose, doc comment style).

    class TestProgressBridge implements ModelListener {
      TestProgressBridge({
        required TestScoringModel testModel,
        required UserProgressController progressController,
        required UserProgressModel progressModel,
      })

Behavior:
- GW1: field `TestAttempt? _lastSeen` initialised in the initializer list to
  testModel.getLastAttempt() (an attempt existing at construction is never
  replayed). Subscribe with addModelListener in the constructor body.
- modelChanged: if disposed, return. Read `final TestAttempt? a =
  _testModel.getLastAttempt();`. If a == null or identical(a, _lastSeen),
  return. Otherwise set _lastSeen = a; then, ONLY if
  _progressModel.getUserProgress() != null, call
  _progressController.operation('recordAttempt', a).
- GW2: when progress is not loaded the attempt is marked seen and NOT
  recorded (no retry). Say so in the doc comment.
- GW3: no try/catch.
- GW4: dispose() idempotent; removes the listener.
- Calls ONLY getters on TestScoringModel / UserProgressModel. Never call
  startTest/selectOption/submitCurrentAnswer/nextQuestion/finishTest or any
  UserProgressModel mutator.
Doc comment: "Records module test attempts (SRS-3.2.6.3-HCR-5; rulings MW1,
GW1–GW4)." plus one sentence each for GW1 and GW2.

## 2. AppFlowShell (GW5) — additive only
- Import package:pontis/src/view/test_scoring_view.dart.
- Add field `final TestScoringView? moduleTestView;` after pronunciationView,
  and `this.moduleTestView,` as the last constructor param.
- Extend the constructor doc comment with "and optional module test
  navigation via [moduleTestView]."
- Add `_openModuleTest()` after `_openPronunciation()`, same shape
  (MaterialPageRoute<void>, builder: (_) => widget.moduleTestView!).
- Build condition becomes:
      if (!_progressEnabled &&
          widget.fillInBlankView == null &&
          widget.pronunciationView == null &&
          widget.moduleTestView == null) {
- In the Wrap, AFTER the nav_pronunciation button add:
      if (widget.moduleTestView != null)
        OutlinedButton(
          key: const Key('nav_module_test'),
          onPressed: _openModuleTest,
          child: const Text('Module Test'),
        ),
Every other line of the file stays byte-identical.

## 3. main.dart (GW6) — additive only
After the PronunciationProgressBridge block and before runApp add:

    // DEMO ONLY: module test t-es-1 (Phase 6 Component 4, MW2/GW6).
    final TestScoringModel testModel =
        TestScoringModel(prerequisiteCheck: progressModel.getTestLock);
    final TestScoringController testController = TestScoringController()
      ..setModel(testModel);
    final TestScoringView testView = TestScoringView(
      controller: testController,
      model: testModel,
      test: demoModuleTest(),
      userIdProvider: () => authModel.getCurrentUser()?.id ?? '',
    );
    testController.setView(testView);
    TestProgressBridge(
      testModel: testModel,
      progressController: progressController,
      progressModel: progressModel,
    );

Add `moduleTestView: testView,` as the last AppFlowShell argument. Add the
needed imports in alphabetical position (test_progress_bridge.dart,
test_scoring_controller.dart, demo_module_test.dart, test_scoring_model.dart,
test_scoring_view.dart). Update the doc comment above main() to say
"Components 1, 2, 3, 4, 5, and 6" and mention the module test. If the exact
constructor/param names differ from the code (check
lib/src/view/test_scoring_view.dart, lib/src/controller/test_scoring_controller.dart,
lib/src/data/demo/demo_module_test.dart), use the real names and report it.

## 4. Bridge tests (test/unit/controller/test_progress_bridge_test.dart, 8 tests)
Copy the harness of test/unit/controller/pronunciation_progress_bridge_test.dart
(_InstantFakeProgressSyncService, _SpyUserProgressController calling super,
real UserProgressModel, the way it loads progress). Test-local outline:
m1 / testId t1 / l1 / one class. Test-local Test with id 't1' and 2 questions,
each with exactly one correct option (copy helper style from
test/unit/model/test/test_scoring_session_test.dart). TestScoringModel with
no prerequisiteCheck and a fixed clock. Drive the model DIRECTLY in tests
(start/select/submit/next/finish are allowed in tests).
Names (prefix exactly):
1. 'CONTRACT-MW1 finish with progress loaded dispatches recordAttempt once with the same attempt'
2. 'CONTRACT-MW1 finish with progress not loaded dispatches nothing'
3. 'CONTRACT-MW1 start, select, submit, next dispatch nothing'
4. 'CONTRACT-MW1 restart then second finish dispatches a second time'
5. 'CONTRACT-MW1 attempt existing at construction is not replayed'
6. 'CONTRACT-MW1 no dispatch after dispose'
7. 'CONTRACT-MW1 dispose is idempotent'
8. 'CONTRACT-MW1 recorded attempt appears as module m1 testResult with 1 attempt'
Count only 'recordAttempt' calls from the spy (filter by action).
For test 1 assert identical(parameter, model.getLastAttempt()).

## 5. Shell smoke tests (test/widget/app_flow_shell_module_test_smoke_test.dart, 4 tests)
Copy the harness of test/widget/app_flow_shell_pronunciation_smoke_test.dart
(sign-in + onboarding flow, pumping, how it pops a pushed route). Add a
`withModuleTest` flag. Build the TestScoringView with a test-local 1-question
Test (not the DEMO data). Use tester.pump(), never pumpAndSettle unless the
copied harness already does it for route transitions; mirror it exactly.
Names (prefix exactly):
1. 'CONTRACT-MW3 shell without moduleTestView omits nav_module_test'
2. 'CONTRACT-MW3 shell with only moduleTestView shows FlashcardView and nav_module_test'
3. 'CONTRACT-MW3 tapping nav_module_test pushes TestScoringView and popping returns to FlashcardView'
4. 'CONTRACT-MW3 all four nav buttons present together'

## 6. Self-check (run and report)
- flutter analyze -> No issues found!
- flutter test --no-pub test/unit/controller/test_progress_bridge_test.dart test/widget/app_flow_shell_module_test_smoke_test.dart -> 12 pass
- flutter test --no-pub test/widget/ test/unit/controller/ -> all pass
- bash scripts/guards/guard_mvc_boundaries.sh and guard_speech_isolation.sh -> pass
- git status --porcelain -> only the 5 files above plus this packet
Stop after reporting. Do not commit.
