import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/fillinblank/fill_in_blank_model.dart';

/// MVC Controller processing user interactions in fill-in-the-blank exercises.
///
/// Actions (ruling FB8): 'load', 'place', 'remove', 'submit', 'reset'.
class FillInBlankController extends AbstractController {
  /// Creates a [FillInBlankController].
  FillInBlankController();

  @override
  void operation(String action, [dynamic parameter]) {
    final model = getModel();
    if (model is! FillInBlankModel) {
      throw StateError(
        'FillInBlankController: a FillInBlankModel must be injected before "$action".',
      );
    }

    switch (action) {
      case 'load':
        if (parameter is FillInBlankExercise) {
          model.loadExercise(parameter);
        } else if (parameter is ({
          FillInBlankExercise exercise,
          List<WordTile> wordBank
        })) {
          model.loadExercise(parameter.exercise, wordBank: parameter.wordBank);
        } else {
          throw ArgumentError.value(
            parameter,
            'parameter',
            'Action "load" requires a FillInBlankExercise or '
                '({FillInBlankExercise exercise, List<WordTile> wordBank}).',
          );
        }
      case 'place':
        if (parameter is! WordTile) {
          throw ArgumentError.value(
            parameter,
            'parameter',
            'Action "place" requires a WordTile.',
          );
        }
        model.placeInFirstEmptySlot(parameter);
      case 'remove':
        if (parameter is! int || parameter < 0) {
          throw ArgumentError.value(
            parameter,
            'parameter',
            'Action "remove" requires a slot index int >= 0.',
          );
        }
        model.removeTile(parameter);
      case 'submit':
        model.submit();
      case 'reset':
        model.reset();
      default:
        throw UnsupportedError(
          'FillInBlankController: unknown action "$action".',
        );
    }
  }
}
