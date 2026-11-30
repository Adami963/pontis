import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/progress/progress_sync_service.dart';

/// Test fake for Scenario B offline sync acceptance tests.
class FlakyProgressSyncService implements ProgressSyncService {
  int _remainingFailures;
  final List<List<SyncQueueItem>> _attempts = <List<SyncQueueItem>>[];
  final List<List<SyncQueueItem>> _successfulPushes =
      <List<SyncQueueItem>>[];

  /// Creates a test fake whose first [failFirstPushes] calls throw
  /// [SyncNetworkException].
  FlakyProgressSyncService({int failFirstPushes = 1})
      : _remainingFailures = failFirstPushes {
    if (failFirstPushes < 0) {
      throw ArgumentError.value(
        failFirstPushes,
        'failFirstPushes',
        'Must be non-negative',
      );
    }
  }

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

  @override
  Future<void> pushRecords(List<SyncQueueItem> items) async {
    final List<SyncQueueItem> copy = List<SyncQueueItem>.unmodifiable(items);
    _attempts.add(copy);
    if (_remainingFailures > 0) {
      _remainingFailures--;
      throw const SyncNetworkException('offline-fake', 'simulated offline');
    }
    _successfulPushes.add(copy);
  }
}
