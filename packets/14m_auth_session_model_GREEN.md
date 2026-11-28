# PACKET 14M-GREEN: AuthSessionModel Implementation

### CRITICAL REQUIREMENTS ###
You are an expert Dart software engineer operating on Fedora Linux in a STRICT GREEN SESSION.
Strictly adhere to the policies in AGENTS.md.
You may read: this packet, test/unit/model/auth/auth_session_model_test.dart (FROZEN), lib/src/model/auth/, lib/src/contract/domain_contract.dart, packages/mvc_framework/.
You are STRICTLY FORBIDDEN from creating, editing, or deleting any file under test/.
You may modify ONLY lib/src/model/auth/auth_session_model.dart.
Do NOT modify auth_service.dart, account_deletion_service.dart, lib/src/contract/, lib/src/controller/, scripts/, or packages/.
Do NOT change any public signature of AuthSessionModel (adding `async` and private members is allowed).
Do NOT import package:flutter, dart:ui, dart:io, or any network package.
Do NOT run git add, git commit, or ./scripts/freeze_tests.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: Rulings implemented
A1-A5 and MA1-MA7 (see the frozen test file), plus MA3a: signOut is a no-op only when no session is stored; an expired stored session can still be signed out (clears local state).

## Step 2: Implement `lib/src/model/auth/auth_session_model.dart`
Replace the file with:
```dart
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'account_deletion_service.dart';
import 'auth_service.dart';

/// MVC Model managing user authentication state and active sessions.
///
/// Rulings A1-A5, MA1-MA7, MA3a: backend mutators are asynchronous, record
/// backend [Exception]s in [getLastError] instead of throwing, send two
/// events (busy, done) per operation, and are no-ops while busy.
class AuthSessionModel extends AbstractModel {
  /// Authentication service used to communicate with the identity backend.
  final AuthService _authService;

  /// Deletion service performing server-side account erasure.
  final AccountDeletionService _deletionService;

  /// Clock used to check session expiry (injected for deterministic tests).
  final DateTime Function() _clock;

  /// The currently authenticated user profile, or `null` if unauthenticated.
  User? _currentUser;

  /// Active authentication session, or `null` if unauthenticated.
  Session? _currentSession;

  /// `true` while a backend operation is in progress.
  bool _busy = false;

  /// `true` after a deletion request and before confirm/cancel.
  bool _pendingDeletion = false;

  /// Exception from the most recent failed operation, if any.
  Exception? _lastError;

  /// Creates an [AuthSessionModel] with the required [_authService] and
  /// [_deletionService], and an optional [clock] (defaults to [DateTime.now]).
  AuthSessionModel(this._authService, this._deletionService,
      {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  /// Registers and signs in a new account with [email] and [password].
  Future<void> signUp(String email, String password) async {
    if (_busy || isAuthenticated()) return;
    await _run('signUp', () async {
      final result = await _authService.signUp(email, password);
      _currentUser = result.user;
      _currentSession = result.session;
    });
  }

  /// Signs in with [email] and [password].
  Future<void> signIn(String email, String password) async {
    if (_busy || isAuthenticated()) return;
    await _run('signIn', () async {
      final result = await _authService.signIn(email, password);
      _currentUser = result.user;
      _currentSession = result.session;
    });
  }

  /// Signs out and clears local session state (even if the backend fails).
  Future<void> signOut() async {
    if (_busy || _currentSession == null) return;
    await _run('signOut', () async {
      try {
        await _authService.signOut();
      } finally {
        _clearLocal();
      }
    });
  }

  /// Requests a password recovery email for [email].
  Future<void> resetPassword(String email) async {
    if (_busy) return;
    await _run('resetPassword', () => _authService.resetPassword(email));
  }

  /// Marks account deletion as pending (shows the permanent-deletion warning).
  void requestAccountDeletion() {
    if (_busy || _pendingDeletion || !isAuthenticated()) return;
    _pendingDeletion = true;
    _notify('requestAccountDeletion');
  }

  /// Cancels a pending account deletion.
  void cancelAccountDeletion() {
    if (_busy || !_pendingDeletion) return;
    _pendingDeletion = false;
    _notify('cancelAccountDeletion');
  }

  /// Confirms a pending deletion: erases server-side, then signs out.
  Future<void> confirmAccountDeletion() async {
    final user = _currentUser;
    if (_busy || !_pendingDeletion || !isAuthenticated() || user == null) {
      return;
    }
    await _run('confirmAccountDeletion', () async {
      await _deletionService.eraseAccount(user.id);
      try {
        await _authService.signOut();
      } on Exception {
        // MA4: the account is already erased, so a failed backend sign-out
        // is not reported; local state is cleared below.
      } finally {
        _clearLocal();
      }
    });
  }

  /// Returns the currently authenticated [User], or `null` if unauthenticated.
  User? getCurrentUser() => _currentUser;

  /// Returns the active [Session], or `null` if unauthenticated.
  Session? getCurrentSession() => _currentSession;

  /// Returns `true` if a session exists and is valid at the injected clock time.
  bool isAuthenticated() {
    final session = _currentSession;
    return session != null && session.isValid(now: _clock());
  }

  /// Returns `true` while a backend operation is in progress.
  bool isBusy() => _busy;

  /// Returns `true` if account deletion has been requested but not confirmed.
  bool isPendingDeletion() => _pendingDeletion;

  /// Returns the exception from the most recent failed operation, or `null`.
  Exception? getLastError() => _lastError;

  /// Runs [body] as one busy operation named [action] (rulings A1, MA1, MA5).
  Future<void> _run(String action, Future<void> Function() body) async {
    _lastError = null;
    _busy = true;
    _notify(action);
    try {
      await body();
    } on Exception catch (error) {
      _lastError = error;
    } finally {
      _busy = false;
      _notify(action);
    }
  }

  /// Clears user, session and pending deletion.
  void _clearLocal() {
    _currentUser = null;
    _currentSession = null;
    _pendingDeletion = false;
  }

  /// Sends one [ModelEvent] whose source is this model.
  void _notify(String action) =>
      notifyChanged(ModelEvent(source: this, message: action));
}
```
If the analyzer reports an issue, fix it inside this file only, without changing behaviour or public signatures.

## Step 3: Verification
Run, in order:
```bash
flutter analyze
flutter test test/unit/model/auth/auth_session_model_test.dart
./scripts/run_verify.sh
```
Confirm:
1. `flutter analyze`: No issues found.
2. The model suite: `+33: All tests passed!`
3. run_verify.sh: [2/6] FROZEN TEST CHECK PASSED, [3/6] all 5 guards passed, [5/6] `+247: All tests passed!`, [6/6] ALL VERIFICATION GATES PASSED.
If a test fails, change ONLY the model file. Never edit a test.

### CRITICAL REQUIREMENTS ###
Do NOT touch test files. Do NOT modify any file other than lib/src/model/auth/auth_session_model.dart.
Do NOT run git add, git commit, or ./scripts/freeze_tests.sh.
Report: "GREEN MODEL COMPLETE: AuthSessionModel 33/33; run_verify 6/6 with 247 tests. Awaiting human review."
### CRITICAL REQUIREMENTS ###
