import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/auth_session_controller.dart';
import 'package:pontis/src/model/auth/account_deletion_service.dart';
import 'package:pontis/src/model/auth/auth_service.dart';
import 'package:pontis/src/model/auth/auth_session_model.dart';
import 'package:pontis/src/view/auth_session_view.dart';

class SpyAuthSessionController extends AuthSessionController {
  final List<String> actions = <String>[];

  @override
  void operation(String action, [dynamic parameter]) {
    actions.add(action);
    super.operation(action, parameter);
  }
}

class FakeAuthService implements AuthService {
  final List<String> calls = <String>[];
  Completer<void>? gate;
  Exception? nextError;

  Future<AuthResult> _authenticate(String method, String email) async {
    calls.add('$method:$email');
    if (gate != null) {
      await gate!.future;
    }
    final Exception? error = nextError;
    if (error != null) {
      nextError = null;
      throw error;
    }
    return (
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
  }

  @override
  Future<AuthResult> signIn(String email, String password) =>
      _authenticate('signIn', email);

  @override
  Future<AuthResult> signUp(String email, String password) =>
      _authenticate('signUp', email);

  @override
  Future<void> signOut() async {
    calls.add('signOut');
  }

  @override
  Future<void> resetPassword(String email) async {
    calls.add('resetPassword:$email');
  }
}

class FakeDeletionService implements AccountDeletionService {
  final List<String> erased = <String>[];

  @override
  Future<void> eraseAccount(String userId) async {
    erased.add(userId);
  }
}

Future<
    ({
      AuthSessionModel model,
      SpyAuthSessionController controller,
      FakeAuthService auth,
      FakeDeletionService deletion,
    })> _pumpView(WidgetTester tester) async {
  final FakeAuthService auth = FakeAuthService();
  final FakeDeletionService deletion = FakeDeletionService();
  final AuthSessionModel model = AuthSessionModel(
    auth,
    deletion,
    clock: () => DateTime.utc(2026, 1, 1, 9),
  );
  final SpyAuthSessionController controller = SpyAuthSessionController()
    ..setModel(model);

  await tester.pumpWidget(
    MaterialApp(
      home: AuthSessionView(controller: controller, model: model),
    ),
  );

  return (
    model: model,
    controller: controller,
    auth: auth,
    deletion: deletion,
  );
}

bool _enabled(WidgetTester tester, String key) {
  return tester.widget<ButtonStyleButton>(find.byKey(Key(key))).onPressed !=
      null;
}

Future<void> _signIn(WidgetTester tester) async {
  await tester.enterText(find.byKey(const Key('field_email')), 'ana@example.com');
  await tester.pump();
  await tester.enterText(find.byKey(const Key('field_password')), 'secret1');
  await tester.pump();
  await tester.tap(find.byKey(const Key('btn_sign_in')));
  await tester.pump();
}

void main() {
  testWidgets(
    'SRS-3.2.5.2-SR-1: shows signed-out form with action buttons disabled while fields are blank',
    (WidgetTester tester) async {
      await _pumpView(tester);

      expect(find.byKey(const Key('field_email')), findsOneWidget);
      expect(find.byKey(const Key('field_password')), findsOneWidget);
      expect(_enabled(tester, 'btn_sign_in'), isFalse);
      expect(_enabled(tester, 'btn_sign_up'), isFalse);
      expect(_enabled(tester, 'btn_forgot_password'), isFalse);
      expect(find.byKey(const Key('auth_error')), findsNothing);
      expect(find.byKey(const Key('auth_progress')), findsNothing);
    },
  );

  testWidgets(
    'SRS-3.2.5.3-ULS-1: valid credentials sign in and show signed-in email panel',
    (WidgetTester tester) async {
      final harness = await _pumpView(tester);

      await _signIn(tester);

      expect(harness.controller.actions, <String>['signIn']);
      expect(find.text('Signed in as ana@example.com'), findsOneWidget);
      expect(find.byKey(const Key('field_email')), findsNothing);
    },
  );

  testWidgets(
    'SRS-3.2.5.3-URA-1: create account dispatches signUp and shows signed-in panel',
    (WidgetTester tester) async {
      final harness = await _pumpView(tester);

      await tester.enterText(
        find.byKey(const Key('field_email')),
        'ana@example.com',
      );
      await tester.pump();
      await tester.enterText(
        find.byKey(const Key('field_password')),
        'secret1',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('btn_sign_up')));
      await tester.pump();

      expect(harness.controller.actions, <String>['signUp']);
      expect(find.text('Signed in as ana@example.com'), findsOneWidget);
    },
  );

