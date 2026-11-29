# PACKET 13B-GREEN: TestScoringController Implementation (Component 4)

### CRITICAL REQUIREMENTS ###
You are an expert Dart software engineer operating on Fedora Linux in a STRICT GREEN SESSION.
Strictly adhere to the policies in AGENTS.md.
You may READ: test/unit/controller/test_scoring_controller_test.dart (frozen, failing),
lib/src/contract/domain_contract.dart, packages/mvc_framework/,
lib/src/model/test/test_scoring_model.dart (signatures only),
lib/src/controller/user_progress_controller.dart (style reference only), and this packet.
Modify EXACTLY ONE file: lib/src/controller/test_scoring_controller.dart.
You are STRICTLY FORBIDDEN from creating, editing, or deleting anything under test/ or scripts/,
and from modifying any other file under lib/ (the model and the domain contract are off-limits).
Do NOT change the public API: keep the class name, the no-arg constructor, and
`void operation(String action, [dynamic parameter])` exactly as they are.
Do NOT import package:flutter or dart:ui in the controller.
Requirement IDs (REQ-CTRL-MT-nn, CONTRACT-CTn, SRS-3.2.4.x-...) are DERIVED: do NOT grep the SRS for them.
NEVER run git add, git commit, or scripts/freeze_tests.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: Behaviour to implement (rulings CT1-CT2)
1. Model check FIRST: `final model = getModel();` if `model is! TestScoringModel` throw StateError
   (this happens before any payload check, for every action).
2. switch (action):
   - 'start': payload must be `({Test test, String userId})`, else ArgumentError.
     If `userId.trim()` is empty -> ArgumentError. Then `model.startTest(parameter.test, parameter.userId)`.
   - 'select': payload must be `AnswerOption`, else ArgumentError. Then `model.selectOption(parameter)`.
   - 'submit': ignore payload; `model.submitCurrentAnswer();` (result discarded).
   - 'next':   ignore payload; `model.nextQuestion();`
   - 'finish': ignore payload; `model.finishTest();` (result discarded).
   - default:  throw UnsupportedError (NOT UnimplementedError) naming the action.
3. All ArgumentErrors are thrown BEFORE any model call. Never catch or wrap model exceptions:
   PrerequisiteNotMetException, StateError, etc. must propagate as the same instance.
4. Each action makes exactly one model call and no other calls (no getters).

## Step 2: Reference implementation
Write lib/src/controller/test_scoring_controller.dart as:
```dart
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/test/test_scoring_model.dart';

/// MVC Controller processing user interactions during module competency tests.
///
/// Actions (rulings CT1-CT2): 'start' (`({Test test, String userId})`),
/// 'select' ([AnswerOption]), 'submit', 'next', 'finish'. Payloads of
/// 'submit', 'next' and 'finish' are ignored. Model exceptions propagate.
class TestScoringController extends AbstractController {
  /// Creates a [TestScoringController].
  TestScoringController();

  @override
  void operation(String action, [dynamic parameter]) {
    final model = getModel();
    if (model is! TestScoringModel) {
      throw StateError(
          'TestScoringController: no TestScoringModel has been injected.');
    }

    switch (action) {
      case 'start':
        if (parameter is! ({Test test, String userId})) {
          throw ArgumentError.value(parameter, 'parameter',
              "Action 'start' requires ({Test test, String userId}).");
        }
        if (parameter.userId.trim().isEmpty) {
          throw ArgumentError.value(parameter, 'parameter',
              "Action 'start' requires a non-blank userId.");
        }
        model.startTest(parameter.test, parameter.userId);
      case 'select':
        if (parameter is! AnswerOption) {
          throw ArgumentError.value(parameter, 'parameter',
              "Action 'select' requires an AnswerOption.");
        }
        model.selectOption(parameter);
      case 'submit':
        model.submitCurrentAnswer();
      case 'next':
        model.nextQuestion();
      case 'finish':
        model.finishTest();
      default:
        throw UnsupportedError(
            "TestScoringController: unknown action '$action'.");
    }
  }
}
```

## Step 3: Verification
Run, in order:
  flutter analyze                                                      (No issues found!)
  flutter test test/unit/controller/test_scoring_controller_test.dart  (all 29 pass)
  flutter test test/unit/model/test/test_scoring_model_test.dart       (all 21 pass, unchanged)
  ./scripts/run_verify.sh                                              (all 6 gates pass)
If a controller test fails, fix the CONTROLLER only. Never edit a test.

### CRITICAL REQUIREMENTS ###
Do NOT touch test/ or scripts/. Do NOT modify any lib/ file except lib/src/controller/test_scoring_controller.dart.
Do NOT run git add, git commit, or freeze_tests.sh.
Report exactly: "GREEN CONTROLLER COMPLETE: 29/29 controller tests pass; run_verify 6/6. Awaiting human review."
Then pause and wait for human review.
### CRITICAL REQUIREMENTS ###
