import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/user_progress_controller.dart';
import 'package:pontis/src/model/progress/user_progress_model.dart';
import 'package:pontis/src/model/test/test_scoring_model.dart';

/// Records module test attempts (SRS-3.2.6.3-HCR-5; rulings MW1, GW1–GW4).
///
/// Observes [TestScoringModel] via getters only. Any [TestAttempt] already
/// present at construction is captured as seen and is never replayed (GW1).
/// When a new attempt appears and user progress is not loaded, the attempt is
/// marked seen and is not recorded or retried later (GW2).
class TestProgressBridge implements ModelListener {
  TestProgressBridge({
    required TestScoringModel testModel,
    required UserProgressController progressController,
    required UserProgressModel progressModel,
  })  : _testModel = testModel,
        _progressController = progressController,
        _progressModel = progressModel,
        _lastSeen = testModel.getLastAttempt() {
    _testModel.addModelListener(this);
  }

  final TestScoringModel _testModel;
  final UserProgressController _progressController;
  final UserProgressModel _progressModel;
  TestAttempt? _lastSeen;
  bool _disposed = false;

  @override
  void modelChanged(ModelEvent event) {
    if (_disposed) return;
    final TestAttempt? a = _testModel.getLastAttempt();
    if (a == null || identical(a, _lastSeen)) return;
    _lastSeen = a;
    if (_progressModel.getUserProgress() != null) {
      _progressController.operation('recordAttempt', a);
    }
  }

  /// Idempotent.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _testModel.removeModelListener(this);
  }
}
