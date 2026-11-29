# PACKET 13A-RED: TestScoringController Unit Tests (Component 4)

### CRITICAL REQUIREMENTS ###
You are an expert test engineer operating on Fedora Linux in a STRICT RED SESSION.
Strictly adhere to the policies in AGENTS.md.
You may READ ONLY: lib/src/contract/domain_contract.dart, packages/mvc_framework/,
lib/src/model/test/test_scoring_model.dart (for method signatures only), and this packet.
Do NOT read the body of lib/src/controller/test_scoring_controller.dart (import it only).
Create EXACTLY ONE file: test/unit/controller/test_scoring_controller_test.dart.
Do NOT create, modify, or delete any other file (nothing under lib/, scripts/, packets/, or other test files).
The requirement IDs below are DERIVED IDs. They do NOT appear in the SRS text: do NOT grep the SRS for them.
Every test name MUST start with its requirement ID followed by a colon, e.g. 'REQ-CTRL-MT-01: ...'.
Tests must compile and FAIL against the unimplemented controller stub.
You may run ONLY:
  flutter analyze test/unit/controller/test_scoring_controller_test.dart
  flutter test test/unit/controller/test_scoring_controller_test.dart
NEVER run git add, git commit, scripts/freeze_tests.sh, or scripts/run_verify.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: Controller responsibilities (rulings CT1-CT3)
Actions handled by `TestScoringController.operation(String action, [dynamic parameter])`:
- 'start'  : payload `({Test test, String userId})` -> `model.startTest(test, userId)`.
- 'select' : payload `AnswerOption` -> `model.selectOption(option)`.
- 'submit' : payload ignored -> `model.submitCurrentAnswer()`.
- 'next'   : payload ignored -> `model.nextQuestion()`.
- 'finish' : payload ignored -> `model.finishTest()`.
Errors:
- No model injected, or a model that is not a TestScoringModel -> StateError. This check happens FIRST, before any payload check.
- Wrong payload type, or blank/whitespace-only userId -> ArgumentError, thrown BEFORE any model call.
- Unknown action (case-sensitive) -> UnsupportedError that is NOT an UnimplementedError, with zero model calls.
- Exceptions thrown by the model (PrerequisiteNotMetException, StateError, ...) propagate unchanged (same instance).
- Each action makes exactly one model call and no other model calls.

## Step 2: Requirement IDs and trace table
| ID | Behaviour | Tests | Traces to |
|---|---|---|---|
| REQ-CTRL-MT-01 | 'start' dispatches startTest(test, userId) once, same instances | 1 | SRS-3.2.4.2-SR-2, CONTRACT-CT1 |
| REQ-CTRL-MT-02 | 'start' bad payload / blank userId -> ArgumentError, zero calls | 7 | CONTRACT-CT2 |
| REQ-CTRL-MT-03 | 'start' propagates PrerequisiteNotMetException unchanged | 1 | SRS-3.2.4.3-PCG-1, SRS-3.2.4.2-SR-1, CONTRACT-MT1, CONTRACT-CT2 |
| REQ-CTRL-MT-04 | 'select' dispatches selectOption(option) once | 1 | SRS-3.2.4.3-SMC-1, SRS-3.2.4.2-SR-3, CONTRACT-CT1 |
| REQ-CTRL-MT-05 | 'select' non-AnswerOption -> ArgumentError, zero calls | 3 | CONTRACT-CT2 |
| REQ-CTRL-MT-06 | 'submit' dispatches submitCurrentAnswer() once; payload ignored | 2 | SRS-3.2.4.3-ICS-1, SRS-3.2.4.2-SR-3, CONTRACT-CT1 |
| REQ-CTRL-MT-07 | 'next' dispatches nextQuestion() once | 1 | SRS-3.2.4.2-SR-3, CONTRACT-CT1 |
| REQ-CTRL-MT-08 | 'finish' dispatches finishTest() once | 1 | SRS-3.2.4.3-ICS-2, SRS-3.2.4.2-SR-4, CONTRACT-CT1 |
| REQ-CTRL-MT-09 | no/wrong model -> StateError (before payload check) | 3 | CONTRACT-CT2 |
| REQ-CTRL-MT-10 | unknown action -> UnsupportedError (not UnimplementedError), zero calls | 4 | CONTRACT-CT2 |
| REQ-CTRL-MT-11 | model StateError from select/submit/next/finish propagates unchanged | 4 | CONTRACT-CT2 |
| REQ-CTRL-MT-12 | full flow yields exact ordered calls | 1 | SRS-3.2.4.2-SR-2..4, CONTRACT-CT1 |
TOTAL: exactly 29 test() cases. Do NOT generate extra tests with loops.

