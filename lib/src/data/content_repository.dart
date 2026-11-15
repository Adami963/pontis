import 'package:pontis/src/contract/domain_contract.dart';
import 'supabase_client.dart';

/// Repository providing read access to curriculum content (languages, modules, lessons).
class ContentRepository {
  /// Supabase database client used to fetch content records.
  final SupabaseClient _client;

  /// Creates a [ContentRepository] backed by [_client].
  ContentRepository(this._client);

  /// Retrieves all supported target languages.
  List<Language> getLanguages() {
    _client;
    throw UnimplementedError('Pending implementation.');
  }

  /// Retrieves all modules belonging to [languageId].
  List<Module> getModules(String languageId) {
    _client;
    throw UnimplementedError('Pending implementation.');
  }

  /// Retrieves all lessons belonging to [moduleId].
  List<Lesson> getLessons(String moduleId) {
    _client;
    throw UnimplementedError('Pending implementation.');
  }
}
