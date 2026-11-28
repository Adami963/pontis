# Packet 14c: AuthSessionView (Component 5, View)

## CRITICAL REQUIREMENTS (read first, obey throughout)
1. You MAY create/modify ONLY these 4 files:
   - lib/src/view/auth_session_view.dart            (replace the stub)
   - lib/src/data/demo/in_memory_demo_auth_service.dart (new)
   - lib/main_auth_demo.dart                         (new)
   - test/widget/auth_session_view_smoke_test.dart   (new)
   Do NOT touch any other file: no other lib/ file, no other test/ file, nothing in scripts/, packages/, docs/, pubspec.yaml, lib/main.dart.
2. Do NOT run: git add, git commit, git stash, git checkout, ./scripts/freeze_tests.sh, ./scripts/run_verify.sh, flutter pub upgrade, or any command that changes dependencies.
   You MAY run: flutter analyze, flutter test test/widget/auth_session_view_smoke_test.dart, bash scripts/guards/guard_mvc_boundaries.sh.
3. Do NOT change any model, controller, contract, or mvc_framework API. The view may only READ these model getters:
   getCurrentUser(), isAuthenticated(), isBusy(), isPendingDeletion(), getLastError().
4. The view must NEVER call a model mutator. The ONLY call to `operation(` in the view file is inside `_dispatch`.
   The MVC guard rejects any `.<name>(` call in lib/src/view for these names, so the view must contain none of:
   .signIn( .signUp( .signOut( .resetPassword( .requestAccountDeletion( .cancelAccountDeletion(
   .confirmAccountDeletion( .reset( .submit( .deleteAccount(
   Therefore: do NOT use Form/FormState (no FormState.reset()). Use plain TextEditingControllers.
5. Step 0 trace check is mandatory. If an SRS ID below does not describe the behavior assigned to it, STOP and report; do not substitute IDs.

## Context (verified against the real code)
- Pattern to copy exactly: lib/src/view/flashcard_view.dart
  (`import 'package:flutter/material.dart' hide View;`, StatefulWidget implements View, typed constructor
  injection, setController/setModel throw UnsupportedError, the State implements ModelListener:
  addModelListener in initState, re-subscribe in didUpdateWidget if the model changed, removeModelListener in
  dispose, modelChanged -> `if (mounted) setState(() {});`, single `_dispatch(String action, [Object? payload])`).
- Smoke-test pattern to copy: test/widget/flashcard_view_smoke_test.dart (spy controller records `action`, then calls super).
- Controller: `AuthSessionController()` (no-arg) in lib/src/controller/auth_session_controller.dart. Actions (frozen):
  'signUp' and 'signIn' with payload `(email: <String>, password: <String>)` (record type ({String email, String password})),
  'signOut', 'resetPassword' with payload String email, 'requestDeletion', 'cancelDeletion', 'confirmDeletion'.
  Async actions are fired with unawaited; the model records busy state and errors; blank/invalid payloads throw ArgumentError synchronously,
  so the view must keep buttons disabled until input is valid.
- Model: `AuthSessionModel(AuthService authService, AccountDeletionService deletionService, {DateTime Function()? clock})`
  in lib/src/model/auth/auth_session_model.dart. Backend Exceptions are recorded in getLastError(), never thrown.
  Every notify uses `ModelEvent(source: this, message: <mutatorName>)` (e.g. 'resetPassword').
- Interfaces: lib/src/model/auth/auth_service.dart (`typedef AuthResult = ({User user, Session session});`,
  signUp/signIn return Future<AuthResult>, signOut/resetPassword return Future<void>);
  lib/src/model/auth/account_deletion_service.dart (`Future<void> eraseAccount(String userId)`).
- Contract: lib/src/contract/domain_contract.dart has User, Session, `abstract class PontisDomainException implements Exception`
  (field `message`) and `AuthenticationFailedException(reason)`. Read the User and Session constructors there before using them.

## Step 0: trace check (read-only)
The SRS does NOT contain these ID strings. Each ID is derived: SRS-3.2.5.3-<initials of a bold requirement heading in 3.2.5.3>-<bullet number under that heading>; SRS-3.2.5.2-SR-n is the n-th Stimulus/Response pair in 3.2.5.2. URA = User Registration & Third-Party Authentication, ULS = User Login & Persistent Session Management, PRR = Password Recovery & Reset Workflow, UL = User Logout, ADE = Account Deletion Confirmation & Permanent Data Erasure. These IDs are already frozen in packets/14a_auth_session_controller_RED.md and test/unit/model/auth/auth_session_model_test.dart. Do NOT grep the SRS for the ID strings. Read docs/srs/SRS_Project_Description.md lines 761-805 and confirm each heading and bullet matches the behavior assigned in the trace table. Only if a bullet clearly contradicts its assigned behavior, STOP and report.

## Requirement trace (test name must START with the SRS ID shown)
| Test | Name prefix | Behavior | Trace |
|---|---|---|---|
| T01 | SRS-3.2.5.2-SR-1 | Signed-out form shown; Sign in / Create account / Forgot password disabled while fields blank | SR-1, URA-1, ULS-1, PRR-1 |
| T02 | SRS-3.2.5.3-ULS-1 | Valid email+password -> Sign in dispatches 'signIn' -> signed-in panel shows email | ULS-1 |
| T03 | SRS-3.2.5.3-URA-1 | Create account dispatches 'signUp' -> signed-in panel | URA-1 |
| T04 | SRS-3.2.5.3-ULS-1 | While the backend is pending: progress indicator shown, buttons and fields disabled; afterwards panel shown | ULS-1 |
| T05 | SRS-3.2.5.3-ULS-1 | AuthenticationFailedException -> its message shown; form still shown | ULS-1, AV5 |
| T06 | SRS-3.2.5.3-ULS-1 | Plain Exception -> generic message shown | ULS-1, AV5 |
| T07 | SRS-3.2.5.3-PRR-1 | Email only -> Forgot password enabled -> dispatches 'resetPassword' with the email -> reset notice shown | PRR-1 |
| T08 | SRS-3.2.5.3-UL-1  | Sign out dispatches 'signOut' -> form shown again | UL-1 |
| T09 | SRS-3.2.5.3-ADE-2 | Delete account dispatches 'requestDeletion' -> warning containing "permanent and cannot be undone"; Cancel dispatches 'cancelDeletion' -> panel without warning | ADE-1, ADE-2 |
| T10 | SRS-3.2.5.3-ADE-3 | Delete permanently dispatches 'confirmDeletion' -> eraseAccount('u1') called -> form shown | ADE-3 |

## Step 1: lib/src/data/demo/in_memory_demo_auth_service.dart
- Top-of-file doc comment beginning with the exact line: `/// DEMO ONLY: in-memory auth backend for lib/main_auth_demo.dart.`
  Also state: not secure, not persistent, never used by tests, to be replaced by the Supabase-backed service.
- `class InMemoryDemoAuthService implements AuthService, AccountDeletionService`
- Constructor: `InMemoryDemoAuthService({Duration delay = const Duration(milliseconds: 600)})`.
- Private map from email to (password, User). Every method first awaits `Future<void>.delayed(_delay)`.
- signUp: email already registered -> throw `AuthenticationFailedException('An account with this email already exists.')`;
  password shorter than 6 characters -> throw `AuthenticationFailedException('Password must be at least 6 characters.')`;
  otherwise create a User (id 'demo-<n>', email, displayName = part before '@', createdAt now) and return
  `(user: user, session: Session(token: 'demo-token-<n>', expiresAt: now + 1 hour))`.
- signIn: unknown email or wrong password -> throw `AuthenticationFailedException('Invalid email or password.')`
  (same message for both cases); otherwise return a new session for the stored user.
- signOut: no-op after the delay. resetPassword: no-op after the delay (never reveals whether the email exists).
- eraseAccount(userId): remove the entry whose user id matches (no error if absent).

## Step 2: lib/src/view/auth_session_view.dart (replace the stub entirely)
- `class AuthSessionView extends StatefulWidget implements View` with
  `const AuthSessionView({super.key, required AuthSessionController controller, required AuthSessionModel model})`,
  `AuthSessionController getController()`, `AuthSessionModel getModel()`, and setController/setModel throwing
  `UnsupportedError('AuthSessionView: the controller/model is injected via the constructor.')` (match FlashcardView wording).
- Class doc comment: MVC View for SRS 3.2.5 sign-in/registration/account deletion; State is the ModelListener; all input goes through AuthSessionController.operation.
- The State implements ModelListener (same subscribe/unsubscribe/didUpdateWidget/modelChanged pattern as FlashcardView).
  It owns `_emailController` and `_passwordController` (TextEditingController), disposed in dispose().
- View-local flag `_resetNoticeVisible`: set true in modelChanged when `event.message == 'resetPassword'` and the model is
  not busy and getLastError() is null; set false at the start of every _dispatch call.
- `void _dispatch(String action, [Object? payload])` is the ONLY place `operation(` appears.
- Derived values in build(): `busy = model.isBusy()`, `email = _emailController.text.trim()`,
  `password = _passwordController.text`, `hasEmail = email.isNotEmpty`, `hasCredentials = hasEmail && password.isNotEmpty`.
  TextFields use `onChanged: (_) => setState(() {})` so button enablement updates.
- Scaffold with AppBar title 'Pontis'. Body: centered, padded, max width ~400, scrollable Column containing:
  1. If busy: `LinearProgressIndicator(key: Key('auth_progress'))`.
  2. If `getLastError()` != null: `Text(<message>, key: Key('auth_error'))` styled with the theme error color, where
     message = error is PontisDomainException ? error.message : 'Something went wrong. Please try again.'
  3. If `isAuthenticated()` is false (signed-out form):
     - TextField key 'field_email', label 'Email', keyboardType emailAddress, enabled: !busy
     - TextField key 'field_password', label 'Password', obscureText true, enabled: !busy
     - ElevatedButton key 'btn_sign_in', text 'Sign in', enabled iff !busy && hasCredentials,
       dispatches ('signIn', (email: email, password: password))
     - OutlinedButton key 'btn_sign_up', text 'Create account', same enablement, dispatches ('signUp', (email: email, password: password))
     - TextButton key 'btn_forgot_password', text 'Forgot password?', enabled iff !busy && hasEmail, dispatches ('resetPassword', email)
     - If _resetNoticeVisible: Text key 'auth_reset_notice': 'If an account exists for that email, a reset link has been sent.'
  4. Else (signed in):
     - Text key 'auth_signed_in_email': 'Signed in as <user email>' (from getCurrentUser())
     - If !isPendingDeletion():
       ElevatedButton key 'btn_sign_out' 'Sign out' (enabled iff !busy) dispatches 'signOut';
       OutlinedButton key 'btn_delete_account' 'Delete account' (enabled iff !busy) dispatches 'requestDeletion'.
     - If isPendingDeletion():
       Text key 'auth_delete_warning': 'Deleting your account is permanent and cannot be undone. All of your progress will be erased.'
       ElevatedButton key 'btn_delete_confirm' 'Delete permanently' (enabled iff !busy, error-colored) dispatches 'confirmDeletion';
       TextButton key 'btn_delete_cancel' 'Cancel' (enabled iff !busy) dispatches 'cancelDeletion'.
- Disabled = `onPressed: null`. No try/catch anywhere in the view.

## Step 3: lib/main_auth_demo.dart
- Doc comment: TEMPORARY Component 5 demo entry; run with `flutter run -d linux -t lib/main_auth_demo.dart`; removed in packet 14f.
- main(): `final demo = InMemoryDemoAuthService();` `final model = AuthSessionModel(demo, demo);`
  `final controller = AuthSessionController()..setModel(model);`
  `final view = AuthSessionView(controller: controller, model: model);` `controller.setView(view);`
  `runApp(MaterialApp(title: 'Pontis (auth demo)', home: view));` Use explicit types like lib/main.dart.

## Step 4: test/widget/auth_session_view_smoke_test.dart (exactly 10 testWidgets, T01-T10)
- Do NOT import or use InMemoryDemoAuthService; no real delays; never call pumpAndSettle.
- `SpyAuthSessionController extends AuthSessionController` recording actions then calling super (like SpyFlashcardController).
- `FakeAuthService implements AuthService`: `final List<String> calls`; `Completer<void>? gate` (if non-null, signIn/signUp await
  gate!.future before returning); `Exception? nextError` (if non-null, signIn/signUp throw it instead of returning);
  signIn/signUp return a User with id 'u1' and the given email plus a Session expiring 2027-01-01 UTC; resetPassword records
  'resetPassword:<email>'; signOut records 'signOut'.
- `FakeDeletionService implements AccountDeletionService` with `final List<String> erased`.
- Harness `_pumpView(tester)` builds the model with `clock: () => DateTime.utc(2026, 1, 1, 9)`, the spy controller (setModel),
  pumps `MaterialApp(home: AuthSessionView(controller: ..., model: ...))`, and returns a record with model, controller, auth, deletion.
- Helpers: `_enabled(tester, key)` reads `tester.widget<ButtonStyleButton>(find.byKey(Key(key))).onPressed != null`;
  `_signIn(tester)` enters 'ana@example.com' / 'secret1', pumps, taps btn_sign_in, pumps.
- After every enterText or tap, `await tester.pump();`.
- T01: fields present; btn_sign_in, btn_sign_up, btn_forgot_password all disabled; no auth_error, no auth_progress.
- T02: _signIn -> controller.actions == ['signIn']; text 'Signed in as ana@example.com' present; field_email absent.
- T03: enter credentials, tap btn_sign_up -> actions == ['signUp']; signed-in text present.
- T04: set auth.gate = Completer<void>(); enter credentials, tap btn_sign_in, pump -> auth_progress present; btn_sign_in disabled;
  `tester.widget<TextField>(find.byKey(Key('field_email'))).enabled` is false. Then gate.complete(), pump ->
  auth_progress absent, signed-in text present.
- T05: auth.nextError = const AuthenticationFailedException('Invalid email or password.'); _signIn ->
  find.text('Invalid email or password.') found under key auth_error; field_email still present.
- T06: auth.nextError = Exception('boom'); _signIn -> auth_error shows 'Something went wrong. Please try again.'; 'boom' not shown.
- T07: enter email only -> btn_forgot_password enabled, btn_sign_in disabled; tap forgot -> actions == ['resetPassword'];
  auth.calls contains 'resetPassword:ana@example.com'; auth_reset_notice present.
- T08: _signIn, clear actions, tap btn_sign_out -> actions == ['signOut']; field_email present; signed-in text absent.
- T09: _signIn, clear actions, tap btn_delete_account -> auth_delete_warning present and contains 'permanent and cannot be undone';
  btn_sign_out absent. Tap btn_delete_cancel -> actions == ['requestDeletion', 'cancelDeletion']; warning absent; btn_sign_out present.
- T10: _signIn, tap btn_delete_account, tap btn_delete_confirm -> actions end with 'confirmDeletion'; deletion.erased == ['u1'];
  field_email present.

## Verification (run these yourself, in order; fix only the 4 allowed files)
1. `flutter analyze` -> No issues found.
2. `flutter test test/widget/auth_session_view_smoke_test.dart` -> All tests passed (10).
3. `bash scripts/guards/guard_mvc_boundaries.sh` -> passes.
4. `grep -c "operation(" lib/src/view/auth_session_view.dart` -> 1.
5. `git status --short` -> exactly: ` M lib/src/view/auth_session_view.dart`, `?? lib/main_auth_demo.dart`,
   `?? lib/src/data/demo/`, `?? test/widget/auth_session_view_smoke_test.dart` (plus `?? packets/14c_auth_session_view.md`).

## Report (final message, one block)
`14c REPORT: step0=<ok|MISMATCH:...> analyze=<result> tests=<passed>/<total> guard=<pass|fail> operation_calls=<n> files=<list>`

## CRITICAL REQUIREMENTS (repeat)
Only the 4 listed files. No git writes, no freeze, no run_verify. No model/controller/contract API changes.
No mutator calls and no Form/FormState in the view; `operation(` only in _dispatch. Stop on any trace mismatch.
