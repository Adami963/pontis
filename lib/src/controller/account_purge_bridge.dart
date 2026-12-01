import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/controller/user_progress_controller.dart';
import 'package:pontis/src/model/auth/auth_session_model.dart';

/// Purges the deleted user's progress after a confirmed account deletion
/// (SRS-3.2.5.3-ADE-4; rulings S-H3, S-H5).
///
/// Observes [AuthSessionModel] via getters only and remembers the id of the
/// signed-in user. After a `'confirmAccountDeletion'` event that leaves the
/// model idle with no current user, dispatches the progress `'purge'` action
/// once with the remembered id. Sign-out, cancellation and a failed erase
/// never purge.
class AccountPurgeBridge implements ModelListener {
  /// Creates an [AccountPurgeBridge] listening to [authModel] and dispatching
  /// through [progressController].
  AccountPurgeBridge({
    required AuthSessionModel authModel,
    required UserProgressController progressController,
  })  : _authModel = authModel,
        _progressController = progressController,
        _rememberedUserId = _usableId(authModel.getCurrentUser()?.id) {
    _authModel.addModelListener(this);
  }

  final AuthSessionModel _authModel;
  final UserProgressController _progressController;

  /// Id of the most recently seen signed-in user; forgotten after a purge.
  String? _rememberedUserId;
  bool _disposed = false;

  static String? _usableId(String? id) =>
      (id == null || id.trim().isEmpty) ? null : id;

  @override
  void modelChanged(ModelEvent event) {
    if (_disposed) return;
    final String? currentId = _authModel.getCurrentUser()?.id;
    if (currentId != null) {
      _rememberedUserId = _usableId(currentId);
      return;
    }
    if (event.message != 'confirmAccountDeletion' || _authModel.isBusy()) {
      return;
    }
    final String? purgeId = _rememberedUserId;
    if (purgeId == null) return;
    _rememberedUserId = null;
    _progressController.operation('purge', purgeId);
  }

  /// Detaches from the auth model. Idempotent.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _authModel.removeModelListener(this);
  }
}
