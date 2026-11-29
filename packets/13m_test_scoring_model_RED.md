# PACKET 13M-RED: TestScoringModel Session Behaviour Tests (Component 4)

### CRITICAL REQUIREMENTS ###
You are an expert test engineer operating on Fedora Linux in a STRICT RED SESSION.
Strictly adhere to the policies in AGENTS.md.
You may READ ONLY: lib/src/contract/domain_contract.dart, packages/mvc_framework/,
lib/src/model/test/test_scoring_model.dart (signatures and doc comments),
test/unit/model/test/test_scoring_model_test.dart (FROZEN, style reference only), and this packet.
Create EXACTLY ONE file: test/unit/model/test/test_scoring_session_test.dart.
Do NOT create, modify, or delete any other file. In particular do NOT touch
test/unit/model/test/test_scoring_model_test.dart (frozen) or anything under lib/ or scripts/.
The requirement IDs below (CONTRACT-MTn) are DERIVED IDs. They do NOT appear in the SRS: do NOT grep the SRS for them.
Every test name MUST start with its ID followed by a colon, e.g. 'CONTRACT-MT1: ...', inside group('CONTRACT-MTn', ...).
Tests must compile and FAIL against the current model.
You may run ONLY:
  flutter analyze test/unit/model/test/test_scoring_session_test.dart
  flutter test test/unit/model/test/test_scoring_session_test.dart
NEVER run git add, git commit, scripts/freeze_tests.sh, or scripts/run_verify.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: Model behaviour under test (approved rulings MT1, MT4-MT11)
Constructor: TestScoringModel({PrerequisiteNotMetException? Function(String testId)? prerequisiteCheck, DateTime Function()? clock}).
- MT1  startTest calls prerequisiteCheck(test.id) FIRST. If it returns an exception, startTest throws that same instance;
       nothing changes and no event is emitted. With no check injected every test is unlocked.
       getPrerequisiteLock(testId) returns the check's result (null when no check is injected).
- MT4  Exactly one ModelEvent per successful mutation, source = the model, message = the mutator name:
       'startTest', 'selectOption', 'submitCurrentAnswer', 'nextQuestion', 'finishTest'. Rejected calls emit nothing.
- MT5  startTest throws ArgumentError (no change, no event) when: the test has zero questions; userId is blank or
       whitespace-only; any question does not have EXACTLY one option with isCorrect == true.
       Starting again while a test is active resets index, selection, answers, finished state and last attempt.
- MT6  selectOption throws StateError (no change, no event) when: no test started; test finished; no current question
       (end state); the current question was already submitted. Re-selecting before submit is allowed.
       submitCurrentAnswer throws StateError (no change, no event) when: no test started; test finished; nothing
       selected; current question already submitted.
- MT7  nextQuestion is allowed without answering. It may move to index == questionCount (end state:
       getCurrentQuestion() == null, isAtEnd() == true). Moving beyond that, or calling it before startTest or after
       finish, throws StateError (no change, no event). nextQuestion clears the selection.
- MT8  finishTest is allowed before all questions are answered; unanswered questions count as incorrect.
- MT9  The first finishTest stores the attempt (getLastAttempt returns the SAME instance) and marks the test finished.
       A second finishTest, or selectOption/submitCurrentAnswer/nextQuestion after finishing, throws StateError.
       finishTest before any startTest throws StateError. startTest clears the finished state and last attempt.
- MT10 startedAt comes from the injected clock (read once per startTest). Attempt id = '<userId>_<testId>_<startedAt.microsecondsSinceEpoch>'.
- MT11 Getters: getTest() (null before start), getQuestionCount() (0 before start), getSelectedOption() (persists after
       submit; cleared by nextQuestion and startTest), getCurrentResult() (null until the current question is submitted,
       then true/false; null again after nextQuestion), getAnsweredCount() (number of submitted questions),
       isAtEnd() (true only when index == questionCount for an active test), isFinished(), getLastAttempt().

