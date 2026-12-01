# Packet 23 — ADE-4 account-deletion purge GREEN (Phase 7 Step 18)

Agent: agy. Phase: GREEN (lib/ only). Rulings: S-H3, S-H5, R7.
Goal: make the 19 frozen packet-22 tests pass without touching any test.
Requirement IDs are given here; do not grep the SRS for them.

## Hard rules
1. Edit exactly these 5 files and nothing else:
   - lib/src/model/progress/sync_queue_manager.dart
   - lib/src/model/progress/user_progress_model.dart
   - lib/src/controller/user_progress_controller.dart
   - lib/src/controller/account_purge_bridge.dart
   - lib/src/entrypoint/pontis_app_main.dart
2. Never create, edit, move or delete anything under test/, integration_test/,
   scripts/, packets/ or packages/, and never touch
   lib/src/contract/domain_contract.dart or test/.test_manifest.sha256.
3. Never run git commands that change state (add, commit, stash, checkout,
   restore, reset), freeze_tests.sh, verify_frozen.sh, run_verify.sh,
   run_acceptance.sh, dart format or dart fix. Do not reformat lines you do
   not change.
4. Do not change any public signature. Add no package and no import other than
   the one in Change 5.
5. No timers and no delayed futures. No flutter imports in lib/src/controller/
   or lib/src/model/.
6. Apply the code below exactly as written (same text, same indentation).

## Change 1 — lib/src/model/progress/sync_queue_manager.dart
Replace the whole file with exactly this content:

```dart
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
```

## Change 2 — lib/src/model/progress/user_progress_model.dart
Keep the doc comment above `purgeUserData` unchanged. Replace only the method
(signature line, the `throw UnimplementedError` line and its closing brace) so
it becomes exactly:

```dart
  void purgeUserData(String userId) {
    if (userId.trim().isEmpty) {
      throw ArgumentError.value(userId, 'userId', 'Must not be blank.');
    }
    bool changed = _syncQueueManager.discardUserItems(userId) > 0;
    if (userId == _userId) {
      _userId = null;
      _completedAt.clear();
      _history.clear();
      _passedModules.clear();
      _lastSyncError = null;
      changed = true;
    }
    if (changed) _emit('purgeUserData');
  }
```

Do not touch `_syncing`: an in-flight `syncPendingProgress` resets it in its
own `finally`. No other line in this file changes.

## Change 3 — lib/src/controller/user_progress_controller.dart
(a) In the class doc comment, replace the line
`/// 'sync' (fire-and-forget).` with exactly:

```dart
/// 'sync' (fire-and-forget), 'purge' (non-blank String userId; S-H5).
```

(b) Insert this case after the `'sync'` case (after the
`unawaited(model.syncPendingProgress());` line) and before `default:`:

```dart
      case 'purge':
        if (parameter is! String || parameter.trim().isEmpty) {
          throw ArgumentError.value(parameter, 'parameter',
              "Action 'purge' requires a non-blank String userId.");
        }
        model.purgeUserData(parameter);
```

No other line in this file changes.

## Change 4 — lib/src/controller/account_purge_bridge.dart
Replace the whole file with exactly this content:

```dart
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/controller/user_progress_controller.dart';
import 'package:pontis/src/model/auth/auth_session_model.dart';

/// Purges the deleted user's progress after a confirmed account deletion
/// (SRS-3.2.5.3-ADE-4; rulings S-H3, S-H5).
///
/// Observes [AuthSessionModel] via getters only and remembers the id of the
/// signed-in user. After a `'confirmAccountDeletion'` event that leaves the
/// model idle with no current user, dispatches the progress `'purge'` action
/// once with the remembered id. Sign-out, cancellation and a failed erase
/// never purge.
class AccountPurgeBridge implements ModelListener {
  /// Creates an [AccountPurgeBridge] listening to [authModel] and dispatching
  /// through [progressController].
  AccountPurgeBridge({
    required AuthSessionModel authModel,
    required UserProgressController progressController,
  })  : _authModel = authModel,
        _progressController = progressController,
        _rememberedUserId = _usableId(authModel.getCurrentUser()?.id) {
    _authModel.addModelListener(this);
  }

  final AuthSessionModel _authModel;
  final UserProgressController _progressController;

  /// Id of the most recently seen signed-in user; forgotten after a purge.
  String? _rememberedUserId;
  bool _disposed = false;

  static String? _usableId(String? id) =>
      (id == null || id.trim().isEmpty) ? null : id;

  @override
  void modelChanged(ModelEvent event) {
    if (_disposed) return;
    final String? currentId = _authModel.getCurrentUser()?.id;
    if (currentId != null) {
      _rememberedUserId = _usableId(currentId);
      return;
    }
    if (event.message != 'confirmAccountDeletion' || _authModel.isBusy()) {
      return;
    }
    final String? purgeId = _rememberedUserId;
    if (purgeId == null) return;
    _rememberedUserId = null;
    _progressController.operation('purge', purgeId);
  }

  /// Detaches from the auth model. Idempotent.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _authModel.removeModelListener(this);
  }
}
```

## Change 5 — lib/src/entrypoint/pontis_app_main.dart
(a) Insert this import directly after
`import 'package:pontis/src/contract/domain_contract.dart';` and before
`import 'package:pontis/src/controller/auth_session_controller.dart';`:

```dart
import 'package:pontis/src/controller/account_purge_bridge.dart';
```

(b) Directly after the statement
`final UserProgressController progressController = UserProgressController()`
`  ..setModel(progressModel);` and before `FlashcardProgressBridge(`, insert:

```dart
    // ADE-4 local purge after a confirmed account deletion (S-H3).
    AccountPurgeBridge(
      authModel: authModel,
      progressController: progressController,
    );
```

No other line in this file changes.

## Self-check (the only commands you may run)
1. `flutter analyze --no-pub lib/src/model/progress/sync_queue_manager.dart lib/src/model/progress/user_progress_model.dart lib/src/controller/user_progress_controller.dart lib/src/controller/account_purge_bridge.dart lib/src/entrypoint/pontis_app_main.dart`
   Expected: `No issues found!`
2. `flutter test --no-pub test/unit/model/progress/user_progress_purge_test.dart test/unit/controller/account_purge_bridge_test.dart test/widget/pontis_app_main_purge_test.dart`
   Expected: all 19 tests pass.

If anything fails, do not edit any test and do not change the code beyond this
packet: stop and report the failing test name and its full message.

## Report
List the 5 changed files with their line counts and paste both self-check
outputs. Do not stage or commit anything.
