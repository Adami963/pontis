import 'package:flutter_test/flutter_test.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/account_purge_bridge.dart';
import 'package:pontis/src/controller/user_progress_controller.dart';
import 'package:pontis/src/model/auth/account_deletion_service.dart';
import 'package:pontis/src/model/auth/auth_service.dart';
import 'package:pontis/src/model/auth/auth_session_model.dart';
import 'package:pontis/src/model/progress/completion_rules_engine.dart';
import 'package:pontis/src/model/progress/curriculum_outline.dart';
import 'package:pontis/src/model/progress/progress_sync_service.dart';
import 'package:pontis/src/model/progress/sync_queue_manager.dart';
import 'package:pontis/src/model/progress/user_progress_model.dart';

DateTime _fixedClock() => DateTime.utc(2026, 6, 1);

const CurriculumOutline _unitOutline = CurriculumOutline(
  modules: <OutlineModule>[
    OutlineModule(
      id: 'm1',
      languageCode: 'es',
      title: 'Spanish 1',
      testId: 't1',
      lessons: <OutlineLesson>[
        OutlineLesson(
          id: 'l1',
          classes: <OutlineClass>[
            OutlineClass(id: 'c1', classType: 'flashcard', itemCount: 1),
            OutlineClass(id: 'c2', classType: 'flashcard', itemCount: 1),
          ],
        ),
      ],
    ),
  ],
);

class _SucceedingProgressSyncFake implements ProgressSyncService {
  final List<List<({String id, String userId})>> pushedBatches =
      <List<({String id, String userId})>>[];

  @override
  Future<void> pushRecords(List<SyncQueueItem> items) async {
    pushedBatches.add(
      items
          .map(
            (SyncQueueItem item) => (id: item.id, userId: item.record.userId),
          )
          .toList(),
    );
  }
}

class _SpyUserProgressModel extends UserProgressModel {
  _SpyUserProgressModel()
      : super(
          CompletionRulesEngine(),
          SyncQueueManager(_SucceedingProgressSyncFake()),
          _unitOutline,
          clock: _fixedClock,
        );

  final List<String> purgeCalls = <String>[];

  @override
  void purgeUserData(String userId) {
    purgeCalls.add(userId);
  }
}

class _FakeAuthAndDeletionService
    implements AuthService, AccountDeletionService {
  final List<String> erasedUserIds = <String>[];
  bool failErase = false;

  AuthResult _result(String email) => (
        user: User(
          id: 'u1',
          email: email,
          displayName: email.split('@').first,
          createdAt: _fixedClock(),
        ),
        session: Session(
          token: 'tok-1',
          expiresAt: DateTime.utc(2027, 1, 1),
        ),
      );

  @override
  Future<AuthResult> signUp(String email, String password) async =>
      _result(email);

  @override
  Future<AuthResult> signIn(String email, String password) async =>
      _result(email);

  @override
  Future<void> signOut() async {}

  @override
  Future<void> resetPassword(String email) async {}

  @override
  Future<void> eraseAccount(String userId) async {
    if (failErase) {
      throw Exception('erase failed');
    }
    erasedUserIds.add(userId);
  }
}

void main() {
  group('progress controller purge action', () {
    late _SpyUserProgressModel spyModel;
    late UserProgressController controller;

    setUp(() {
      spyModel = _SpyUserProgressModel();
      controller = UserProgressController()..setModel(spyModel);
    });

    test(
      "REQ-CTRL-PROG-11: action 'purge' with a userId calls model.purgeUserData(userId) once",
      () {
        controller.operation('purge', 'u1');

        expect(spyModel.purgeCalls, equals(<String>['u1']));
      },
    );

    test(
      "REQ-CTRL-PROG-12: action 'purge' without a non-blank String userId throws ArgumentError with zero model calls",
      () {
        expect(() => controller.operation('purge'), throwsArgumentError);
        expect(() => controller.operation('purge', 42), throwsArgumentError);
        expect(() => controller.operation('purge', ''), throwsArgumentError);
        expect(() => controller.operation('purge', '   '), throwsArgumentError);
        expect(spyModel.purgeCalls, isEmpty);
      },
    );
  });

  group('account purge bridge', () {
    late _FakeAuthAndDeletionService authFake;
    late AuthSessionModel auth;
    late UserProgressModel progress;
    late UserProgressController controller;
    AccountPurgeBridge? bridge;

    setUp(() {
      authFake = _FakeAuthAndDeletionService();
      auth = AuthSessionModel(authFake, authFake, clock: _fixedClock);
      progress = UserProgressModel(
        CompletionRulesEngine(),
        SyncQueueManager(_SucceedingProgressSyncFake()),
        _unitOutline,
        clock: _fixedClock,
      );
      controller = UserProgressController()..setModel(progress);
      bridge = AccountPurgeBridge(
        authModel: auth,
        progressController: controller,
      );
    });

    tearDown(() {
      bridge?.dispose();
    });

    Future<void> arrange() async {
      await auth.signUp('purge@pontis.test', 'secret123');
      controller.operation('load', 'u1');
      controller.operation('recordClass', (classId: 'c1', completedItems: 1));
      expect(progress.getPendingSyncCount(), equals(1));
      expect(progress.getUserProgress()!.userId, equals('u1'));
    }

    test(
      "SRS-3.2.5.3-ADE-4: a confirmed account deletion purges the deleted user's progress and pending sync items",
      () async {
        await arrange();

        auth.requestAccountDeletion();
        await auth.confirmAccountDeletion();

        expect(auth.isAuthenticated(), isFalse);
        expect(authFake.erasedUserIds, equals(<String>['u1']));
        expect(progress.getUserProgress(), isNull);
        expect(progress.getPendingSyncCount(), equals(0));
      },
    );

    test(
      'CONTRACT-P7-H10: signing out keeps the cached progress and pending sync items',
      () async {
        await arrange();

        await auth.signOut();

        expect(auth.isAuthenticated(), isFalse);
        expect(progress.getUserProgress()!.userId, equals('u1'));
        expect(progress.getPendingSyncCount(), equals(1));
      },
    );

    test(
      'CONTRACT-P7-H11: cancelling a deletion does not purge progress',
      () async {
        await arrange();

        auth.requestAccountDeletion();
        auth.cancelAccountDeletion();

        expect(auth.isPendingDeletion(), isFalse);
        expect(progress.getUserProgress()!.userId, equals('u1'));
        expect(progress.getPendingSyncCount(), equals(1));
      },
    );

    test(
      'CONTRACT-P7-H11: a failed server erase keeps the user signed in and does not purge progress',
      () async {
        authFake.failErase = true;
        await arrange();

        auth.requestAccountDeletion();
        await auth.confirmAccountDeletion();

        expect(auth.getLastError(), isNotNull);
        expect(auth.isAuthenticated(), isTrue);
        expect(progress.getUserProgress()!.userId, equals('u1'));
        expect(progress.getPendingSyncCount(), equals(1));
      },
    );

    test(
      'CONTRACT-P7-H12: after dispose a confirmed deletion no longer purges and dispose is idempotent',
      () async {
        await arrange();

        bridge!.dispose();
        expect(() => bridge!.dispose(), returnsNormally);

        auth.requestAccountDeletion();
        await auth.confirmAccountDeletion();

        expect(auth.isAuthenticated(), isFalse);
        expect(progress.getUserProgress()!.userId, equals('u1'));
        expect(progress.getPendingSyncCount(), equals(1));
      },
    );
  });
}
