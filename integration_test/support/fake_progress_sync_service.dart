import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/progress/progress_sync_service.dart';

/// Test fake for Phase 7 Scenario A (ruling S-A1).
class FakeProgressSyncService implements ProgressSyncService {
  final List<List<SyncQueueItem>> pushes = <List<SyncQueueItem>>[];

  int get pushCount => pushes.length;

  @override
  Future<void> pushRecords(List<SyncQueueItem> items) async {
    pushes.add(List<SyncQueueItem>.of(items));
  }
}
