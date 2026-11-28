import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/controller/user_progress_controller.dart';
import 'package:pontis/src/model/fillinblank/fill_in_blank_model.dart';
import 'package:pontis/src/model/progress/user_progress_model.dart';

/// Records fill-in-the-blank progress (SRS-3.2.6.3-HCR-2; rulings FW1–FW3).
/// On each false→true transition of isEvaluated(), the current exercise id is
/// added to a set of distinct submitted ids. If the set grew and user progress
/// is loaded, dispatches 'recordClass' with the cumulative distinct count.
class FillInBlankProgressBridge implements ModelListener {
  FillInBlankProgressBridge({
    required FillInBlankModel fillInBlankModel,
    required UserProgressController progressController,
    required UserProgressModel progressModel,
    required String classId,
  })  : _fillInBlankModel = fillInBlankModel,
        _progressController = progressController,
        _progressModel = progressModel,
        _classId = classId,
        _wasEvaluated = fillInBlankModel.isEvaluated() {
    _fillInBlankModel.addModelListener(this);
  }

  final FillInBlankModel _fillInBlankModel;
  final UserProgressController _progressController;
  final UserProgressModel _progressModel;
  final String _classId;
  final Set<String> _submittedIds = <String>{};
  bool _wasEvaluated;
  bool _disposed = false;

  @override
  void modelChanged(ModelEvent event) {
    if (_disposed) return;
    final bool isEvaluated = _fillInBlankModel.isEvaluated();
    final bool justSubmitted = isEvaluated && !_wasEvaluated;
    _wasEvaluated = isEvaluated;
    if (!justSubmitted) return;
    final String? exerciseId = _fillInBlankModel.getExercise()?.id;
    if (exerciseId == null || !_submittedIds.add(exerciseId)) return;
    if (_progressModel.getUserProgress() == null) return; // FW3: id still counted
    _progressController.operation(
      'recordClass',
      (classId: _classId, completedItems: _submittedIds.length),
    );
  }

  /// Idempotent.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _fillInBlankModel.removeModelListener(this);
  }
}