## Step 3: Write test/unit/controller/test_scoring_controller_test.dart
Use these imports, fixtures, helper and recording fake VERBATIM:
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/test_scoring_controller.dart';
import 'package:pontis/src/model/test/test_scoring_model.dart';

const AnswerOption optRight = AnswerOption(text: 'hola', isCorrect: true);
const AnswerOption optWrong = AnswerOption(text: 'adios', isCorrect: false);

const Test sampleTest = Test(
  id: 't-x',
  title: 'Sample Test',
  passingScore: 70,
  questions: <Question>[
    SimulationQuestion(
      id: 'q1',
      prompt: 'Greet your friend',
      options: <AnswerOption>[optRight, optWrong],
      scenarioText: 'You meet a friend in the street.',
    ),
  ],
);

/// Returns the object thrown synchronously by [f], or null if nothing was thrown.
Object? syncThrow(void Function() f) {
  try {
    f();
  } catch (e) {
    return e;
  }
  return null;
}

/// Recording fake (ruling CT3): overrides the 5 mutators WITHOUT calling super.
class RecordingTestScoringModel extends TestScoringModel {
  final List<String> names = <String>[];
  final List<Object?> args = <Object?>[];
  final Map<String, Object> throwOn = <String, Object>{};
  bool submitResult = true;
  final TestAttempt attempt = TestAttempt(
    id: 'a-1',
    testId: 't-x',
    userId: 'u-1',
    startedAt: DateTime.utc(2026, 1, 1),
    score: 100,
    passed: true,
  );

  void _record(String name, [Object? arg]) {
    names.add(name);
    args.add(arg);
    final Object? error = throwOn[name];
    if (error != null) throw error;
  }

  @override
  void startTest(Test test, String userId) => _record('startTest', (test, userId));

  @override
  void selectOption(AnswerOption option) => _record('selectOption', option);

  @override
  bool submitCurrentAnswer() {
    _record('submitCurrentAnswer');
    return submitResult;
  }

  @override
  void nextQuestion() => _record('nextQuestion');

  @override
  TestAttempt finishTest() {
    _record('finishTest');
    return attempt;
  }
}

