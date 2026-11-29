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
