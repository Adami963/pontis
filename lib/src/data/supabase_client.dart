/// Data access wrapper around the Supabase backend.
///
/// Named [PontisSupabaseClient] to avoid naming collisions with `package:supabase_flutter`.
class PontisSupabaseClient {
  /// Creates a [PontisSupabaseClient].
  PontisSupabaseClient();

  /// Queries [table] applying specified [filters].
  List<dynamic> query(String table, Map<String, dynamic> filters) {
    throw UnimplementedError('Pending implementation.');
  }

  /// Inserts [data] row into [table].
  void insert(String table, Map<String, dynamic> data) {
    throw UnimplementedError('Pending implementation.');
  }

  /// Updates record [id] in [table] with [data].
  void update(String table, String id, Map<String, dynamic> data) {
    throw UnimplementedError('Pending implementation.');
  }

  /// Deletes record [id] from [table].
  void delete(String table, String id) {
    throw UnimplementedError('Pending implementation.');
  }
}

/// Type alias aligning with the UML class diagram naming.
typedef SupabaseClient = PontisSupabaseClient;
