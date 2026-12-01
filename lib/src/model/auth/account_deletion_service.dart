/// Server-side account erasure boundary (rulings A4, SRS-3.2.5.3-ADE-3).
///
/// Permanently erases the account's credentials, profile, progress data and
/// review schedules on the backend. The local in-memory purge is a separate
/// step performed by `AccountPurgeBridge` (SRS-3.2.5.3-ADE-4).
abstract interface class AccountDeletionService {
  /// Permanently erases all server-side data for [userId].
  Future<void> eraseAccount(String userId);
}
