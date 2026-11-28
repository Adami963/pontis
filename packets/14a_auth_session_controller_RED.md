# PACKET 14A-RED: AuthSessionController Unit Tests

### CRITICAL REQUIREMENTS ###
You are an expert test engineer operating on Fedora Linux in a STRICT RED SESSION.
Strictly adhere to the policies in AGENTS.md.
You may read ONLY: this packet, lib/src/contract/domain_contract.dart, lib/src/model/auth/ (auth_service.dart, account_deletion_service.dart, auth_session_model.dart), packages/mvc_framework/, and test/unit/controller/flashcard_controller_test.dart (style reference only).
Do NOT read or modify any file under lib/src/controller/.
Do NOT modify any file under lib/, scripts/, packages/, or any existing file under test/.
Create exactly ONE file: test/unit/controller/auth_session_controller_test.dart.
Every test name MUST begin with its requirement ID (e.g. "REQ-CTRL-AUTH-01: ...").
Tests must compile and FAIL against the unimplemented controller stub (it throws UnimplementedError).
Do NOT run git add, git commit, ./scripts/freeze_tests.sh, or ./scripts/run_verify.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: Controller under test
- Import: `package:pontis/src/controller/auth_session_controller.dart`.
- API: `AuthSessionController()`, `setModel(model)`, `operation(String action, [dynamic parameter])` (returns void).
- Valid actions and the model call each must produce:

| Action | Payload | Model call |
|---|---|---|
| 'signUp' | record `({String email, String password})` | `signUp(email, password)` |
| 'signIn' | record `({String email, String password})` | `signIn(email, password)` |
| 'signOut' | none | `signOut()` |
| 'resetPassword' | `String` email | `resetPassword(email)` |
| 'requestDeletion' | none | `requestAccountDeletion()` |
| 'cancelDeletion' | none | `cancelAccountDeletion()` |
| 'confirmDeletion' | none | `confirmAccountDeletion()` |

- Payload validation is synchronous: invalid payloads throw `ArgumentError` from `operation` itself, before any model call.
- Async model calls are fired without awaiting: `operation` returns while the model's Future is still pending.
- Values are passed through unchanged (no trimming or lower-casing).

## Step 2: Requirements and trace table
| ID | Requirement | Traces to |
|---|---|---|
| REQ-CTRL-AUTH-01 | 'signUp' with valid credentials calls model.signUp(email, password) exactly once with identical values | SRS-3.2.5.3-URA-1, SRS-3.2.5.2-SR-2 |
| REQ-CTRL-AUTH-02 | 'signIn' with valid credentials calls model.signIn(email, password) exactly once with identical values | SRS-3.2.5.3-ULS-1, SRS-3.2.5.2-SR-2 |
| REQ-CTRL-AUTH-03 | 'signUp' and 'signIn' with an invalid credentials payload throw ArgumentError and make zero model calls | CONTRACT-CredentialsPayload |
| REQ-CTRL-AUTH-04 | 'signOut' calls model.signOut() exactly once | SRS-3.2.5.3-UL-1 |
| REQ-CTRL-AUTH-05 | 'resetPassword' with a String email calls model.resetPassword(email) exactly once | SRS-3.2.5.3-PRR-1 |
| REQ-CTRL-AUTH-06 | 'resetPassword' with an invalid payload throws ArgumentError and makes zero model calls | CONTRACT-ResetPayload |
| REQ-CTRL-AUTH-07 | 'requestDeletion' calls model.requestAccountDeletion() exactly once | SRS-3.2.5.3-ADE-1, SRS-3.2.5.3-ADE-2 |
| REQ-CTRL-AUTH-08 | 'cancelDeletion' calls model.cancelAccountDeletion() exactly once | SRS-3.2.5.3-ADE-2 |
| REQ-CTRL-AUTH-09 | 'confirmDeletion' calls model.confirmAccountDeletion() exactly once | SRS-3.2.5.3-ADE-3 |
| REQ-CTRL-AUTH-10 | async actions return normally while the model Future is still pending, with the call already recorded | CONTRACT-AsyncDispatch |
| REQ-CTRL-AUTH-11 | an unknown action throws UnsupportedError that is NOT an UnimplementedError, with zero model calls | CONTRACT-UnknownAction |
| REQ-CTRL-AUTH-12 | operation with no model injected, or with a model that is not an AuthSessionModel, throws StateError | CONTRACT-ModelRequired |

