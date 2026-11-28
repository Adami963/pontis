/// DEMO ONLY: simulated progress sync backend for lib/main_progress_demo.dart.
///
/// This implementation is not persistent and is never used by tests.
/// It will be replaced by the Supabase-backed progress synchronization service.
library;

import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/progress/progress_sync_service.dart';

/// Demonstration [ProgressSyncService] that simulates offline failures on the
/// first configured number of pushes before succeeding.
class DemoProgressSyncService implements ProgressSyncService {
  int _remainingFailures;

  /// Creates a [DemoProgressSyncService] failing the first [failFirstPushes]
  /// calls to [pushRecords].
  DemoProgressSyncService({int failFirstPushes = 1})
      : _remainingFailures = failFirstPushes;

  @override
  Future<void> pushRecords(List<SyncQueueItem> items) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (_remainingFailures > 0) {
      _remainingFailures--;
      throw const SyncNetworkException(
        'demo-progress',
        'DEMO ONLY: simulated offline',
      );
    }
  }
}
