import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';

/// MVC Model managing end-of-module competency test scoring.
class TestScoringModel extends AbstractModel {
  /// The module competency test currently being attempted.
  Test? _currentTest;

  /// Recorded test attempt reflecting learner answers and final score.
  TestAttempt? _currentAttempt;

  /// Zero-based index of the question currently presented to the learner.
  int _currentQuestionIndex = 0;

  /// Currently selected multiple-choice answer option.
  AnswerOption? _selectedOption;

  /// Creates a [TestScoringModel].
  TestScoringModel();

  /// Starts [test] for [userId].
  ///
  /// Throws [PrerequisiteNotMetException] if required module lessons are incomplete.
  void startTest(Test test, String userId) {
    _currentTest = test;
    _currentQuestionIndex = 0;
    throw UnimplementedError('Pending implementation.');
  }

  /// Selects [option] for the currently presented question.
  void selectOption(AnswerOption option) {
    _selectedOption = option;
    throw UnimplementedError('Pending implementation.');
  }

  /// Submits the currently selected answer and returns whether it is correct.
  bool submitCurrentAnswer() {
    _selectedOption;
    _currentTest;
    throw UnimplementedError('Pending implementation.');
  }

  /// Advances to the next question in the test.
  void nextQuestion() {
    _currentQuestionIndex++;
    _selectedOption = null;
    throw UnimplementedError('Pending implementation.');
  }

  /// Finalizes the test and returns the recorded [TestAttempt].
  TestAttempt finishTest() {
    _currentAttempt = null;
    _currentTest;
    throw UnimplementedError('Pending implementation.');
  }

  /// Returns the current running score.
  int getScore() {
    _currentAttempt;
    throw UnimplementedError('Pending implementation.');
  }

  /// Returns the question currently presented to the learner.
  Question? getCurrentQuestion() {
    _currentTest;
    _currentQuestionIndex;
    throw UnimplementedError('Pending implementation.');
  }

  /// Returns the zero-based index of the current question.
  int getCurrentQuestionIndex() {
    _currentQuestionIndex;
    throw UnimplementedError('Pending implementation.');
  }
}
