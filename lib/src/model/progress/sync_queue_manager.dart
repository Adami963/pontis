import 'package:pontis/src/contract/domain_contract.dart';

import 'progress_sync_service.dart';

/// Manages offline-first queuing of progress synchronization mutations
/// (ruling P3).
class SyncQueueManager {
  /// Internal queue holding pending progress synchronization items.
  final List<SyncQueueItem> _pending = <SyncQueueItem>[];

  /// Backend boundary used to push queued items.
  final ProgressSyncService _service;

  /// Creates a [SyncQueueManager] that pushes through [_service].
  SyncQueueManager(this._service);

  /// Queues an offline [item] for synchronization.
  void enqueue(SyncQueueItem item) {
    _pending.add(item);
  }

  /// Pushes a snapshot of pending items through the sync service.
  ///
  /// Batch items are tracked by identity (S-H5). On success, batch items that
  /// are still pending are removed. On any failure, batch items that are still
  /// pending get `retryCount + 1` in place and the error is rethrown
  /// unchanged. Items discarded during the push are never resurrected, and
  /// items enqueued during the push stay pending unchanged. Concurrent
  /// [flushQueue] calls are unsupported (ruling M2; the caller,
  /// `UserProgressModel`, prevents them).
  ///
  /// Throws [SyncNetworkException] (or any error thrown by the service) if the
  /// push fails; failed items stay queued.
  Future<void> flushQueue() async {
    if (_pending.isEmpty) {
      return;
    }

    final List<SyncQueueItem> batch = List<SyncQueueItem>.unmodifiable(_pending);
    final Set<SyncQueueItem> inBatch = Set<SyncQueueItem>.identity()
      ..addAll(batch);

    try {
      await _service.pushRecords(batch);
    } on Object catch (_) {
      for (int i = 0; i < _pending.length; i++) {
        final SyncQueueItem old = _pending[i];
        if (!inBatch.contains(old)) {
          continue;
        }
        _pending[i] = SyncQueueItem(
          id: old.id,
          record: old.record,
          createdAt: old.createdAt,
          retryCount: old.retryCount + 1,
        );
      }
      rethrow;
    }

    _pending.removeWhere(inBatch.contains);
  }

  /// Removes every pending item whose record belongs to [userId] and returns
  /// how many were removed; the remaining items keep their order (S-H5).
  ///
  /// Throws [ArgumentError] if [userId] is blank.
  int discardUserItems(String userId) {
    if (userId.trim().isEmpty) {
      throw ArgumentError.value(userId, 'userId', 'Must not be blank.');
    }
    final int before = _pending.length;
    _pending.removeWhere(
      (SyncQueueItem item) => item.record.userId == userId,
    );
    return before - _pending.length;
  }

  /// Returns an unmodifiable snapshot of items awaiting synchronization.
  List<SyncQueueItem> getPendingItems() {
    return List<SyncQueueItem>.unmodifiable(_pending);
  }
}
