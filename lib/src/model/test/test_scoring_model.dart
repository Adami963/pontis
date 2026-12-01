import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';

/// MVC Model managing end-of-module competency test scoring and session state.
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
  bool _finished = false;
  TestAttempt? _lastAttempt;

  /// Creates a [TestScoringModel].
  ///
  /// Without [prerequisiteCheck] every test is unlocked (ruling MT1).
  /// [clock] defaults to the system clock (ruling MT10).
  TestScoringModel({
    PrerequisiteNotMetException? Function(String testId)? prerequisiteCheck,
    DateTime Function()? clock,
  })  : _prerequisiteCheck = prerequisiteCheck,
        _clock = clock ?? DateTime.now;

  /// Starts [test] for [userId], resets test session state, and emits
  /// `'startTest'`.
  ///
  /// Throws [PrerequisiteNotMetException] if the prerequisite gate rejects
  /// `test.id` (ruling MT1).
  /// Throws [ArgumentError] if `test.questions` is empty, [userId] is blank,
  /// or any question does not have exactly one correct option (ruling MT5).
  void startTest(Test test, String userId) {
    final PrerequisiteNotMetException? lock =
        _prerequisiteCheck?.call(test.id);
    if (lock != null) {
      throw lock;
    }
    if (test.questions.isEmpty) {
      throw ArgumentError.value(
        test.questions,
        'test.questions',
        'Test must contain at least one question.',
      );
    }
    if (userId.trim().isEmpty) {
      throw ArgumentError.value(
        userId,
        'userId',
        'User id cannot be empty.',
      );
    }
    for (final Question question in test.questions) {
      final int correctCount =
          question.options.where((AnswerOption o) => o.isCorrect).length;
      if (correctCount != 1) {
        throw ArgumentError.value(
          question.options,
          'question.options',
          'Question ${question.id} must have exactly one correct option.',
        );
      }
    }

    _currentTest = test;
    _userId = userId;
    _currentQuestionIndex = 0;
    _selectedOption = null;
    _answers.clear();
    _finished = false;
    _lastAttempt = null;
    _startedAt = _clock();
    _emit('startTest');
  }

  /// Selects [option] for the currently presented question and emits
  /// `'selectOption'`.
  ///
  /// Later selections replace earlier ones before submission
  /// (SRS-3.2.4.3-SMC-1).
  ///
  /// Throws [StateError] if no test has been started, the test is finished,
  /// there is no current question, or the current question has already been
  /// submitted (rulings MT6, MT9).
  void selectOption(AnswerOption option) {
    if (_currentTest == null ||
        _finished ||
        getCurrentQuestion() == null ||
        _answers.containsKey(_currentQuestionIndex)) {
      throw StateError('Cannot select an option in the current test state.');
    }
    _selectedOption = option;
    _emit('selectOption');
  }

  /// Submits the currently selected answer, records correctness, emits
  /// `'submitCurrentAnswer'`, and returns whether it is correct.
  ///
  /// Evaluates correctness against current question options (SRS-3.2.4.3-ICS-1)
  /// without clearing the current selection (rulings MT6, MT11).
  ///
  /// Throws [StateError] if no test has been started, the test is finished,
  /// there is no current question, no option is selected, or the current
  /// question has already been submitted (rulings MT6, MT9).
  bool submitCurrentAnswer() {
    final Question? currentQuestion = getCurrentQuestion();
    final AnswerOption? selected = _selectedOption;
    if (_currentTest == null ||
        _finished ||
        currentQuestion == null ||
        selected == null ||
        _answers.containsKey(_currentQuestionIndex)) {
      throw StateError('Cannot submit an answer in the current test state.');
    }
    final bool isCorrect =
        currentQuestion.options.contains(selected) && selected.isCorrect;
    _answers[_currentQuestionIndex] = isCorrect;
    _emit('submitCurrentAnswer');
    return isCorrect;
  }

  /// Advances to the next question in the test, clears the current selection,
  /// and emits `'nextQuestion'`.
  ///
  /// Throws [StateError] if no test has been started, the test is finished, or
  /// the index is already past the last question (rulings MT7, MT9).
  void nextQuestion() {
    final Test? test = _currentTest;
    if (test == null ||
        _finished ||
        _currentQuestionIndex >= test.questions.length) {
      throw StateError(
        'Cannot advance to the next question in the current test state.',
      );
    }
    _currentQuestionIndex++;
    _selectedOption = null;
    _emit('nextQuestion');
  }

  /// Finalizes the test, evaluates passing threshold (SRS-3.2.6.3-HCR-5),
  /// stores the recorded [TestAttempt], emits `'finishTest'`, and returns it.
  ///
  /// Unanswered questions count as incorrect (ruling MT8).
  ///
  /// Throws [StateError] if no test has been started or the test is already
  /// finished (ruling MT9).
  TestAttempt finishTest() {
    final Test? test = _currentTest;
    final String? userId = _userId;
    final DateTime? startedAt = _startedAt;
    if (test == null || userId == null || startedAt == null || _finished) {
      throw StateError('No active unfinished test to finish.');
    }
    final int score = getScore();
    final bool passed = score >= test.passingScore;
    final TestAttempt attempt = TestAttempt(
      id: '${userId}_${test.id}_${startedAt.microsecondsSinceEpoch}',
      testId: test.id,
      userId: userId,
      startedAt: startedAt,
      score: score,
      passed: passed,
    );
    _lastAttempt = attempt;
    _finished = true;
    _emit('finishTest');
    return attempt;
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

  /// Returns the active test, or `null` before [startTest].
  Test? getTest() => _currentTest;

  /// Returns the number of questions in the active test (0 if none).
  int getQuestionCount() => _currentTest?.questions.length ?? 0;

  /// Returns the option selected for the current question, if any.
  AnswerOption? getSelectedOption() => _selectedOption;

  /// Returns whether the current question was answered correctly, or `null`
  /// until it is submitted (SRS-3.2.4.3-ICS-1).
  bool? getCurrentResult() => _answers[_currentQuestionIndex];

  /// Returns how many questions have been submitted in the active test.
  int getAnsweredCount() => _answers.length;

  /// Returns whether the question index has moved past the last question.
  bool isAtEnd() {
    final Test? test = _currentTest;
    return test != null && _currentQuestionIndex == test.questions.length;
  }

  /// Returns whether [finishTest] has completed for the active test.
  bool isFinished() => _finished;

  /// Returns the attempt recorded by the last [finishTest], or `null`.
  TestAttempt? getLastAttempt() => _lastAttempt;

  /// Returns `null` when [testId] is unlocked (or no check is injected),
  /// otherwise the [PrerequisiteNotMetException] [startTest] would throw.
  PrerequisiteNotMetException? getPrerequisiteLock(String testId) =>
      _prerequisiteCheck?.call(testId);

  void _emit(String message) =>
      notifyChanged(ModelEvent(source: this, message: message));
}