## Step 3: Test doubles (use exactly these, at the bottom of the test file)
```dart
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
```
Imports needed: `dart:async`, `package:flutter_test/flutter_test.dart`, `package:mvc_framework/mvc_framework.dart`, `package:pontis/src/model/auth/auth_service.dart`, `package:pontis/src/model/auth/account_deletion_service.dart`, `package:pontis/src/model/auth/auth_session_model.dart`, `package:pontis/src/controller/auth_session_controller.dart`. Add `package:pontis/src/contract/domain_contract.dart` only if the analyzer requires it.
If `AbstractModel` declares abstract members, implement them minimally in `_OtherModel` (read packages/mvc_framework/ to check).

## Step 4: Test cases (exactly 37)
Use `setUp` to create a fresh `RecordingAuthSessionModel` and an `AuthSessionController` with `setModel(model)`.
Valid credentials: `(email: 'learner@example.com', password: 'correct horse')`.
"Zero model calls" means `model.calls` is empty after the expectation.

1. REQ-CTRL-AUTH-01 (1 test): 'signUp' with valid credentials -> calls has exactly one entry: name 'signUp', args ['learner@example.com', 'correct horse'].
2. REQ-CTRL-AUTH-02 (1 test): same for 'signIn' -> name 'signIn', same args.
3. REQ-CTRL-AUTH-03 (16 tests): for EACH action in ['signUp', 'signIn'], one test per payload below; each expects `throwsA(isA<ArgumentError>())` and zero model calls. Put the payload label in the test name.
   - null
   - String 'learner@example.com'
   - positional record ('learner@example.com', 'correct horse')
   - record missing password (email: 'learner@example.com')
   - empty email (email: '', password: 'correct horse')
   - blank email (email: '   ', password: 'correct horse')
   - empty password (email: 'learner@example.com', password: '')
   - blank password (email: 'learner@example.com', password: '   ')
4. REQ-CTRL-AUTH-04 (1 test): 'signOut' -> exactly one entry, name 'signOut', args [].
5. REQ-CTRL-AUTH-05 (1 test): 'resetPassword' with 'learner@example.com' -> exactly one entry, name 'resetPassword', args ['learner@example.com'].
6. REQ-CTRL-AUTH-06 (5 tests): 'resetPassword' with each of: null, int 42, '' (empty), '   ' (blank), record (email: 'learner@example.com') -> `throwsA(isA<ArgumentError>())`, zero model calls.
7. REQ-CTRL-AUTH-07 (1 test): 'requestDeletion' -> exactly one entry, name 'requestAccountDeletion', args [].
8. REQ-CTRL-AUTH-08 (1 test): 'cancelDeletion' -> exactly one entry, name 'cancelAccountDeletion', args [].
9. REQ-CTRL-AUTH-09 (1 test): 'confirmDeletion' -> exactly one entry, name 'confirmAccountDeletion', args [].
10. REQ-CTRL-AUTH-10 (5 tests): set `model.hold = Completer<void>()` (never complete it); for each of 'signUp' (valid creds), 'signIn' (valid creds), 'signOut', 'resetPassword' ('learner@example.com'), 'confirmDeletion': `expect(() => controller.operation(...), returnsNormally)` and then exactly one entry recorded with the expected model method name.
11. REQ-CTRL-AUTH-11 (2 tests): actions 'deleteAccount' and '' -> `throwsA(allOf(isA<UnsupportedError>(), isNot(isA<UnimplementedError>())))`, zero model calls.
12. REQ-CTRL-AUTH-12 (2 tests): a fresh controller with NO model, operation('signOut') -> `throwsA(isA<StateError>())`; a fresh controller with `setModel(_OtherModel())`, operation('signOut') -> `throwsA(isA<StateError>())`.

## Step 5: Verification
Run:
```bash
flutter analyze test/unit/controller/auth_session_controller_test.dart
flutter test test/unit/controller/auth_session_controller_test.dart
```
Confirm: analyze reports no issues; the suite compiles and all 37 tests FAIL (summary line ends `+0 -37: Some tests failed.`), each because the controller stub throws UnimplementedError. If any test passes or the file fails to load/compile, fix the TEST FILE only and re-run.

### CRITICAL REQUIREMENTS ###
Do NOT modify lib/src/controller/auth_session_controller.dart or any other file under lib/.
Do NOT modify scripts/, packages/, or existing test files.
Do NOT run git add, git commit, ./scripts/freeze_tests.sh, or ./scripts/run_verify.sh.
Report: "RED CONTROLLER SUITE COMPLETE: 37 tests (REQ-CTRL-AUTH-01..12) verified failing. Awaiting human gate."
### CRITICAL REQUIREMENTS ###
