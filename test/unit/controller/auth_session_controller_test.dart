import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/controller/auth_session_controller.dart';
import 'package:pontis/src/model/auth/account_deletion_service.dart';
import 'package:pontis/src/model/auth/auth_service.dart';
import 'package:pontis/src/model/auth/auth_session_model.dart';

void main() {
  const ({String email, String password}) validCredentials = (
    email: 'learner@example.com',
    password: 'correct horse',
  );

  late RecordingAuthSessionModel model;
  late AuthSessionController controller;

  setUp(() {
    model = RecordingAuthSessionModel();
    controller = AuthSessionController()..setModel(model);
  });

  group('REQ-CTRL-AUTH-01', () {
    test(
        "REQ-CTRL-AUTH-01: action 'signUp' with valid credentials calls model.signUp once with identical values",
        () {
      controller.operation('signUp', validCredentials);

      expect(model.calls, hasLength(1));
      expect(model.calls.single.name, equals('signUp'));
      expect(
        model.calls.single.args,
        equals(<Object?>['learner@example.com', 'correct horse']),
      );
    });
  });

  group('REQ-CTRL-AUTH-02', () {
    test(
        "REQ-CTRL-AUTH-02: action 'signIn' with valid credentials calls model.signIn once with identical values",
        () {
      controller.operation('signIn', validCredentials);

      expect(model.calls, hasLength(1));
      expect(model.calls.single.name, equals('signIn'));
      expect(
        model.calls.single.args,
        equals(<Object?>['learner@example.com', 'correct horse']),
      );
    });
  });

  group('REQ-CTRL-AUTH-03', () {
    final List<(String, Object?)> invalidPayloads = <(String, Object?)>[
      ('null', null),
      ("String 'learner@example.com'", 'learner@example.com'),
      (
        "positional record ('learner@example.com', 'correct horse')",
        ('learner@example.com', 'correct horse'),
      ),
      (
        "record missing password (email: 'learner@example.com')",
        (email: 'learner@example.com'),
      ),
      (
        "empty email (email: '', password: 'correct horse')",
        (email: '', password: 'correct horse'),
      ),
      (
        "blank email (email: '   ', password: 'correct horse')",
        (email: '   ', password: 'correct horse'),
      ),
      (
        "empty password (email: 'learner@example.com', password: '')",
        (email: 'learner@example.com', password: ''),
      ),
      (
        "blank password (email: 'learner@example.com', password: '   ')",
        (email: 'learner@example.com', password: '   '),
      ),
    ];

    for (final String action in <String>['signUp', 'signIn']) {
      for (final (String label, Object? payload) in invalidPayloads) {
        test(
            "REQ-CTRL-AUTH-03: action '$action' with $label throws ArgumentError and makes zero model calls",
            () {
          expect(
            () => controller.operation(action, payload),
            throwsA(isA<ArgumentError>()),
          );
          expect(model.calls, isEmpty);
        });
      }
    }
  });

  group('REQ-CTRL-AUTH-04', () {
    test("REQ-CTRL-AUTH-04: action 'signOut' calls model.signOut() once", () {
      controller.operation('signOut');

      expect(model.calls, hasLength(1));
      expect(model.calls.single.name, equals('signOut'));
      expect(model.calls.single.args, isEmpty);
    });
  });

  group('REQ-CTRL-AUTH-05', () {
    test(
        "REQ-CTRL-AUTH-05: action 'resetPassword' with String email calls model.resetPassword once",
        () {
      controller.operation('resetPassword', 'learner@example.com');

      expect(model.calls, hasLength(1));
      expect(model.calls.single.name, equals('resetPassword'));
      expect(
        model.calls.single.args,
        equals(<Object?>['learner@example.com']),
      );
    });
  });

  group('REQ-CTRL-AUTH-06', () {
    final List<(String, Object?)> invalidResetPayloads = <(String, Object?)>[
      ('null', null),
      ('int 42', 42),
      ("empty String ''", ''),
      ("blank String '   '", '   '),
      ("record (email: 'learner@example.com')", (email: 'learner@example.com')),
    ];

    for (final (String label, Object? payload) in invalidResetPayloads) {
      test(
          "REQ-CTRL-AUTH-06: action 'resetPassword' with $label throws ArgumentError and makes zero model calls",
          () {
        expect(
          () => controller.operation('resetPassword', payload),
          throwsA(isA<ArgumentError>()),
        );
        expect(model.calls, isEmpty);
      });
    }
  });

  group('REQ-CTRL-AUTH-07', () {
    test(
        "REQ-CTRL-AUTH-07: action 'requestDeletion' calls model.requestAccountDeletion() once",
        () {
      controller.operation('requestDeletion');

      expect(model.calls, hasLength(1));
      expect(model.calls.single.name, equals('requestAccountDeletion'));
      expect(model.calls.single.args, isEmpty);
    });
  });

  group('REQ-CTRL-AUTH-08', () {
    test(
        "REQ-CTRL-AUTH-08: action 'cancelDeletion' calls model.cancelAccountDeletion() once",
        () {
      controller.operation('cancelDeletion');

      expect(model.calls, hasLength(1));
      expect(model.calls.single.name, equals('cancelAccountDeletion'));
      expect(model.calls.single.args, isEmpty);
    });
  });

  group('REQ-CTRL-AUTH-09', () {
    test(
        "REQ-CTRL-AUTH-09: action 'confirmDeletion' calls model.confirmAccountDeletion() once",
        () {
      controller.operation('confirmDeletion');

      expect(model.calls, hasLength(1));
      expect(model.calls.single.name, equals('confirmAccountDeletion'));
      expect(model.calls.single.args, isEmpty);
    });
  });

  group('REQ-CTRL-AUTH-10', () {
    final List<
        ({
          String action,
          String modelMethod,
          void Function(AuthSessionController) invoke,
        })> asyncDispatches = [
      (
        action: 'signUp',
        modelMethod: 'signUp',
        invoke: (AuthSessionController c) =>
            c.operation('signUp', validCredentials),
      ),
      (
        action: 'signIn',
        modelMethod: 'signIn',
        invoke: (AuthSessionController c) =>
            c.operation('signIn', validCredentials),
      ),
      (
        action: 'signOut',
        modelMethod: 'signOut',
        invoke: (AuthSessionController c) => c.operation('signOut'),
      ),
      (
        action: 'resetPassword',
        modelMethod: 'resetPassword',
        invoke: (AuthSessionController c) =>
            c.operation('resetPassword', 'learner@example.com'),
      ),
      (
        action: 'confirmDeletion',
        modelMethod: 'confirmAccountDeletion',
        invoke: (AuthSessionController c) => c.operation('confirmDeletion'),
      ),
    ];

    for (final entry in asyncDispatches) {
      test(
          "REQ-CTRL-AUTH-10: async action '${entry.action}' returns while model Future is pending with call recorded",
          () {
        model.hold = Completer<void>();

        expect(() => entry.invoke(controller), returnsNormally);
        expect(model.calls, hasLength(1));
        expect(model.calls.single.name, equals(entry.modelMethod));
      });
    }
  });

  group('REQ-CTRL-AUTH-11', () {
    for (final String action in <String>['deleteAccount', '']) {
      test(
          "REQ-CTRL-AUTH-11: unknown action '$action' throws UnsupportedError (not UnimplementedError) with zero model calls",
          () {
        expect(
          () => controller.operation(action),
          throwsA(
            allOf(
              isA<UnsupportedError>(),
              isNot(isA<UnimplementedError>()),
            ),
          ),
        );
        expect(model.calls, isEmpty);
      });
    }
  });

  group('REQ-CTRL-AUTH-12', () {
    test(
        "REQ-CTRL-AUTH-12: operation('signOut') with no model injected throws StateError",
        () {
      final AuthSessionController unattached = AuthSessionController();

      expect(
        () => unattached.operation('signOut'),
        throwsA(isA<StateError>()),
      );
    });

    test(
        "REQ-CTRL-AUTH-12: operation('signOut') with non-AuthSessionModel throws StateError",
        () {
      final AuthSessionController mismatched = AuthSessionController()
        ..setModel(_OtherModel());

      expect(
        () => mismatched.operation('signOut'),
        throwsA(isA<StateError>()),
      );
    });
  });
}

