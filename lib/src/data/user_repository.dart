import 'package:pontis/src/contract/domain_contract.dart';
import 'supabase_client.dart';

/// Repository managing user account data and onboarding preferences.
class UserRepository {
  /// Supabase database client used to persist and retrieve user data.
  final SupabaseClient _client;

  /// Creates a [UserRepository] backed by [_client].
  UserRepository(this._client);

  /// Retrieves the [User] profile identified by [id].
  User getUser(String id) {
    _client;
    throw UnimplementedError('Pending implementation.');
  }

  /// Persists learner [prefs].
  void savePreferences(UserPreferences prefs) {
    _client;
    throw UnimplementedError('Pending implementation.');
  }

  /// Deletes all user account records matching [id].
  void deleteUser(String id) {
    _client;
    throw UnimplementedError('Pending implementation.');
  }
}
