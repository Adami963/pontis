# PACKET 08I-RED: Module Test Scoring Unit Tests (TestScoringModel)

### CRITICAL REQUIREMENTS ###
You are an expert test engineer operating on Fedora Linux in a STRICT RED SESSION.
Strictly adhere to the policies in AGENTS.md.
You are given ONLY: the SRS requirements, contract rules, interpretations, and API signatures quoted below, and lib/src/contract/domain_contract.dart.
Do NOT open, read, or modify ANY file under lib/src/model/. Do NOT modify ANY file under lib/, scripts/, or packets/.
Write exactly ONE file: test/unit/model/test/test_scoring_model_test.dart (create its directories). Do not create or modify any other file.
Every test name MUST begin with one ID from the tables below followed by a colon and a space, formatted exactly like "SRS-3.2.4.3-ICS-1: ...".
Tests MUST compile, run, and FAIL against the current throwing stubs. Every failure MUST be caused by an UnimplementedError thrown from TestScoringModel.startTest.
Weak matchers and exception tests are FORBIDDEN: do not use throwsA, throwsException, isA, try/catch, or any expectation that mentions UnimplementedError or PrerequisiteNotMetException.
Do NOT use mockito, mocktail, or any mocking package. Use hand-written fakes only.
If the contract's Test class clashes with a name exported by flutter_test, resolve it with an import prefix or a hide clause on the flutter_test import. Never rename anything in the contract.
Do NOT write tests for: prerequisite gating, zero-question tests, finishing before all questions are answered, submitting with nothing selected, selecting an option that belongs to another question, advancing past the last question, the attempt id, persistence or sync, or any behavior not listed below.
If any requirement seems ambiguous or contradictory, do NOT invent a test. Stop and report it.
### CRITICAL REQUIREMENTS ###

## Step 1: SRS requirements (verbatim; whitespace normalized)
- **SRS-3.2.4.3-SMC-1** (SRS 3.2.4.3, group "Standardized Multiple-Choice Format"): The system shall format all Module Test assessment items exclusively as multiple-choice questions with single-select answer options.
- **SRS-3.2.4.3-ICS-1** (SRS 3.2.4.3, group "Immediate Item Feedback & Cumulative Scoring", first bullet): The system shall render immediate visual feedback (correct or incorrect indicator) upon the selection of an answer choice for each test question.
- **SRS-3.2.4.3-ICS-2** (same group, second bullet): The system shall calculate and display a final percentage score upon completion of all test items.
- **SRS-3.2.6.3-HCR-5** (SRS 3.2.6.3, group "Hierarchical Completion Rules", fifth bullet): The system shall mark a Module complete once the user successfully completes its corresponding Module Test.

## Step 2: Contract rules (from the ratified stub documentation; use the ID shown)
- **CONTRACT-StartTest**: TestScoringModel.startTest "Starts [test] for [userId]." (the stub also resets the current question index to zero).
- **CONTRACT-FinishTest**: TestScoringModel.finishTest "Finalizes the test and returns the recorded [TestAttempt]."

## Step 3: Project interpretation (ratified by the human engineer)
- The user's answer to each question is made with selectOption (single-select: a later selection replaces an earlier one) and evaluated by submitCurrentAnswer, which returns true if the currently selected option is the correct one for the current question, otherwise false.
- score = round(100 * correctAnswers / totalQuestions) using Dart's round(). Unanswered questions count as wrong. TestAttempt.score is this integer percentage.
- getScore() returns the same percentage, computed from the answers submitted so far over the WHOLE test (so after one correct answer in a four-question test, getScore() is 25).
- TestAttempt.passed is true if and only if score >= test.passingScore (this is what "successfully completes" means in SRS-3.2.6.3-HCR-5).
- finishTest returns a TestAttempt whose testId is the test's id, whose userId is the user given to startTest, and whose startedAt is the system time at which startTest was called.
- nextQuestion advances the current question index by one; getCurrentQuestion returns the question at the current index.

## Step 4: API under test
Imports: package:flutter_test/flutter_test.dart, package:pontis/src/contract/domain_contract.dart,
package:pontis/src/model/test/test_scoring_model.dart.
Import only what the tests use.

    class TestScoringModel {
      TestScoringModel();
      void startTest(Test test, String userId);   // may throw PrerequisiteNotMetException; do not test that
      void selectOption(AnswerOption option);
      bool submitCurrentAnswer();
      void nextQuestion();
      TestAttempt finishTest();
      int getScore();
      Question? getCurrentQuestion();
      int getCurrentQuestionIndex();
    }
    // Contract types (read their exact constructors in domain_contract.dart):
    // Test(id, title, passingScore, questions), abstract Question(id, prompt, options) with a const constructor,
    // AnswerOption(text, isCorrect), TestAttempt(id, testId, userId, startedAt, score, passed)