## Step 2: IDs and trace table
| ID | Tests | Traces to |
|---|---|---|
| CONTRACT-MT1 | 5 | SRS-3.2.4.3-PCG-1, SRS-3.2.4.2-SR-1 |
| CONTRACT-MT4 | 2 | SRS-3.2.4.2-SR-2, SR-3, SR-4 |
| CONTRACT-MT5 | 6 | SRS-3.2.4.3-SMC-1 |
| CONTRACT-MT6 | 7 | SRS-3.2.4.3-SMC-1, SRS-3.2.4.3-ICS-1 |
| CONTRACT-MT7 | 4 | SRS-3.2.4.2-SR-3 |
| CONTRACT-MT8 | 2 | SRS-3.2.4.3-ICS-2 |
| CONTRACT-MT9 | 5 | SRS-3.2.4.2-SR-4, SRS-3.2.4.3-PAI-1 |
| CONTRACT-MT10 | 2 | SRS-3.2.4.3-PAI-1 |
| CONTRACT-MT11 | 8 | SRS-3.2.4.3-ICS-1, SRS-3.2.4.3-ICS-2, SRS-3.2.4.2-SR-1..4 |
TOTAL: exactly 41 test() cases. Do NOT generate extra tests with loops.

## Step 3: Fixtures, helper and listener (use VERBATIM)
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/test/test_scoring_model.dart';

const AnswerOption q1Right = AnswerOption(text: 'perro', isCorrect: true);
const AnswerOption q1WrongA = AnswerOption(text: 'gato', isCorrect: false);
const AnswerOption q1WrongB = AnswerOption(text: 'caballo', isCorrect: false);
const AnswerOption q2Right = AnswerOption(text: 'Thank you', isCorrect: true);
const AnswerOption q2WrongA = AnswerOption(text: 'Goodbye', isCorrect: false);
const AnswerOption q2WrongB = AnswerOption(text: 'Please', isCorrect: false);

const ImageQuestion q1 = ImageQuestion(
  id: 'q1',
  prompt: 'Which word matches the picture?',
  options: <AnswerOption>[q1Right, q1WrongA, q1WrongB],
  imageUrl: 'https://upload.wikimedia.org/example/dog.jpg',
);
const AudioQuestion q2 = AudioQuestion(
  id: 'q2',
  prompt: 'What does the speaker say?',
  options: <AnswerOption>[q2Right, q2WrongA, q2WrongB],
  audioUrl: 'https://example.invalid/gracias.mp3',
);
const Test twoQ = Test(
  id: 't-1',
  title: 'Two Question Test',
  passingScore: 70,
  questions: <Question>[q1, q2],
);
const PrerequisiteNotMetException lockEx = PrerequisiteNotMetException('m-1', 'c-2');
final DateTime t0 = DateTime.utc(2026, 3, 1, 9);

/// Returns the object thrown synchronously by [f], or null if nothing was thrown.
Object? syncThrow(void Function() f) {
  try {
    f();
  } catch (e) {
    return e;
  }
  return null;
}

/// Records every ModelEvent's message and source.
class SnapshotListener implements ModelListener {
  final List<String> messages = <String>[];
  final List<Object> sources = <Object>[];

