import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/controller/user_progress_controller.dart';
import 'package:pontis/src/model/flashcard/flashcard_model.dart';
import 'package:pontis/src/model/progress/user_progress_model.dart';

/// Controller-layer bridge linking [FlashcardModel] deck completion to
/// [UserProgressController] class recording (SRS 3.2.6.2 SR-1, 3.2.6.3 PCR-1;
/// ruling W3).
///
/// DEMO deck-to-class mapping is configured in the composition root
/// (`lib/src/entrypoint/pontis_app_main.dart`).
class FlashcardProgressBridge implements ModelListener {
  final FlashcardModel _flashcardModel;
  final UserProgressController _progressController;
  final UserProgressModel _progressModel;
  final String _classId;
  int _lastRemaining;
  int _deckSize;
  bool _disposed = false;

  /// Subscribes to [flashcardModel] and records [classId] completion through
  /// [progressController] when a non-empty deck transitions to zero remaining
  /// cards while [progressModel] has a loaded user.
  FlashcardProgressBridge({
    required FlashcardModel flashcardModel,
    required UserProgressController progressController,
    required UserProgressModel progressModel,
    required String classId,
  })  : _flashcardModel = flashcardModel,
        _progressController = progressController,
        _progressModel = progressModel,
        _classId = classId,
        _lastRemaining = flashcardModel.getRemainingCount(),
        _deckSize = flashcardModel.getRemainingCount() {
    _flashcardModel.addModelListener(this);
  }

  /// Unsubscribes this bridge from [FlashcardModel] notifications (idempotent).
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _flashcardModel.removeModelListener(this);
  }

  @override
  void modelChanged(ModelEvent event) {
    final int r = _flashcardModel.getRemainingCount();
    if (r > _lastRemaining) {
      _deckSize = r;
    }
    if (_lastRemaining > 0 &&
        r == 0 &&
        _deckSize > 0 &&
        _progressModel.getUserProgress() != null) {
      _progressController.operation(
        'recordClass',
        (classId: _classId, completedItems: _deckSize),
      );
    }
    _lastRemaining = r;
  }
}
