/// Server-side account erasure boundary (rulings A4, SRS-3.2.5.3-ADE-3).
///
/// Permanently erases the account's credentials, profile, progress data and
/// review schedules on the backend. Local purge is deferred (SCT-1).
abstract interface class AccountDeletionService {
  /// Permanently erases all server-side data for [userId].
  Future<void> eraseAccount(String userId);
}