class _UnusedAuthService implements AuthService {
  @override
  Future<AuthResult> signUp(String email, String password) =>
      throw StateError('unused in controller tests');
  @override
  Future<AuthResult> signIn(String email, String password) =>
      throw StateError('unused in controller tests');
  @override
  Future<void> signOut() => throw StateError('unused in controller tests');
  @override
  Future<void> resetPassword(String email) =>
      throw StateError('unused in controller tests');
}

class _UnusedDeletionService implements AccountDeletionService {
  @override
  Future<void> eraseAccount(String userId) =>
      throw StateError('unused in controller tests');
}

/// Records mutator calls without calling super. These override signatures
/// are frozen with this file and must never change.
class RecordingAuthSessionModel extends AuthSessionModel {
  RecordingAuthSessionModel()
      : super(_UnusedAuthService(), _UnusedDeletionService());

  final List<({String name, List<Object?> args})> calls = [];

  /// When non-null, async mutators return this (never-completed) future.
  Completer<void>? hold;

  Future<void> _record(String name, List<Object?> args) {
    calls.add((name: name, args: args));
    return hold?.future ?? Future<void>.value();
  }

  @override
  Future<void> signUp(String email, String password) =>
      _record('signUp', [email, password]);
  @override
  Future<void> signIn(String email, String password) =>
      _record('signIn', [email, password]);
  @override
  Future<void> signOut() => _record('signOut', []);
  @override
  Future<void> resetPassword(String email) =>
      _record('resetPassword', [email]);
  @override
  void requestAccountDeletion() =>
      calls.add((name: 'requestAccountDeletion', args: []));
  @override
  void cancelAccountDeletion() =>
      calls.add((name: 'cancelAccountDeletion', args: []));
  @override
  Future<void> confirmAccountDeletion() =>
      _record('confirmAccountDeletion', []);
}

class _OtherModel extends AbstractModel {}
