import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/auth/account_deletion_service.dart';
import 'package:pontis/src/model/auth/auth_service.dart';
import 'package:pontis/src/model/auth/auth_session_model.dart';

class FakeAuthService implements AuthService {
  FakeAuthService(this.log);

  final List<String> log;
  AuthResult? result;
  Object? signUpError, signInError, signOutError, resetError;
  Completer<void>? gate;

  Future<void> _wait() async {
    final g = gate;
    if (g != null) {
      await g.future;
    }
  }

  @override
  Future<AuthResult> signUp(String email, String password) async {
    log.add('signUp:$email:$password');
    await _wait();
    final e = signUpError;
    if (e != null) {
      throw e;
    }
    return result!;
  }

  @override
  Future<AuthResult> signIn(String email, String password) async {
    log.add('signIn:$email:$password');
    await _wait();
    final e = signInError;
    if (e != null) {
      throw e;
    }
    return result!;
  }

  @override
  Future<void> signOut() async {
    log.add('signOut');
    await _wait();
    final e = signOutError;
    if (e != null) {
      throw e;
    }
  }

  @override
  Future<void> resetPassword(String email) async {
    log.add('resetPassword:$email');
    await _wait();
    final e = resetError;
    if (e != null) {
      throw e;
    }
  }
}

class FakeDeletionService implements AccountDeletionService {
  FakeDeletionService(this.log);

  final List<String> log;
  Object? eraseError;

  @override
  Future<void> eraseAccount(String userId) async {
    log.add('eraseAccount:$userId');
    final e = eraseError;
    if (e != null) {
      throw e;
    }
  }
}

class SnapshotListener implements ModelListener {
  SnapshotListener(this.model);

  final AuthSessionModel model;
  final List<ModelEvent> events = <ModelEvent>[];
  final List<({bool busy, bool authenticated, bool pending, Exception? error})>
      snapshots =
      <({bool busy, bool authenticated, bool pending, Exception? error})>[];

  @override
  void modelChanged(ModelEvent event) {
    events.add(event);
    snapshots.add((
      busy: model.isBusy(),
      authenticated: model.isAuthenticated(),
      pending: model.isPendingDeletion(),
      error: model.getLastError(),
    ));
  }
}

