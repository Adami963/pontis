# PACKET 14B-GREEN: AuthSessionController Implementation

### CRITICAL REQUIREMENTS ###
You are an expert Dart software engineer operating on Fedora Linux in a STRICT GREEN SESSION.
Strictly adhere to the policies in AGENTS.md.
You may read: this packet, test/unit/controller/auth_session_controller_test.dart (FROZEN), lib/src/model/auth/ (read-only), lib/src/contract/domain_contract.dart, packages/mvc_framework/.
You are STRICTLY FORBIDDEN from creating, editing, or deleting any file under test/.
You may modify ONLY lib/src/controller/auth_session_controller.dart.
Do NOT modify lib/src/model/, lib/src/contract/, scripts/, or packages/. Do NOT change any model API.
Do NOT import package:flutter (any) or dart:ui in the controller.
Do NOT run git add, git commit, or ./scripts/freeze_tests.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: Behaviour to implement (rulings A1, A3, A4)
| Action | Payload | Model call | Dispatch |
|---|---|---|---|
| 'signUp' | `({String email, String password})`, both non-blank | `signUp(email, password)` | `unawaited` |
| 'signIn' | same | `signIn(email, password)` | `unawaited` |
| 'signOut' | none | `signOut()` | `unawaited` |
| 'resetPassword' | non-blank `String` | `resetPassword(email)` | `unawaited` |
| 'requestDeletion' | none | `requestAccountDeletion()` | sync |
| 'cancelDeletion' | none | `cancelAccountDeletion()` | sync |
| 'confirmDeletion' | none | `confirmAccountDeletion()` | `unawaited` |

Rules:
1. Model check first: if `getModel()` is not an `AuthSessionModel` (including null) throw `StateError`.
2. Payload checks throw `ArgumentError` synchronously, before any model call. Values are passed through unchanged (no trimming).
3. Unknown actions throw `UnsupportedError` (never `UnimplementedError`), with real string interpolation of the action name.
4. `operation` stays a synchronous `void` method (NOT `async`).

## Step 2: Implement `lib/src/controller/auth_session_controller.dart`
Replace the file with:
```dart
import 'dart:async';

import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/model/auth/auth_session_model.dart';

/// MVC Controller processing user authentication, sign-in, and account actions.
///
/// Actions: 'signUp', 'signIn' (payload `({String email, String password})`),
/// 'signOut', 'resetPassword' (payload `String` email), 'requestDeletion',
/// 'cancelDeletion', 'confirmDeletion'. Async model operations are fired with
/// `unawaited`; the model records busy state and failures (ruling A1).
class AuthSessionController extends AbstractController {
  /// Creates an [AuthSessionController].
  AuthSessionController();

  @override
  void operation(String action, [dynamic parameter]) {
    final model = getModel();
    if (model is! AuthSessionModel) {
      throw StateError(
          'AuthSessionController: an AuthSessionModel must be injected before operation("$action").');
    }

    switch (action) {
      case 'signUp':
        unawaited(_withCredentials(action, parameter, model.signUp));
      case 'signIn':
        unawaited(_withCredentials(action, parameter, model.signIn));
      case 'signOut':
        unawaited(model.signOut());
      case 'resetPassword':
        if (parameter is! String || parameter.trim().isEmpty) {
          throw ArgumentError.value(parameter, 'parameter',
              'Action "resetPassword" requires a non-blank email String.');
        }
        unawaited(model.resetPassword(parameter));
      case 'requestDeletion':
        model.requestAccountDeletion();
      case 'cancelDeletion':
        model.cancelAccountDeletion();
      case 'confirmDeletion':
        unawaited(model.confirmAccountDeletion());
      default:
        throw UnsupportedError(
            'AuthSessionController: unknown action "$action".');
    }
  }

  /// Validates a credentials payload, then calls [call] with its values.
  ///
  /// Throws [ArgumentError] synchronously if [parameter] is not a
  /// `({String email, String password})` record or either field is blank.
  static Future<void> _withCredentials(String action, Object? parameter,
      Future<void> Function(String email, String password) call) {
    if (parameter is! ({String email, String password})) {
      throw ArgumentError.value(parameter, 'parameter',
          'Action "$action" requires a ({String email, String password}) record.');
    }
    if (parameter.email.trim().isEmpty || parameter.password.trim().isEmpty) {
      throw ArgumentError.value(parameter, 'parameter',
          'Action "$action" requires a non-blank email and password.');
    }
    return call(parameter.email, parameter.password);
  }
}
```
If the analyzer reports an issue, fix it inside this file only, without changing the behaviour above.

## Step 3: Verification
Run, in order:
```bash
flutter analyze
flutter test test/unit/controller/auth_session_controller_test.dart
./scripts/run_verify.sh
```
Confirm:
1. `flutter analyze`: No issues found.
2. The controller suite: `+37: All tests passed!`
3. run_verify.sh: [1/6] clean, [2/6] FROZEN TEST CHECK PASSED, [3/6] all 5 guards passed (including MVC boundaries), [5/6] `+194: All tests passed!`, [6/6] ALL VERIFICATION GATES PASSED.
If a test fails, change ONLY the controller file. Never edit a test.

### CRITICAL REQUIREMENTS ###
Do NOT touch test files. Do NOT modify any file other than lib/src/controller/auth_session_controller.dart.
Do NOT run git add, git commit, or ./scripts/freeze_tests.sh.
Report: "GREEN CONTROLLER COMPLETE: REQ-CTRL-AUTH-01..12 passing (37/37); run_verify 6/6 with 194 tests. Awaiting human review."
### CRITICAL REQUIREMENTS ###