## Step 5: Fixture (declare it in the test file; use exactly these values)
- class _TestQuestion extends Question with a const constructor passing id, prompt, and options to super (use super parameters).
- final List<AnswerOption> right = List.generate(4, (i) => AnswerOption(text: 'right-$i', isCorrect: true)); final List<AnswerOption> wrong = List.generate(4, (i) => AnswerOption(text: 'wrong-$i', isCorrect: false));
- final List<Question> questions = List.generate(4, (i) => _TestQuestion(id: 'q$i', prompt: 'Question $i', options: [right[i], wrong[i]]));
- moduleTest = Test(id: 'test-001', title: 'Module 1 Test', passingScore: 75, questions: questions)
- threeQuestionTest = Test(id: 'test-003', title: 'Short Test', passingScore: 50, questions: questions.sublist(0, 3))
- strictTest = Test(id: 'test-004', title: 'Strict Test', passingScore: 76, questions: questions)
- const userId = 'user-001'
- Helper void answerWith(TestScoringModel m, List<AnswerOption> picks): for each index i, call m.selectOption(picks[i]) then m.submitCurrentAnswer(); and, only if i is not the last index, call m.nextQuestion().
- setUp for every test: model = TestScoringModel(); model.startTest(moduleTest, userId). Tests that need a different Test build their own TestScoringModel inside the test body and call startTest on it there.

## Step 6: Required test plan (exactly these 21 tests, one test() each, one group() per ID)
SRS-3.2.4.3-SMC-1 (single-select):
1. select wrong[0], then select right[0], then submit: returns true (the later selection replaces the earlier one)
2. select right[0], then select wrong[0], then submit: returns false (the latest selection is evaluated)

SRS-3.2.4.3-ICS-1 (immediate feedback):
3. selecting right[0] and submitting returns true
4. selecting wrong[0] and submitting returns false
5. feedback is per question: answer question 0 with right[0] (submit returns true), call nextQuestion, answer question 1 with wrong[1] (submit returns false). Do not use answerWith in this test; check each return value.

SRS-3.2.4.3-ICS-2 (percentage score):
6. four of four correct: answerWith [right0, right1, right2, right3], finishTest().score is 100
7. none correct: answerWith [wrong0, wrong1, wrong2, wrong3], score is 0
8. two of four correct: [right0, right1, wrong2, wrong3], score is 50
9. three of four correct: [right0, right1, right2, wrong3], score is 75
10. three-question test, one correct: new model on threeQuestionTest, answerWith [right0, wrong1, wrong2], score is 33
11. three-question test, two correct: new model on threeQuestionTest, answerWith [right0, right1, wrong2], score is 67
12. getScore equals the final score: answerWith [right0, right1, right2, wrong3]; read getScore() BEFORE calling finishTest; getScore() is 75 and finishTest().score is 75
13. running score over the whole test: answer question 0 correctly, getScore() is 25; call nextQuestion, answer question 1 incorrectly, getScore() is still 25

SRS-3.2.6.3-HCR-5 (successful completion means passing):
14. score exactly at passingScore passes: moduleTest (passingScore 75), three of four correct, finishTest().passed is true
15. score below passingScore fails: moduleTest, two of four correct, passed is false
16. one point below passingScore fails: new model on strictTest (passingScore 76), three of four correct (score 75), passed is false

CONTRACT-FinishTest:
17. the attempt records the test and user: after answering all four, finishTest().testId is 'test-001' and finishTest().userId is 'user-001'
18. the attempt start time falls in the clock window: build a new model in the test body; capture final before = DateTime.now(); call startTest(moduleTest, userId); answerWith all four right; final attempt = finishTest(); capture final after = DateTime.now(); then expect(attempt.startedAt.isBefore(before), isFalse) and expect(attempt.startedAt.isAfter(after), isFalse). These are the only two uses of DateTime.now() in the file.

CONTRACT-StartTest:
19. after startTest the index is 0 and the current question is the first question: getCurrentQuestionIndex() is 0 and getCurrentQuestion() is same(questions[0])
20. nextQuestion advances: after one nextQuestion, getCurrentQuestionIndex() is 1 and getCurrentQuestion() is same(questions[1])
21. starting the test again resets the index: call nextQuestion twice, then startTest(moduleTest, userId) again, then getCurrentQuestionIndex() is 0

Style rules:
- No randomness, no skip, no loops that generate test names (the answerWith helper may loop).
- Explicit expectations only (isTrue, isFalse, equals, same). No tautologies.
- Make each test name state the scenario, after the ID.

## Step 7: Verification
Execute:

    flutter test test/unit/model/test/test_scoring_model_test.dart

Mandatory outcome: all 21 tests FAIL because TestScoringModel.startTest throws UnimplementedError.
If any test passes, it is flawed: rewrite it. If the file does not compile, fix the TEST file only (never lib/).

### CRITICAL REQUIREMENTS ###
Do NOT modify any file under lib/.
Do NOT run git commit. Do NOT run scripts/freeze_tests.sh.
Report exactly: "RED SUITE COMPLETE: Tests written and verified failing. Awaiting human review gate."
### CRITICAL REQUIREMENTS ###