void main() {
  final User user = User(
    id: 'u-1',
    email: 'learner@example.com',
    displayName: 'Learner',
    createdAt: DateTime.utc(2025, 12, 1),
  );
  final Session session = Session(
    token: 't-1',
    expiresAt: DateTime.utc(2026, 1, 1, 13),
  );
  const String email = 'learner@example.com';
  const String password = 'correct horse';

  late List<String> log;
  late DateTime now;
  late FakeAuthService auth;
  late FakeDeletionService deletion;
  late AuthSessionModel model;
  late SnapshotListener listener;

  setUp(() {
    log = <String>[];
    now = DateTime.utc(2026, 1, 1, 12);
    auth = FakeAuthService(log)..result = (user: user, session: session);
    deletion = FakeDeletionService(log);
    model = AuthSessionModel(auth, deletion, clock: () => now);
    listener = SnapshotListener(model);
    model.addModelListener(listener);
  });

  Future<void> signInOk() async {
    await model.signIn(email, password);
    log.clear();
    listener.events.clear();
    listener.snapshots.clear();
  }

  test(
    'CONTRACT-AuthInitialState: fresh model starts unauthenticated, idle, with no user, session, error, or pending deletion',
    () {
      expect(model.isAuthenticated(), isFalse);
      expect(model.getCurrentUser(), isNull);
      expect(model.getCurrentSession(), isNull);
      expect(model.isBusy(), isFalse);
      expect(model.getLastError(), isNull);
      expect(model.isPendingDeletion(), isFalse);
    },
  );

  test(
    'SRS-3.2.5.3-URA-1: signUp registers via AuthService and stores authenticated user and session',
    () async {
      await model.signUp(email, password);

      expect(log, equals(<String>['signUp:learner@example.com:correct horse']));
      expect(model.getCurrentUser(), same(user));
      expect(model.getCurrentSession(), same(session));
      expect(model.isAuthenticated(), isTrue);
      expect(model.getLastError(), isNull);
      expect(model.isBusy(), isFalse);
    },
  );

  test(
    'SRS-3.2.5.3-ULS-1: signIn authenticates via AuthService and stores user and session',
    () async {
      await model.signIn(email, password);

      expect(log, equals(<String>['signIn:learner@example.com:correct horse']));
      expect(model.getCurrentUser(), same(user));
      expect(model.getCurrentSession(), same(session));
      expect(model.isAuthenticated(), isTrue);
      expect(model.getLastError(), isNull);
      expect(model.isBusy(), isFalse);
    },
  );

  test(
    'CONTRACT-AsyncBusySequence: signIn emits two events with source model and message signIn reflecting busy transition',
    () async {
      await model.signIn(email, password);

      expect(listener.events, hasLength(2));
      expect(listener.events[0].source, same(model));
      expect(listener.events[1].source, same(model));
      expect(
        listener.events.map((ModelEvent e) => e.message).toList(),
        equals(<String>['signIn', 'signIn']),
      );
      expect(listener.snapshots[0].busy, isTrue);
      expect(listener.snapshots[0].authenticated, isFalse);
      expect(listener.snapshots[1].busy, isFalse);
      expect(listener.snapshots[1].authenticated, isTrue);
    },
  );

  test(
    'CONTRACT-AsyncBusySequence: signUp emits two events with source model and message signUp reflecting busy transition',
    () async {
      await model.signUp(email, password);

      expect(listener.events, hasLength(2));
      expect(listener.events[0].source, same(model));
      expect(listener.events[1].source, same(model));
      expect(
        listener.events.map((ModelEvent e) => e.message).toList(),
        equals(<String>['signUp', 'signUp']),
      );
      expect(listener.snapshots[0].busy, isTrue);
      expect(listener.snapshots[0].authenticated, isFalse);
      expect(listener.snapshots[1].busy, isFalse);
      expect(listener.snapshots[1].authenticated, isTrue);
    },
  );

  test(
    'CONTRACT-AsyncBusySequence: signIn stays busy with one event until backend future completes',
    () async {
      auth.gate = Completer<void>();

      final Future<void> f = model.signIn(email, password);

      expect(model.isBusy(), isTrue);
      expect(model.isAuthenticated(), isFalse);
      expect(listener.events, hasLength(1));

      auth.gate!.complete();
      await f;

      expect(model.isBusy(), isFalse);
      expect(model.isAuthenticated(), isTrue);
      expect(listener.events, hasLength(2));
    },
  );

  test(
    'CONTRACT-ErrorRecorded: signIn records AuthenticationFailedException in getLastError and completes normally',
    () async {
      const AuthenticationFailedException err =
          AuthenticationFailedException('bad credentials');
      auth.signInError = err;

      await expectLater(model.signIn(email, password), completes);

      expect(model.getLastError(), same(err));
      expect(model.isAuthenticated(), isFalse);
      expect(model.getCurrentUser(), isNull);
      expect(model.getCurrentSession(), isNull);
      expect(model.isBusy(), isFalse);
      expect(listener.events, hasLength(2));
      expect(listener.snapshots[1].error, same(err));
    },
  );

  test(
    'CONTRACT-ErrorRecorded: signUp records AuthenticationFailedException in getLastError and completes normally',
    () async {
      const AuthenticationFailedException err =
          AuthenticationFailedException('email taken');
      auth.signUpError = err;

      await expectLater(model.signUp(email, password), completes);

      expect(model.getLastError(), same(err));
      expect(model.isAuthenticated(), isFalse);
      expect(model.getCurrentUser(), isNull);
      expect(model.getCurrentSession(), isNull);
      expect(model.isBusy(), isFalse);
      expect(listener.events, hasLength(2));
      expect(listener.snapshots[1].error, same(err));
    },
  );

  test(
    'CONTRACT-ErrorRecorded: subsequent signIn clears previous error before starting',
    () async {
      const AuthenticationFailedException err =
          AuthenticationFailedException('bad credentials');
      auth.signInError = err;
      await model.signIn(email, password);

      auth.signInError = null;
      listener.events.clear();
      listener.snapshots.clear();
      await model.signIn(email, password);

      expect(listener.snapshots[0].error, isNull);
      expect(model.getLastError(), isNull);
      expect(model.isAuthenticated(), isTrue);
    },
  );

  test(
    'CONTRACT-ErrorPropagates: backend non-Exception Error propagates while clearing busy and emitting second event',
    () async {
      auth.signInError = StateError('backend bug');

      await expectLater(
        model.signIn(email, password),
        throwsA(isA<StateError>()),
      );

      expect(model.isBusy(), isFalse);
      expect(model.getLastError(), isNull);
      expect(model.isAuthenticated(), isFalse);
      expect(listener.events, hasLength(2));
    },
  );

  test(
    'CONTRACT-BusyGuard: concurrent signIn while busy is a no-op with no extra backend call or event',
    () async {
      auth.gate = Completer<void>();

      final Future<void> f1 = model.signIn(email, password);
      final Future<void> f2 = model.signIn(email, password);
      await f2;

      expect(log, equals(<String>['signIn:$email:$password']));
      expect(listener.events, hasLength(1));

      auth.gate!.complete();
      await f1;

      expect(listener.events, hasLength(2));
      expect(model.isAuthenticated(), isTrue);
    },
  );

  test(
    'CONTRACT-BusyGuard: signOut and requestAccountDeletion are no-ops while resetPassword is busy',
    () async {
      await signInOk();
      auth.gate = Completer<void>();

      final Future<void> f = model.resetPassword(email);
      await model.signOut();
      model.requestAccountDeletion();

      expect(log, equals(<String>['resetPassword:learner@example.com']));
      expect(model.isPendingDeletion(), isFalse);
      expect(model.isAuthenticated(), isTrue);
      expect(listener.events, hasLength(1));

      auth.gate!.complete();
      await f;

      expect(listener.events, hasLength(2));
    },
  );

  test(
    'CONTRACT-AlreadySignedIn: signIn and signUp are no-ops while authenticated',
    () async {
      await signInOk();
      auth.result = (
        user: User(
          id: 'u-2',
          email: 'other@example.com',
          displayName: 'Other',
          createdAt: DateTime.utc(2025, 12, 2),
        ),
        session: Session(
          token: 't-2',
          expiresAt: DateTime.utc(2026, 1, 1, 14),
        ),
      );

      await model.signIn(email, password);
      await model.signUp(email, password);

      expect(log, isEmpty);
      expect(listener.events, isEmpty);
      expect(model.getCurrentUser(), same(user));
      expect(model.getCurrentSession(), same(session));
    },
  );

  test(
    'CONTRACT-SessionExpiry: isAuthenticated becomes false at session.expiresAt while user and session remain accessible',
    () async {
      await signInOk();

      now = session.expiresAt;

      expect(model.isAuthenticated(), isFalse);
      expect(model.getCurrentSession(), same(session));
      expect(model.getCurrentUser(), same(user));
    },
  );

  test(
    'CONTRACT-SessionExpiry: isAuthenticated remains true one second before session.expiresAt',
    () async {
      await signInOk();

      now = session.expiresAt.subtract(const Duration(seconds: 1));

      expect(model.isAuthenticated(), isTrue);
    },
  );

  test(
    'CONTRACT-SessionExpiry: requestAccountDeletion is a no-op once session has expired',
    () async {
      await signInOk();
      now = session.expiresAt;

      model.requestAccountDeletion();

      expect(model.isPendingDeletion(), isFalse);
      expect(listener.events, isEmpty);
    },
  );

  test(
    'SRS-3.2.5.3-UL-1: signOut calls backend and clears user, session, and authentication state',
    () async {
      await signInOk();

      await model.signOut();

      expect(log, equals(<String>['signOut']));
      expect(model.getCurrentUser(), isNull);
      expect(model.getCurrentSession(), isNull);
      expect(model.isAuthenticated(), isFalse);
      expect(model.getLastError(), isNull);
      expect(listener.events, hasLength(2));
      expect(
        listener.events.map((ModelEvent e) => e.message).toList(),
        equals(<String>['signOut', 'signOut']),
      );
      expect(listener.snapshots[0].busy, isTrue);
    },
  );

  test(
    'SRS-3.2.5.3-UL-1: signOut clears pending account deletion flag',
    () async {
      await signInOk();
      model.requestAccountDeletion();

      await model.signOut();

      expect(model.isPendingDeletion(), isFalse);
      expect(model.isAuthenticated(), isFalse);
    },
  );

  test(
    'CONTRACT-SignOutAlwaysClears: signOut clears local state even when backend signOut throws Exception',
    () async {
      await signInOk();
      const AuthenticationFailedException err =
          AuthenticationFailedException('network');
      auth.signOutError = err;

      await expectLater(model.signOut(), completes);

      expect(model.getCurrentUser(), isNull);
      expect(model.getCurrentSession(), isNull);
      expect(model.isAuthenticated(), isFalse);
      expect(model.getLastError(), same(err));
    },
  );

  test(
    'CONTRACT-SignOutWhenSignedOut: signOut while unauthenticated is a no-op',
    () async {
      await model.signOut();

      expect(log, isEmpty);
      expect(listener.events, isEmpty);
    },
  );

  test(
    'SRS-3.2.5.3-PRR-1: resetPassword works while signed out and emits two resetPassword events',
    () async {
      await model.resetPassword(email);

      expect(log, equals(<String>['resetPassword:learner@example.com']));
      expect(listener.events, hasLength(2));
      expect(
        listener.events.map((ModelEvent e) => e.message).toList(),
        equals(<String>['resetPassword', 'resetPassword']),
      );
      expect(model.isAuthenticated(), isFalse);
      expect(model.getLastError(), isNull);
    },
  );

  test(
    'SRS-3.2.5.3-PRR-1: resetPassword works while authenticated and preserves current session',
    () async {
      await signInOk();

      await model.resetPassword(email);

      expect(model.isAuthenticated(), isTrue);
      expect(model.getCurrentSession(), same(session));
    },
  );

  test(
    'SRS-3.2.5.3-PRR-1: resetPassword records Exception in getLastError and emits two events',
    () async {
      const AuthenticationFailedException err =
          AuthenticationFailedException('unknown email');
      auth.resetError = err;

      await expectLater(model.resetPassword(email), completes);

      expect(model.getLastError(), same(err));
      expect(listener.events, hasLength(2));
    },
  );

  test(
    'SRS-3.2.5.3-ADE-2: requestAccountDeletion sets pending deletion flag and emits one event without backend call',
    () async {
      await signInOk();

      model.requestAccountDeletion();

      expect(model.isPendingDeletion(), isTrue);
      expect(listener.events, hasLength(1));
      expect(listener.events.single.message, equals('requestAccountDeletion'));
      expect(log, isEmpty);
    },
  );

  test(
    'SRS-3.2.5.3-ADE-2: cancelAccountDeletion clears pending deletion flag and emits one event without backend call',
    () async {
      await signInOk();
      model.requestAccountDeletion();
      listener.events.clear();

      model.cancelAccountDeletion();

      expect(model.isPendingDeletion(), isFalse);
      expect(listener.events, hasLength(1));
      expect(listener.events.single.message, equals('cancelAccountDeletion'));
      expect(model.isAuthenticated(), isTrue);
      expect(log, isEmpty);
    },
  );

  test(
    'CONTRACT-DeletionFlagNoop: requestAccountDeletion while unauthenticated is a no-op',
    () {
      model.requestAccountDeletion();

      expect(model.isPendingDeletion(), isFalse);
      expect(listener.events, isEmpty);
    },
  );

  test(
    'CONTRACT-DeletionFlagNoop: requestAccountDeletion when already pending is a no-op',
    () async {
      await signInOk();
      model.requestAccountDeletion();
      listener.events.clear();

      model.requestAccountDeletion();

      expect(model.isPendingDeletion(), isTrue);
      expect(listener.events, isEmpty);
    },
  );

  test(
    'CONTRACT-DeletionFlagNoop: cancelAccountDeletion when not pending is a no-op',
    () async {
      await signInOk();

      model.cancelAccountDeletion();

      expect(model.isPendingDeletion(), isFalse);
      expect(listener.events, isEmpty);
    },
  );

  test(
    'SRS-3.2.5.3-ADE-3: confirmAccountDeletion erases server account then signs out and clears local state',
    () async {
      await signInOk();
      model.requestAccountDeletion();
      listener.events.clear();
      listener.snapshots.clear();

      await model.confirmAccountDeletion();

      expect(log, equals(<String>['eraseAccount:u-1', 'signOut']));
      expect(model.getCurrentUser(), isNull);
      expect(model.getCurrentSession(), isNull);
      expect(model.isAuthenticated(), isFalse);
      expect(model.isPendingDeletion(), isFalse);
      expect(model.getLastError(), isNull);
      expect(listener.events, hasLength(2));
      expect(
        listener.events.map((ModelEvent e) => e.message).toList(),
        equals(<String>['confirmAccountDeletion', 'confirmAccountDeletion']),
      );
    },
  );

  test(
    'CONTRACT-ConfirmRequiresPending: confirmAccountDeletion without pending deletion is a no-op',
    () async {
      await signInOk();

      await model.confirmAccountDeletion();

      expect(log, isEmpty);
      expect(listener.events, isEmpty);
      expect(model.isAuthenticated(), isTrue);
    },
  );

  test(
    'CONTRACT-ConfirmRequiresPending: confirmAccountDeletion after session expiry is a no-op',
    () async {
      await signInOk();
      model.requestAccountDeletion();
      listener.events.clear();
      now = session.expiresAt;

      await model.confirmAccountDeletion();

      expect(log, isEmpty);
      expect(listener.events, isEmpty);
      expect(model.isPendingDeletion(), isTrue);
    },
  );

  test(
    'CONTRACT-EraseFailure: eraseAccount failure aborts signOut, preserves session and pending flag, and records error',
    () async {
      await signInOk();
      model.requestAccountDeletion();
      const AuthenticationFailedException err =
          AuthenticationFailedException('server');
      deletion.eraseError = err;

      await expectLater(model.confirmAccountDeletion(), completes);

      expect(log, equals(<String>['eraseAccount:u-1']));
      expect(model.isAuthenticated(), isTrue);
      expect(model.getCurrentUser(), same(user));
      expect(model.isPendingDeletion(), isTrue);
      expect(model.getLastError(), same(err));
    },
  );

  test(
    'CONTRACT-SignOutAfterErase: signOut failure after eraseAccount still clears local state and leaves lastError null',
    () async {
      await signInOk();
      model.requestAccountDeletion();
      auth.signOutError =
          const AuthenticationFailedException('session already gone');

      await expectLater(model.confirmAccountDeletion(), completes);

      expect(log, equals(<String>['eraseAccount:u-1', 'signOut']));
      expect(model.getCurrentUser(), isNull);
      expect(model.getCurrentSession(), isNull);
      expect(model.isPendingDeletion(), isFalse);
      expect(model.getLastError(), isNull);
    },
  );
}