/// A model of the wrong type for REQ-CTRL-MT-09.
class _OtherModel extends AbstractModel {}
```
If (and only if) `flutter analyze` reports that `_OtherModel` is missing overrides, replace it with the smallest concrete subclass that compiles; do not change anything else.

In `main()`, use `late TestScoringController controller; late RecordingTestScoringModel model;` and a `setUp` that creates both and calls `controller.setModel(model)`.
Never call any TestScoringModel getter (they are stubs). Never use DateTime.now().
Wrap each ID's tests in `group('REQ-CTRL-MT-nn', () { ... })`.

Write EXACTLY these tests. "DIRECT" means: call controller.operation(...) directly, then assert on model.names/args.
"THROW" means: `final Object? e = syncThrow(() => controller.operation(...));` then assert on e, then on model.names.

REQ-CTRL-MT-01 (1):
 a. DIRECT: 'start' with (test: sampleTest, userId: 'u-1') -> names == ['startTest']; args.single is a (Test, String) record whose first field is same(sampleTest) and second equals 'u-1'.
REQ-CTRL-MT-02 (7), each THROW, expect isA<ArgumentError>() and names isEmpty:
 a. payload null
 b. payload sampleTest (bare Test)
 c. payload 'u-1' (String)
 d. payload (sampleTest, 'u-1') (positional record)
 e. payload (test: sampleTest, user: 'u-1') (wrong field name)
 f. payload (test: sampleTest, userId: '')
 g. payload (test: sampleTest, userId: '   ')
REQ-CTRL-MT-03 (1):
 a. THROW: model.throwOn['startTest'] = const PrerequisiteNotMetException('m-x', 'c-x'); 'start' with valid payload -> e is same(that instance); names == ['startTest'].
REQ-CTRL-MT-04 (1):
 a. DIRECT: 'select' with optRight -> names == ['selectOption']; args.single same(optRight).
REQ-CTRL-MT-05 (3), each THROW, expect isA<ArgumentError>() and names isEmpty:
 a. payload null   b. payload 'hola'   c. payload 0
REQ-CTRL-MT-06 (2):
 a. DIRECT: 'submit' (no payload) -> names == ['submitCurrentAnswer'].
 b. DIRECT: 'submit' with payload 42 -> names == ['submitCurrentAnswer'].
REQ-CTRL-MT-07 (1):
 a. DIRECT: 'next' -> names == ['nextQuestion'].
REQ-CTRL-MT-08 (1):
 a. DIRECT: 'finish' -> names == ['finishTest'].
REQ-CTRL-MT-09 (3), each THROW, expect isA<StateError>():
 a. a fresh TestScoringController() with NO model, 'start' with a valid payload; the setUp model has names isEmpty.
 b. a fresh TestScoringController() with NO model, 'start' with payload null (StateError, not ArgumentError: model check first).
 c. a fresh TestScoringController() with setModel(_OtherModel()), action 'next'; the setUp model has names isEmpty.
REQ-CTRL-MT-10 (4), each THROW, expect allOf(isA<UnsupportedError>(), isNot(isA<UnimplementedError>())) and names isEmpty:
 a. 'finalize'   b. 'selectAnswer'   c. ''   d. 'Start'
REQ-CTRL-MT-11 (4), each THROW with `final StateError err = StateError('model rejected');`, expect e same(err):
 a. throwOn['selectOption'] = err; 'select' with optRight; names == ['selectOption'].
 b. throwOn['submitCurrentAnswer'] = err; 'submit'; names == ['submitCurrentAnswer'].
 c. throwOn['nextQuestion'] = err; 'next'; names == ['nextQuestion'].
 d. throwOn['finishTest'] = err; 'finish'; names == ['finishTest'].
REQ-CTRL-MT-12 (1):
 a. DIRECT: 'start' (valid), 'select' optWrong, 'submit', 'next', 'finish' -> names == ['startTest', 'selectOption', 'submitCurrentAnswer', 'nextQuestion', 'finishTest'].

## Step 4: Verification
Run:
  flutter analyze test/unit/controller/test_scoring_controller_test.dart   (must report No issues found!)
  flutter test test/unit/controller/test_scoring_controller_test.dart
Expected against the stub: 29 tests, 0 passing. The 7 DIRECT tests end with an UnimplementedError error;
the 22 THROW tests end with an assertion failure. If any test PASSES, or any error is not UnimplementedError, fix the TEST (not lib/).

### CRITICAL REQUIREMENTS ###
Do NOT modify lib/src/controller/test_scoring_controller.dart or any file under lib/.
Do NOT run git add, git commit, freeze_tests.sh, or run_verify.sh.
Report exactly: "RED CONTROLLER SUITE COMPLETE: 29 tests (22 failure + 7 error), all failing. Awaiting human gate."
### CRITICAL REQUIREMENTS ###