  testWidgets(
    'SRS-3.2.5.3-ULS-1: shows progress indicator and disables inputs while backend is pending',
    (WidgetTester tester) async {
      final harness = await _pumpView(tester);
      final Completer<void> gate = Completer<void>();
      harness.auth.gate = gate;

      await tester.enterText(
        find.byKey(const Key('field_email')),
        'ana@example.com',
      );
      await tester.pump();
      await tester.enterText(
        find.byKey(const Key('field_password')),
        'secret1',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('btn_sign_in')));
      await tester.pump();

      expect(find.byKey(const Key('auth_progress')), findsOneWidget);
      expect(_enabled(tester, 'btn_sign_in'), isFalse);
      expect(
        tester.widget<TextField>(find.byKey(const Key('field_email'))).enabled,
        isFalse,
      );

      gate.complete();
      await tester.pump();

      expect(find.byKey(const Key('auth_progress')), findsNothing);
      expect(find.text('Signed in as ana@example.com'), findsOneWidget);
    },
  );

  testWidgets(
    'SRS-3.2.5.3-ULS-1: AuthenticationFailedException renders domain message on signed-out form',
    (WidgetTester tester) async {
      final harness = await _pumpView(tester);
      harness.auth.nextError =
          const AuthenticationFailedException('Invalid email or password.');

      await _signIn(tester);

      expect(
        tester.widget<Text>(find.byKey(const Key('auth_error'))).data,
        'Invalid email or password.',
      );
      expect(find.text('Invalid email or password.'), findsOneWidget);
      expect(find.byKey(const Key('field_email')), findsOneWidget);
    },
  );

  testWidgets(
    'SRS-3.2.5.3-ULS-1: non-domain Exception renders generic message without leaking raw error',
    (WidgetTester tester) async {
      final harness = await _pumpView(tester);
      harness.auth.nextError = Exception('boom');

      await _signIn(tester);

      expect(
        tester.widget<Text>(find.byKey(const Key('auth_error'))).data,
        'Something went wrong. Please try again.',
      );
      expect(
        find.text('Something went wrong. Please try again.'),
        findsOneWidget,
      );
      expect(find.textContaining('boom'), findsNothing);
    },
  );

  testWidgets(
    'SRS-3.2.5.3-PRR-1: email enables forgot password, dispatches resetPassword, and shows notice',
    (WidgetTester tester) async {
      final harness = await _pumpView(tester);

      await tester.enterText(
        find.byKey(const Key('field_email')),
        'ana@example.com',
      );
      await tester.pump();

      expect(_enabled(tester, 'btn_forgot_password'), isTrue);
      expect(_enabled(tester, 'btn_sign_in'), isFalse);

      await tester.tap(find.byKey(const Key('btn_forgot_password')));
      await tester.pump();

      expect(harness.controller.actions, <String>['resetPassword']);
      expect(harness.auth.calls, contains('resetPassword:ana@example.com'));
      expect(find.byKey(const Key('auth_reset_notice')), findsOneWidget);
    },
  );

  testWidgets(
    'SRS-3.2.5.3-UL-1: sign out dispatches signOut and returns to signed-out form',
    (WidgetTester tester) async {
      final harness = await _pumpView(tester);

      await _signIn(tester);
      harness.controller.actions.clear();

      await tester.tap(find.byKey(const Key('btn_sign_out')));
      await tester.pump();

      expect(harness.controller.actions, <String>['signOut']);
      expect(find.byKey(const Key('field_email')), findsOneWidget);
      expect(find.byKey(const Key('auth_signed_in_email')), findsNothing);
    },
  );

  testWidgets(
    'SRS-3.2.5.3-ADE-2: delete account shows permanent warning and cancel returns to signed-in panel',
    (WidgetTester tester) async {
      final harness = await _pumpView(tester);

      await _signIn(tester);
      harness.controller.actions.clear();

      await tester.tap(find.byKey(const Key('btn_delete_account')));
      await tester.pump();

      final Text warning = tester.widget<Text>(
        find.byKey(const Key('auth_delete_warning')),
      );
      expect(warning.data, contains('permanent and cannot be undone'));
      expect(find.byKey(const Key('btn_sign_out')), findsNothing);

      await tester.tap(find.byKey(const Key('btn_delete_cancel')));
      await tester.pump();

      expect(
        harness.controller.actions,
        <String>['requestDeletion', 'cancelDeletion'],
      );
      expect(find.byKey(const Key('auth_delete_warning')), findsNothing);
      expect(find.byKey(const Key('btn_sign_out')), findsOneWidget);
    },
  );

  testWidgets(
    'SRS-3.2.5.3-ADE-3: confirming deletion erases account and returns to signed-out form',
    (WidgetTester tester) async {
      final harness = await _pumpView(tester);

      await _signIn(tester);
      await tester.tap(find.byKey(const Key('btn_delete_account')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('btn_delete_confirm')));
      await tester.pump();

      expect(harness.controller.actions.last, 'confirmDeletion');
      expect(harness.deletion.erased, <String>['u1']);
      expect(find.byKey(const Key('field_email')), findsOneWidget);
    },
  );
}
