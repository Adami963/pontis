import 'dart:async';

import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/pronunciation/speech_evaluation_model.dart';

/// MVC Controller processing user interactions in speech evaluation exercises.
///
/// Implements the approved command routing rulings (CR1-CR7):
/// - CR1: Validates a bound [SpeechEvaluationModel] before dispatching any action.
/// - CR2: Routes `'load'` with a [PronunciationExercise] or non-empty
///   `List<PronunciationExercise>` to [SpeechEvaluationModel.loadExercise] or
///   [SpeechEvaluationModel.loadPhraseSet].
/// - CR3: Routes `'startRecording'`, `'stopRecording'`, `'next'`, and `'skip'`
///   to their corresponding model methods, ignoring any parameter.
/// - CR4/CR5: Fires asynchronous recording calls via [unawaited] without
///   try/catch or `.catchError`, letting synchronous model errors propagate.
/// - CR6: Never calls [SpeechEvaluationModel.evaluateSpeech] or accepts a
///   `'stopAndEvaluate'` alias.
/// - CR7: Rejects unknown actions with [UnsupportedError].
class SpeechEvaluationController extends AbstractController {
  /// Creates a [SpeechEvaluationController].
  SpeechEvaluationController();

  /// Dispatches [action] with optional [parameter] to the bound
  /// [SpeechEvaluationModel] per rulings CR1-CR7.
  ///
  /// Throws [StateError] if no [SpeechEvaluationModel] is bound (CR1).
  /// Throws [ArgumentError] if `'load'` receives an invalid or empty payload (CR2).
  /// Throws [UnsupportedError] for any unrecognized [action] (CR7).
  @override
  void operation(String action, [dynamic parameter]) {
    final model = getModel();
    if (model is! SpeechEvaluationModel) {
      throw StateError(
        'SpeechEvaluationController: a SpeechEvaluationModel must be bound before "$action".',
      );
    }

    switch (action) {
      case 'load':
        if (parameter is PronunciationExercise) {
          model.loadExercise(parameter);
        } else if (parameter is List<PronunciationExercise> &&
            parameter.isNotEmpty) {
          model.loadPhraseSet(parameter);
        } else {
          throw ArgumentError.value(
            parameter,
            'parameter',
            'Action "load" requires a PronunciationExercise or '
                'non-empty List<PronunciationExercise>.',
          );
        }
      case 'startRecording':
        unawaited(model.startRecording());
      case 'stopRecording':
        unawaited(model.stopRecording());
      case 'next':
        model.nextPhrase();
      case 'skip':
        model.skipPhrase();
      default:
        throw UnsupportedError('Unknown action: $action');
    }
  }
}
