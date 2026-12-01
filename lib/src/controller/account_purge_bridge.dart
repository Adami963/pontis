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
  }) {
    throw UnimplementedError('Pending implementation.');
  }

  @override
  void modelChanged(ModelEvent event) {
    throw UnimplementedError('Pending implementation.');
  }

  /// Detaches from the auth model. Idempotent.
  void dispose() {
    throw UnimplementedError('Pending implementation.');
  }
}
