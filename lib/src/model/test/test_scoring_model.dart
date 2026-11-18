import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';

/// MVC Model managing end-of-module competency test scoring.
class TestScoringModel extends AbstractModel {
  Test? _currentTest;
  String? _userId;
  DateTime? _startedAt;
  int _currentQuestionIndex = 0;
  AnswerOption? _selectedOption;
  final Map<int, bool> _answers = <int, bool>{};

  /// Creates a [TestScoringModel].
  TestScoringModel();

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
}
