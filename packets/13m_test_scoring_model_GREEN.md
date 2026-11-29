# PACKET 13M-GREEN: TestScoringModel Session Implementation (Component 4)

### CRITICAL REQUIREMENTS ###
You are an expert Dart software engineer operating on Fedora Linux in a STRICT GREEN SESSION.
Strictly adhere to the policies in AGENTS.md.
You may READ: test/unit/model/test/test_scoring_session_test.dart (frozen, failing),
test/unit/model/test/test_scoring_model_test.dart (frozen, must stay green),
lib/src/contract/domain_contract.dart, packages/mvc_framework/,
lib/src/model/progress/user_progress_model.dart (event-emission style reference only), and this packet.
Modify EXACTLY ONE file: lib/src/model/test/test_scoring_model.dart.
You are STRICTLY FORBIDDEN from creating, editing, or deleting anything under test/ or scripts/,
and from modifying any other lib/ file (controllers, views, the domain contract are off-limits).
Do NOT change the public API: every public method/getter name, parameter list and return type, and the
constructor `TestScoringModel({prerequisiteCheck, clock})`, must stay exactly as they are. Private helpers are allowed.
Do NOT import package:flutter, dart:ui, dart:io or dart:html in the model.
Requirement IDs (CONTRACT-MTn, SRS-...) are DERIVED: do NOT grep the SRS for them.
NEVER run git add, git commit, or scripts/freeze_tests.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: Rules to implement (approved rulings MT1, MT4-MT11)
State: _currentTest, _userId, _startedAt, _currentQuestionIndex, _selectedOption, _answers (index -> correct),
plus NEW private fields `bool _finished = false;` and `TestAttempt? _lastAttempt;`.
Events: private `_emit(String message)` calling `notifyChanged(ModelEvent(source: this, message: message))`,
called exactly once at the END of each successful mutator with the mutator's name. Rejected calls throw before
changing anything and emit nothing.
- startTest(test, userId):
  1. MT1: `final PrerequisiteNotMetException? lock = _prerequisiteCheck?.call(test.id); if (lock != null) throw lock;`
  2. MT5: ArgumentError if test.questions is empty; if userId.trim() is empty; if any question does not have
     exactly one option with isCorrect == true.
  3. Reset: _currentTest, _userId, _currentQuestionIndex = 0, _selectedOption = null, _answers.clear(),
     _finished = false, _lastAttempt = null, and `_startedAt = _clock();` (read the clock exactly once here).
  4. _emit('startTest').
- selectOption(option): StateError if no test started, if _finished, if getCurrentQuestion() is null, or if the current
  index is already in _answers. Then set _selectedOption; _emit('selectOption').
- submitCurrentAnswer(): StateError if no test started, if _finished, if getCurrentQuestion() is null, if
  _selectedOption is null, or if the current index is already in _answers. Then isCorrect =
  `currentQuestion.options.contains(selected) && selected.isCorrect`; store it; _emit('submitCurrentAnswer');
  return isCorrect. The selection is NOT cleared by submit.
- nextQuestion(): StateError if no test started, if _finished, or if _currentQuestionIndex >= questions.length.
  Then increment the index, clear _selectedOption; _emit('nextQuestion').
- finishTest(): StateError if no test started or if _finished. Build the TestAttempt exactly as today
  (id '<userId>_<testId>_<startedAt.microsecondsSinceEpoch>', score = getScore(), passed = score >= passingScore),
  store it in _lastAttempt, set _finished = true; _emit('finishTest'); return it.
- Getters (MT11): getTest() => _currentTest; getQuestionCount() => _currentTest?.questions.length ?? 0;
  getSelectedOption() => _selectedOption; getCurrentResult() => _answers[_currentQuestionIndex] (null when absent);
  getAnsweredCount() => _answers.length; isAtEnd() => test != null && index == questions.length;
  isFinished() => _finished; getLastAttempt() => _lastAttempt;
  getPrerequisiteLock(testId) => _prerequisiteCheck?.call(testId) (null when no check is injected).
- getScore(), getCurrentQuestion(), getCurrentQuestionIndex(): unchanged.
- Remove the "OPEN ISSUE: prerequisite gating" comment and the skeleton "_prerequisiteCheck; _clock;" statements.
  Update doc comments to describe the behaviour above.

## Step 2: Verification
Run, in order:
  flutter analyze                                                    (No issues found!)
  flutter test test/unit/model/test/test_scoring_session_test.dart   (41 pass)
  flutter test test/unit/model/test/test_scoring_model_test.dart     (21 pass, frozen)
  flutter test test/unit/controller/test_scoring_controller_test.dart (29 pass, frozen)
  ./scripts/run_verify.sh                                            (all 6 gates pass)
If a test fails, fix the MODEL only. Never edit a test.

### CRITICAL REQUIREMENTS ###
Do NOT touch test/ or scripts/. Do NOT modify any lib/ file except lib/src/model/test/test_scoring_model.dart.
Do NOT change the public API. Do NOT run git add, git commit, or freeze_tests.sh.
Report exactly: "GREEN MODEL COMPLETE: 41/41 session tests, 21/21 frozen Phase 5 tests, 29/29 controller tests pass; run_verify 6/6. Awaiting human review."
Then pause and wait for human review.
### CRITICAL REQUIREMENTS ###
