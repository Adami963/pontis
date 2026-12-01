import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/entrypoint/pontis_app_main.dart';
import 'package:pontis/src/model/auth/account_deletion_service.dart';
import 'package:pontis/src/model/auth/auth_service.dart';
import 'package:pontis/src/model/onboarding/onboarding_flow.dart';
import 'package:pontis/src/model/progress/progress_sync_service.dart';

DateTime _fixedClock() => DateTime.utc(2026, 6, 1);

class _RecordingAuthAndDeletionFake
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

void main() {
  group('composed app account purge', () {
    Future<({
      PontisAppWiring wiring,
      _RecordingAuthAndDeletionFake authFake,
    })> arrange(WidgetTester tester) async {
      final _RecordingAuthAndDeletionFake authFake =
          _RecordingAuthAndDeletionFake();
      final _SucceedingProgressSyncFake syncFake =
          _SucceedingProgressSyncFake();
      final PontisAppWiring wiring = PontisAppMain.build(
        PontisAppConfig(
          authDelay: Duration.zero,
          authService: authFake,
          progressSyncService: syncFake,
          speechLatency: Duration.zero,
          denyFirstMicStartAtPhraseIndex: null,
          clock: _fixedClock,
        ),
      );

      await tester.pumpWidget(wiring.app);
      await tester.pump();

      await wiring.authModel.signUp('purge@pontis.test', 'secret123');
      await tester.pump();

      wiring.onboardingModel.selectLanguage('es');
      final int lastStep = OnboardingFlow().stepCount - 1;
      for (int i = 0; i < lastStep; i++) {
        wiring.onboardingModel.nextStep();
      }
      wiring.onboardingModel.completeOnboarding();
      await tester.pump();

      expect(wiring.progressModel.getUserProgress()!.userId, equals('u1'));
      wiring.progressModel.recordClassProgress('c-es-1', 3);
      expect(wiring.progressModel.getPendingSyncCount(), equals(1));

      return (wiring: wiring, authFake: authFake);
    }

    testWidgets(
      'SRS-3.2.5.3-ADE-4: in the composed app a confirmed deletion signs the user out, shows the sign-in form and purges progress',
      (WidgetTester tester) async {
        final ({
          PontisAppWiring wiring,
          _RecordingAuthAndDeletionFake authFake,
        }) ctx = await arrange(tester);

        ctx.wiring.authModel.requestAccountDeletion();
        await ctx.wiring.authModel.confirmAccountDeletion();
        await tester.pump();

        expect(find.byKey(const Key('btn_sign_in')), findsOneWidget);
        expect(ctx.wiring.authModel.isAuthenticated(), isFalse);
        expect(ctx.authFake.erasedUserIds, equals(<String>['u1']));
        expect(ctx.wiring.progressModel.getUserProgress(), isNull);
        expect(ctx.wiring.progressModel.getPendingSyncCount(), equals(0));
      },
    );

    testWidgets(
      'CONTRACT-P7-H13: in the composed app signing out keeps cached progress, and a later confirmed deletion purges it',
      (WidgetTester tester) async {
        final ({
          PontisAppWiring wiring,
          _RecordingAuthAndDeletionFake authFake,
        }) ctx = await arrange(tester);

        await ctx.wiring.authModel.signOut();
        await tester.pump();

        expect(find.byKey(const Key('btn_sign_in')), findsOneWidget);
        expect(
          ctx.wiring.progressModel.getUserProgress()!.userId,
          equals('u1'),
        );
        expect(ctx.wiring.progressModel.getPendingSyncCount(), equals(1));

        await ctx.wiring.authModel.signIn('purge@pontis.test', 'secret123');
        await tester.pump();

        ctx.wiring.authModel.requestAccountDeletion();
        await ctx.wiring.authModel.confirmAccountDeletion();
        await tester.pump();

        expect(ctx.wiring.progressModel.getUserProgress(), isNull);
        expect(ctx.wiring.progressModel.getPendingSyncCount(), equals(0));
      },
    );
  });
}
