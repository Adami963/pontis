import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/data/demo/demo_pronunciation_set.dart';
import 'package:pontis/src/entrypoint/pontis_app_main.dart';
import 'package:pontis/src/model/auth/account_deletion_service.dart';
import 'package:pontis/src/model/auth/auth_service.dart';
import 'package:pontis/src/view/app_flow_shell.dart';

class _RecordingAuthAndDeletionFake
    implements AuthService, AccountDeletionService {
  final List<String> signInEmails = <String>[];
  final List<String> signUpEmails = <String>[];
  int signOutCalls = 0;
  final List<String> resetEmails = <String>[];
  final List<String> erasedUserIds = <String>[];

  AuthResult _result(String email) => (
        user: User(
          id: 'u1',
          email: email,
          displayName: email.split('@').first,
          createdAt: DateTime.utc(2026, 1, 1),
        ),
        session: Session(
          token: 'tok-1',
          expiresAt: DateTime.utc(2027, 1, 1),
        ),
      );

  @override
  Future<AuthResult> signIn(String email, String password) async {
    signInEmails.add(email);
    return _result(email);
  }

  @override
  Future<AuthResult> signUp(String email, String password) async {
    signUpEmails.add(email);
    return _result(email);
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
  }

  @override
  Future<void> resetPassword(String email) async {
    resetEmails.add(email);
  }

  @override
  Future<void> eraseAccount(String userId) async {
    erasedUserIds.add(userId);
  }
}

void main() {
  group('PontisAppMain composition root', () {
    testWidgets(
      'CONTRACT-P7-A1: build returns PontisAppWiring with MaterialApp titled Pontis and AppFlowShell',
      (WidgetTester tester) async {
        final PontisAppWiring wiring = PontisAppMain.build(
          const PontisAppConfig(authDelay: Duration.zero),
        );
        expect(wiring, isA<PontisAppWiring>());

        await tester.pumpWidget(wiring.app);
        await tester.pump();

        expect(find.byType(MaterialApp), findsOneWidget);
        final MaterialApp app = tester.widget<MaterialApp>(
          find.byType(MaterialApp),
        );
        expect(app.title, 'Pontis');
        expect(find.byType(AppFlowShell), findsOneWidget);
      },
    );

    testWidgets(
      'CONTRACT-P7-A2: default build starts signed out with zero pending syncs',
      (WidgetTester tester) async {
        final PontisAppWiring wiring = PontisAppMain.build();

        await tester.pumpWidget(wiring.app);
        await tester.pump();

        expect(wiring.authModel.getCurrentUser(), isNull);
        expect(wiring.progressModel.getPendingSyncCount(), 0);
      },
    );

    testWidgets(
      'CONTRACT-P7-A3: AppFlowShell holds identical model instances as wiring',
      (WidgetTester tester) async {
        final PontisAppWiring wiring = PontisAppMain.build(
          const PontisAppConfig(authDelay: Duration.zero),
        );

        await tester.pumpWidget(wiring.app);
        await tester.pump();

        final AppFlowShell shell = tester.widget<AppFlowShell>(
          find.byType(AppFlowShell),
        );
        expect(identical(shell.authModel, wiring.authModel), isTrue);
        expect(identical(shell.onboardingModel, wiring.onboardingModel), isTrue);
        expect(identical(shell.progressModel, wiring.progressModel), isTrue);
      },
    );

    test(
      'CONTRACT-P7-A4: two build calls create distinct model instances',
      () {
        final PontisAppWiring first = PontisAppMain.build();
        final PontisAppWiring second = PontisAppMain.build();

        expect(identical(first.authModel, second.authModel), isFalse);
        expect(identical(first.onboardingModel, second.onboardingModel), isFalse);
        expect(identical(first.flashcardModel, second.flashcardModel), isFalse);
        expect(
          identical(first.fillInBlankModel, second.fillInBlankModel),
          isFalse,
        );
        expect(identical(first.speechModel, second.speechModel), isFalse);
        expect(identical(first.testModel, second.testModel), isFalse);
        expect(identical(first.progressModel, second.progressModel), isFalse);
      },
    );

    test(
      'CONTRACT-P7-A5: negative denyFirstMicStartAtPhraseIndex throws ArgumentError',
      () {
        expect(
          () => PontisAppMain.build(
            const PontisAppConfig(denyFirstMicStartAtPhraseIndex: -1),
          ),
          throwsArgumentError,
        );
      },
    );

    test(
      'CONTRACT-P7-A6: out-of-range denyFirstMicStartAtPhraseIndex throws ArgumentError',
      () {
        expect(
          () => PontisAppMain.build(
            PontisAppConfig(
              denyFirstMicStartAtPhraseIndex: demoPronunciationSet().length,
            ),
          ),
          throwsArgumentError,
        );
      },
    );

    test(
      'CONTRACT-P7-A7: negative syncFailFirstPushes throws ArgumentError',
      () {
        expect(
          () => PontisAppMain.build(
            const PontisAppConfig(syncFailFirstPushes: -1),
          ),
          throwsArgumentError,
        );
      },
    );

    test(
      'CONTRACT-P7-A8: null denyFirstMicStartAtPhraseIndex and zero syncFailFirstPushes builds without throwing',
      () {
        final PontisAppWiring wiring = PontisAppMain.build(
          const PontisAppConfig(
            denyFirstMicStartAtPhraseIndex: null,
            syncFailFirstPushes: 0,
          ),
        );
        expect(wiring, isA<PontisAppWiring>());
      },
    );

    testWidgets(
      'CONTRACT-P7-A9: sign-in through UI delegates to injected AuthService fake',
      (WidgetTester tester) async {
        final _RecordingAuthAndDeletionFake fake =
            _RecordingAuthAndDeletionFake();
        final PontisAppWiring wiring = PontisAppMain.build(
          PontisAppConfig(
            authDelay: Duration.zero,
            authService: fake,
            deletionService: fake,
          ),
        );

        await tester.pumpWidget(wiring.app);
        await tester.pump();

        await tester.enterText(
          find.byKey(const Key('field_email')),
          'traveler@example.com',
        );
        await tester.enterText(
          find.byKey(const Key('field_password')),
          'secret123',
        );
        await tester.pump();

        await tester.tap(find.byKey(const Key('btn_sign_in')));
        await tester.pump();

        expect(fake.signInEmails, <String>['traveler@example.com']);
      },
    );
  });
}
