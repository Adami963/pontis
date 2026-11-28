import 'package:pontis/src/contract/domain_contract.dart';

import 'progress_sync_service.dart';

/// Manages offline-first queuing of progress synchronization mutations
/// (ruling P3).
class SyncQueueManager {
  /// Internal queue holding pending progress synchronization items.
  final List<SyncQueueItem> _queue = <SyncQueueItem>[];

  /// Backend boundary used to push queued items.
  final ProgressSyncService _service;

  /// Creates a [SyncQueueManager] that pushes through [_service].
  SyncQueueManager(this._service);

  /// Queues an offline [item] for synchronization.
  void enqueue(SyncQueueItem item) {
    _queue;
    throw UnimplementedError('Pending implementation.');
  }

  /// Pushes a snapshot of the pending items through the sync service.
  ///
  /// Throws [SyncNetworkException] if the push fails; failed items stay queued.
  Future<void> flushQueue() {
    _queue;
    _service;
    throw UnimplementedError('Pending implementation.');
  }

  /// Returns an unmodifiable snapshot of items awaiting synchronization.
  List<SyncQueueItem> getPendingItems() {
    _queue;
    throw UnimplementedError('Pending implementation.');
  }
}
