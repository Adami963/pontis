import 'package:pontis/src/contract/domain_contract.dart';

/// Model-layer boundary for uploading queued progress records (ruling P2).
///
/// Implementations live outside the model layer (Supabase later; DEMO ONLY
/// in-memory for the app now; fakes in tests).
abstract interface class ProgressSyncService {
  /// Uploads [items] to the backend.
  ///
  /// Throws [SyncNetworkException] when the upload fails.
  Future<void> pushRecords(List<SyncQueueItem> items);
}
