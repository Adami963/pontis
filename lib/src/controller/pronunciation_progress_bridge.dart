import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/controller/user_progress_controller.dart';
import 'package:pontis/src/model/progress/user_progress_model.dart';
import 'package:pontis/src/model/pronunciation/speech_evaluation_model.dart';

/// Records pronunciation progress (SRS-3.2.6.3-HCR-3; rulings WR1, WR2).
///
/// Observes [SpeechEvaluationModel] via getters only. Whenever
/// [SpeechEvaluationModel.getCompletedCount] increases, the completed phrase's
/// text is added to a set of distinct completed phrases that persists across
/// phrase-set reloads. If the set grew and user progress is loaded, dispatches
/// `'recordClass'` with the cumulative distinct count.
class PronunciationProgressBridge implements ModelListener {
  PronunciationProgressBridge({
    required SpeechEvaluationModel speechModel,
    required UserProgressController progressController,
    required UserProgressModel progressModel,
    required String classId,
  })  : _speechModel = speechModel,
        _progressController = progressController,
        _progressModel = progressModel,
        _classId = classId,
        _prevCount = speechModel.getCompletedCount(),
        _lastPhrase = speechModel.getExercise()?.phrase {
    _speechModel.addModelListener(this);
  }

  final SpeechEvaluationModel _speechModel;
  final UserProgressController _progressController;
  final UserProgressModel _progressModel;
  final String _classId;
  final Set<String> _completedPhrases = <String>{};
  int _prevCount;
  String? _lastPhrase;
  bool _disposed = false;

  @override
  void modelChanged(ModelEvent event) {
    if (_disposed) return;
    final int count = _speechModel.getCompletedCount();
    if (count > _prevCount) {
      final String? phrase = event.message == 'skipPhrase'
          ? _lastPhrase
          : _speechModel.getExercise()?.phrase;
      if (phrase != null &&
          _completedPhrases.add(phrase) &&
          _progressModel.getUserProgress() != null) {
        _progressController.operation(
          'recordClass',
          (classId: _classId, completedItems: _completedPhrases.length),
        );
      }
    }
    _prevCount = count;
    _lastPhrase = _speechModel.getExercise()?.phrase;
  }

  /// Idempotent.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _speechModel.removeModelListener(this);
  }
}
