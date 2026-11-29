import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';

/// MVC Model managing end-of-module competency test scoring.
class TestScoringModel extends AbstractModel {
  /// Optional prerequisite gate (ruling MT1): returns `null` when the test
  /// with the given id is unlocked, otherwise the exception [startTest] throws.
  final PrerequisiteNotMetException? Function(String testId)?
      _prerequisiteCheck;

  /// Injected clock for attempt start times (ruling MT10).
  final DateTime Function() _clock;

  Test? _currentTest;
  String? _userId;
  DateTime? _startedAt;
  int _currentQuestionIndex = 0;
  AnswerOption? _selectedOption;
  final Map<int, bool> _answers = <int, bool>{};

  /// Creates a [TestScoringModel].
  ///
  /// Without [prerequisiteCheck] every test is unlocked (ruling MT1, logged
  /// open issue). [clock] defaults to the system clock.
  TestScoringModel({
    PrerequisiteNotMetException? Function(String testId)? prerequisiteCheck,
    DateTime Function()? clock,
  })  : _prerequisiteCheck = prerequisiteCheck,
        _clock = clock ?? DateTime.now;

  // OPEN ISSUE: prerequisite gating (PrerequisiteNotMetException) is not implemented; see Phase 5 report.
  /// Starts [test] for [userId] and resets test session state.
  ///
  /// Throws [PrerequisiteNotMetException] if required module lessons are incomplete.
  void startTest(Test test, String userId) {
    _currentTest = test;
    _userId = userId;
    _startedAt = DateTime.now();
    _currentQuestionIndex = 0;
    _selectedOption = null;
    _answers.clear();
  }

  /// Selects [option] for the currently presented question.
  ///
  /// Later selections replace earlier ones (SRS-3.2.4.3-SMC-1).
  void selectOption(AnswerOption option) {
    _selectedOption = option;
  }

  /// Submits the currently selected answer and returns whether it is correct.
  ///
  /// Evaluates correctness against current question options (SRS-3.2.4.3-ICS-1).
  bool submitCurrentAnswer() {
    final Question? currentQuestion = getCurrentQuestion();
    final AnswerOption? selected = _selectedOption;
    if (_currentTest == null || selected == null || currentQuestion == null) {
      return false;
    }
    final bool isCorrect =
        currentQuestion.options.contains(selected) && selected.isCorrect;
    _answers[_currentQuestionIndex] = isCorrect;
    return isCorrect;
  }

  /// Advances to the next question in the test and clears current selection.
  void nextQuestion() {
    _currentQuestionIndex++;
    _selectedOption = null;
  }

  /// Finalizes the test, evaluates passing threshold (SRS-3.2.6.3-HCR-5),
  /// and returns the recorded [TestAttempt].
  ///
  /// Throws [StateError] if there is no active test.
  TestAttempt finishTest() {
    final Test? test = _currentTest;
    final String? userId = _userId;
    final DateTime? startedAt = _startedAt;
    if (test == null || userId == null || startedAt == null) {
      throw StateError('No active test to finish.');
    }
    final int score = getScore();
    final bool passed = score >= test.passingScore;
    return TestAttempt(
      id: '${userId}_${test.id}_${startedAt.microsecondsSinceEpoch}',
      testId: test.id,
      userId: userId,
      startedAt: startedAt,
      score: score,
      passed: passed,
    );
  }

  /// Returns the current running score as a rounded percentage (SRS-3.2.4.3-ICS-2).
  int getScore() {
    final Test? test = _currentTest;
    if (test == null || test.questions.isEmpty) {
      return 0;
    }
    final int correctCount =
        _answers.values.where((bool correct) => correct).length;
    return ((100.0 * correctCount) / test.questions.length).round();
  }

  /// Returns the question currently presented to the learner, or null if none.
  Question? getCurrentQuestion() {
    final Test? test = _currentTest;
    if (test == null) {
      return null;
    }
    if (_currentQuestionIndex < 0 ||
        _currentQuestionIndex >= test.questions.length) {
      return null;
    }
    return test.questions[_currentQuestionIndex];
  }

  /// Returns the zero-based index of the current question.
  int getCurrentQuestionIndex() {
    return _currentQuestionIndex;
  }

  // C4-1 skeleton: read-only getters (ruling MT11), implemented in 13m GREEN.

  /// Returns the active test, or `null` before [startTest].
  Test? getTest() {
    throw UnimplementedError('Pending implementation.');
  }

  /// Returns the number of questions in the active test (0 if none).
  int getQuestionCount() {
    throw UnimplementedError('Pending implementation.');
  }

  /// Returns the option selected for the current question, if any.
  AnswerOption? getSelectedOption() {
    throw UnimplementedError('Pending implementation.');
  }

  /// Returns whether the current question was answered correctly, or `null`
  /// until it is submitted (SRS-3.2.4.3-ICS-1).
  bool? getCurrentResult() {
    throw UnimplementedError('Pending implementation.');
  }

  /// Returns how many questions have been submitted in the active test.
  int getAnsweredCount() {
    throw UnimplementedError('Pending implementation.');
  }

  /// Returns whether the question index has moved past the last question.
  bool isAtEnd() {
    throw UnimplementedError('Pending implementation.');
  }

  /// Returns whether [finishTest] has completed for the active test.
  bool isFinished() {
    throw UnimplementedError('Pending implementation.');
  }

  /// Returns the attempt recorded by the last [finishTest], or `null`.
  TestAttempt? getLastAttempt() {
    throw UnimplementedError('Pending implementation.');
  }

  /// Returns `null` when [testId] is unlocked (or no check is injected),
  /// otherwise the [PrerequisiteNotMetException] [startTest] would throw.
  PrerequisiteNotMetException? getPrerequisiteLock(String testId) {
    _prerequisiteCheck;
    _clock;
    throw UnimplementedError('Pending implementation.');
  }
}
