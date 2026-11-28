import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/flashcard/flashcard_model.dart';

/// MVC Controller processing user interactions in flashcard study sessions.
///
/// Supported actions (REQ-CTRL-FLSH-01..07):
/// - `'flip'`: no payload; calls [FlashcardModel.flipCard].
/// - `'rate'`: payload [Rating]; calls [FlashcardModel.rateCurrentCard].
/// - `'shuffle'`: no payload; calls [FlashcardModel.shuffleCards].
/// - `'load'`: payload `List<Flashcard>`; calls [FlashcardModel.loadCards]
///   with the identical list instance.
///
/// Throws [StateError] if no [FlashcardModel] has been injected,
/// [ArgumentError] for an invalid payload (no model call is made), and
/// [UnsupportedError] for an unknown action.
class FlashcardController extends AbstractController {
  /// Creates a [FlashcardController].
  FlashcardController();

  @override
  void operation(String action, [dynamic parameter]) {
    final model = getModel();
    if (model is! FlashcardModel) {
      throw StateError('FlashcardController: no FlashcardModel has been injected.');
    }

    switch (action) {
      case 'flip':
        model.flipCard();
      case 'rate':
        if (parameter is! Rating) {
          throw ArgumentError.value(
              parameter, 'parameter', 'Action "rate" requires a Rating payload.');
        }
        model.rateCurrentCard(parameter);
      case 'shuffle':
        model.shuffleCards();
      case 'load':
        if (parameter is! List<Flashcard>) {
          throw ArgumentError.value(
              parameter, 'parameter', 'Action "load" requires a List<Flashcard> payload.');
        }
        model.loadCards(parameter);
      default:
        throw UnsupportedError('FlashcardController: unknown action "$action".');
    }
  }
}