  @override
  void modelChanged(ModelEvent event) {
    messages.add(event.message);
    sources.add(event.source);
  }
}
```
In main(): `late TestScoringModel model; late SnapshotListener listener; late List<String> checked; PrerequisiteNotMetException? lock;`
setUp: `checked = <String>[]; lock = null;`
`model = TestScoringModel(prerequisiteCheck: (String id) { checked.add(id); return lock; }, clock: () => t0);`
`listener = SnapshotListener(); model.addModelListener(listener);`
Unless a test says otherwise, use this `model`. Every expected throw MUST be captured with syncThrow and then asserted.
Never use DateTime.now(). Never call any controller.

## Step 4: Write EXACTLY these tests
CONTRACT-MT1 (5):
 a. lock = lockEx; e = syncThrow(startTest(twoQ, 'u-1')) -> e same(lockEx); listener.messages isEmpty; model.getTest() isNull.
 b. lock null; startTest(twoQ, 'u-1') -> checked == ['t-1']; listener.messages == ['startTest'].
 c. lock null; startTest; nextQuestion; then lock = lockEx; e = syncThrow(startTest(twoQ, 'u-1')) -> e same(lockEx);
    getCurrentQuestionIndex() == 1; getTest() same(twoQ); listener.messages == ['startTest', 'nextQuestion'].
 d. getPrerequisiteLock('t-1') isNull while lock null; after lock = lockEx, getPrerequisiteLock('t-1') same(lockEx); checked contains 't-1'.
 e. a fresh TestScoringModel(clock: () => t0) with NO check: getPrerequisiteLock('t-1') isNull; startTest(twoQ, 'u-1') succeeds; getTest() same(twoQ).
CONTRACT-MT4 (2):
 a. startTest; selectOption(q1Right); submitCurrentAnswer(); nextQuestion(); selectOption(q2WrongA); submitCurrentAnswer(); finishTest()
    -> listener.messages == ['startTest','selectOption','submitCurrentAnswer','nextQuestion','selectOption','submitCurrentAnswer','finishTest'].
 b. startTest; selectOption(q1Right) -> listener.sources has length 2 and every source is same(model).
CONTRACT-MT5 (6): a-e each: e = syncThrow(...) isA<ArgumentError>(); listener.messages isEmpty; model.getTest() isNull.
 a. Test with zero questions (id 't-0', passingScore 70, questions: <Question>[]).
 b. startTest(twoQ, '').
 c. startTest(twoQ, '   ').
 d. Test 't-z' with one SimulationQuestion whose 3 options are all isCorrect: false.
 e. Test 't-2c' with one SimulationQuestion having 2 options with isCorrect: true and 1 false.
 f. startTest; selectOption(q1Right); submitCurrentAnswer(); nextQuestion(); startTest(twoQ, 'u-1') ->
    getCurrentQuestionIndex() == 0; getSelectedOption() isNull; getAnsweredCount() == 0; getScore() == 0;
    isFinished() isFalse; getLastAttempt() isNull; listener.messages.last == 'startTest'.
CONTRACT-MT6 (7): for every rejected call also assert listener.messages is unchanged (compare length before/after).
 a. no startTest; e = syncThrow(selectOption(q1Right)) isA<StateError>().
 b. startTest; selectOption(q1Right); submitCurrentAnswer(); e = syncThrow(selectOption(q1WrongA)) isA<StateError>(); getSelectedOption() same(q1Right).
 c. startTest; nextQuestion(); nextQuestion(); e = syncThrow(selectOption(q2Right)) isA<StateError>().
 d. startTest; selectOption(q1WrongA); selectOption(q1Right) -> listener.messages == ['startTest','selectOption','selectOption']; getSelectedOption() same(q1Right).
 e. startTest; e = syncThrow(submitCurrentAnswer()) isA<StateError>(); getAnsweredCount() == 0.
 f. startTest; selectOption(q1Right); submitCurrentAnswer(); e = syncThrow(submitCurrentAnswer()) isA<StateError>(); getAnsweredCount() == 1.
 g. no startTest; e = syncThrow(submitCurrentAnswer()) isA<StateError>().
CONTRACT-MT7 (4):
 a. startTest; nextQuestion() -> getCurrentQuestionIndex() == 1; getCurrentQuestion() same(q2); listener.messages.last == 'nextQuestion'.
 b. startTest; nextQuestion(); nextQuestion() -> getCurrentQuestionIndex() == 2; getCurrentQuestion() isNull; isAtEnd() isTrue.
 c. startTest; nextQuestion(); nextQuestion(); e = syncThrow(nextQuestion()) isA<StateError>(); getCurrentQuestionIndex() == 2; messages unchanged.
 d. no startTest; e = syncThrow(nextQuestion()) isA<StateError>(); getCurrentQuestionIndex() == 0.
CONTRACT-MT8 (2):
 a. startTest; selectOption(q1Right); submitCurrentAnswer(); a = finishTest() -> a.score == 50; a.passed isFalse; isFinished() isTrue.
 b. startTest; a = finishTest() -> a.score == 0; a.passed isFalse; getLastAttempt() same(a).
CONTRACT-MT9 (5):
 a. startTest; a = finishTest(); e = syncThrow(finishTest()) isA<StateError>(); getLastAttempt() same(a); messages.last == 'finishTest' and count of 'finishTest' == 1.
 b. startTest; finishTest(); e = syncThrow(selectOption(q1Right)) isA<StateError>().
 c. startTest; selectOption(q1Right); finishTest(); e = syncThrow(submitCurrentAnswer()) isA<StateError>(); getAnsweredCount() == 0.
 d. startTest; finishTest(); e = syncThrow(nextQuestion()) isA<StateError>(); getCurrentQuestionIndex() == 0.
 e. startTest; finishTest(); startTest(twoQ, 'u-1') -> isFinished() isFalse; getLastAttempt() isNull; getCurrentQuestionIndex() == 0; messages.last == 'startTest'.
CONTRACT-MT10 (2):
 a. startTest(twoQ, 'u-1'); a = finishTest() -> a.startedAt == t0; a.id == 'u-1_t-1_${t0.microsecondsSinceEpoch}'.
 b. a model whose clock returns t0 on the first call and t1 = DateTime.utc(2026, 3, 2, 10) on every later call
    (use a counter); startTest; finishTest(); startTest(twoQ, 'u-1'); a = finishTest() -> a.startedAt == t1;
    a.id == 'u-1_t-1_${t1.microsecondsSinceEpoch}'.
CONTRACT-MT11 (8):
 a. before startTest: getTest() isNull; getQuestionCount() == 0; getSelectedOption() isNull; getCurrentResult() isNull;
    getAnsweredCount() == 0; isAtEnd() isFalse; isFinished() isFalse; getLastAttempt() isNull.
 b. startTest -> getTest() same(twoQ); getQuestionCount() == 2.
 c. startTest; selectOption(q1WrongA) -> getSelectedOption() same(q1WrongA); nextQuestion() -> getSelectedOption() isNull.
 d. startTest -> getCurrentResult() isNull; selectOption(q1Right); submitCurrentAnswer() -> getCurrentResult() isTrue;
    getSelectedOption() same(q1Right); nextQuestion() -> getCurrentResult() isNull.
 e. startTest; selectOption(q1WrongB); submitCurrentAnswer() -> getCurrentResult() isFalse.
 f. startTest -> getAnsweredCount() == 0; answer q1 -> 1; nextQuestion; answer q2 -> 2.
 g. startTest; nextQuestion() -> isAtEnd() isFalse (index 1 is the last question); nextQuestion() -> isAtEnd() isTrue.
 h. startTest; answer q1 correctly; nextQuestion; answer q2 correctly; a = finishTest() -> getLastAttempt() same(a);
    isFinished() isTrue; a.score == 100; a.passed isTrue.

## Step 5: Verification
  flutter analyze test/unit/model/test/test_scoring_session_test.dart   (No issues found!)
  flutter test test/unit/model/test/test_scoring_session_test.dart
Expected against the current model: 41 tests, ZERO passing. Every test ends as an assertion failure or an
UnimplementedError error. If any test passes, or errors with anything other than UnimplementedError, fix the TEST.

### CRITICAL REQUIREMENTS ###
Do NOT modify lib/, scripts/, or the frozen test_scoring_model_test.dart.
Do NOT run git add, git commit, freeze_tests.sh, or run_verify.sh.
Report exactly: "RED MODEL SUITE COMPLETE: 41 tests, all failing (<F> failure + <E> error). Awaiting human gate."
with <F> and <E> filled in from the test run.
### CRITICAL REQUIREMENTS ###
