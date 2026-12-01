import 'dart:async';

import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/progress/progress_sync_service.dart';

/// Test fake for Phase 7 Step 15 sync idempotency edge cases (ruling S-F4).
///
/// Every push stays open until the test calls [releaseNext] or [failNext].
/// Uses no timers. A second push while one is open throws [StateError].
class GatedProgressSyncService implements ProgressSyncService {
  final List<List<SyncQueueItem>> _attempts = <List<SyncQueueItem>>[];
  final List<List<SyncQueueItem>> _successfulPushes =
      <List<SyncQueueItem>>[];
  Completer<void>? _open;

  /// All push attempts recorded in chronological order.
  List<List<SyncQueueItem>> get attempts =>
      List<List<SyncQueueItem>>.unmodifiable(_attempts);

  /// All successful push batches recorded in chronological order.
  List<List<SyncQueueItem>> get successfulPushes =>
      List<List<SyncQueueItem>>.unmodifiable(_successfulPushes);

  /// Total number of push attempts made so far.
  int get attemptCount => _attempts.length;

  /// Total number of successful pushes made so far.
  int get successCount => _successfulPushes.length;

  /// Whether a push is currently held open.
  bool get hasOpenPush => _open != null;

  @override
  Future<void> pushRecords(List<SyncQueueItem> items) async {
    if (_open != null) {
      throw StateError('GatedProgressSyncService: concurrent push');
    }
    final List<SyncQueueItem> copy = List<SyncQueueItem>.unmodifiable(items);
    _attempts.add(copy);
    final Completer<void> gate = Completer<void>();
    _open = gate;
    await gate.future;
    _successfulPushes.add(copy);
  }

  /// Completes the open push successfully.
  void releaseNext() {
    _take().complete();
  }

  /// Fails the open push with a [SyncNetworkException].
  void failNext() {
    _take().completeError(
      const SyncNetworkException('gated-fake', 'simulated offline'),
    );
  }

  Completer<void> _take() {
    final Completer<void>? gate = _open;
    if (gate == null) {
      throw StateError('GatedProgressSyncService: no open push');
    }
    _open = null;
    return gate;
  }
}
