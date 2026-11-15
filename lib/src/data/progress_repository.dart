import 'package:pontis/src/contract/domain_contract.dart';
import 'supabase_client.dart';

/// Repository managing persistence of user learning progress and card review history.
class ProgressRepository {
  /// Supabase database client used to persist and load progress records.
  final SupabaseClient _client;

  /// Creates a [ProgressRepository] backed by [_client].
  ProgressRepository(this._client);

  /// Saves a class completion record for [userId] and [classId].
  void saveCompletion(String userId, String classId) {
    _client;
    throw UnimplementedError('Pending implementation.');
  }

  /// Retrieves the current [UserProgress] for [userId].
  UserProgress getProgress(String userId) {
    _client;
    throw UnimplementedError('Pending implementation.');
  }

  /// Persists a flashcard [review] record.
  void saveReview(CardReview review) {
    _client;
    throw UnimplementedError('Pending implementation.');
  }
}
