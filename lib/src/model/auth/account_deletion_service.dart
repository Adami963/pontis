/// Service managing user account and data deletion workflows (GDPR/App Store compliance).
class AccountDeletionService {
  /// Creates an [AccountDeletionService].
  AccountDeletionService();

  /// Initiates an account deletion request for [userId].
  void requestDeletion(String userId) {
    throw UnimplementedError('Pending implementation.');
  }

  /// Confirms and executes account deletion for [userId].
  void confirmDeletion(String userId) {
    throw UnimplementedError('Pending implementation.');
  }

  /// Purges all local and remote data associated with [userId].
  void deleteUserData(String userId) {
    throw UnimplementedError('Pending implementation.');
  }
}
