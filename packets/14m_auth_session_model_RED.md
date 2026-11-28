# PACKET 14M-RED: AuthSessionModel Unit Tests

### CRITICAL REQUIREMENTS ###
You are an expert test engineer operating on Fedora Linux in a STRICT RED SESSION.
Strictly adhere to the policies in AGENTS.md.
You may read ONLY: this packet, lib/src/contract/domain_contract.dart, lib/src/model/auth/ (auth_service.dart, account_deletion_service.dart, auth_session_model.dart: stubs, read for the API only), packages/mvc_framework/, and test/unit/model/flashcard/flashcard_model_test.dart (style reference only).
Do NOT modify any file under lib/, scripts/, packages/, or any existing file under test/.
Create exactly ONE file: test/unit/model/auth/auth_session_model_test.dart.
Every test name MUST begin with its ID followed by ": " (e.g. "SRS-3.2.5.3-ULS-1: ..." or "CONTRACT-BusyGuard: ...").
Tests must compile and FAIL against the unimplemented model stubs (they throw UnimplementedError).
Do NOT use DateTime.now(), fake_async, real timers, or network access.
Do NOT run git add, git commit, ./scripts/freeze_tests.sh, or ./scripts/run_verify.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: Model under test (approved rulings A1-A5, MA1-MA7)
`AuthSessionModel(AuthService, AccountDeletionService, {DateTime Function()? clock})` with:
- `Future<void> signUp(email, password)`, `Future<void> signIn(email, password)`, `Future<void> signOut()`, `Future<void> resetPassword(email)`, `Future<void> confirmAccountDeletion()`
- `void requestAccountDeletion()`, `void cancelAccountDeletion()`
- `User? getCurrentUser()`, `Session? getCurrentSession()`, `bool isAuthenticated()`, `bool isBusy()`, `bool isPendingDeletion()`, `Exception? getLastError()`

Behaviour:
- A1: each async operation that runs: clear lastError -> busy=true -> notify -> await backend -> update state -> busy=false -> notify (exactly 2 events). Backend `Exception`s are caught into lastError; the returned Future completes normally.
- MA1: both events of an operation have `source` = the model and `message` = the mutator name (e.g. 'signIn').
- MA5: a backend `Error` (non-Exception) is NOT caught: the returned Future completes with it; busy is still cleared and the second event still sent; lastError stays null.
- Busy guard: while busy, every mutator (async and sync) is a no-op: no backend call, no event.
- MA2: signIn/signUp while authenticated: no-op, no backend call, no event.
- MA3: signOut while not authenticated: no-op, no backend call, no event.
- A5: signOut clears user, session and pending deletion even if the backend signOut throws; that Exception is recorded in lastError.
- MA7: `isAuthenticated()` = session != null && session.isValid(now: clock()); user/session getters still return stored values after expiry; every "requires authenticated" rule uses isAuthenticated().
- MA6: requestAccountDeletion sets pending (one event 'requestAccountDeletion') only if authenticated, not pending, not busy; otherwise no-op/no event. cancelAccountDeletion clears pending (one event 'cancelAccountDeletion') only if pending and not busy; otherwise no-op/no event. Neither calls a backend.
- A4: confirmAccountDeletion runs only if pending and authenticated (else no-op/no event): eraseAccount(user.id) -> authService.signOut() -> clear user, session, pending. Erase failure: no signOut call, stay signed in, pending stays true, error recorded.
- MA4: if erase succeeds but authService.signOut() throws, local state is still cleared and lastError stays null.

## Step 2: Fixtures and test doubles (use exactly these)
```dart
final user = User(
  id: 'u-1',
  email: 'learner@example.com',
  displayName: 'Learner',
  createdAt: DateTime.utc(2025, 12, 1),
);
final session = Session(token: 't-1', expiresAt: DateTime.utc(2026, 1, 1, 13));
const email = 'learner@example.com';
const password = 'correct horse';
// In main(): late DateTime now; setUp sets now = DateTime.utc(2026, 1, 1, 12).
```
```dart
class FakeAuthService implements AuthService {
  FakeAuthService(this.log);
  final List<String> log;
  AuthResult? result;
  Object? signUpError, signInError, signOutError, resetError;
  Completer<void>? gate;

  Future<void> _wait() async {
    final g = gate;
    if (g != null) await g.future;
  }

  @override
  Future<AuthResult> signUp(String email, String password) async {
    log.add('signUp:$email:$password');
    await _wait();
    final e = signUpError;
    if (e != null) throw e;
    return result!;
  }

  @override
  Future<AuthResult> signIn(String email, String password) async {
    log.add('signIn:$email:$password');
    await _wait();
    final e = signInError;
    if (e != null) throw e;
    return result!;
  }

  @override
  Future<void> signOut() async {
    log.add('signOut');
    await _wait();
    final e = signOutError;
    if (e != null) throw e;
  }

  @override
  Future<void> resetPassword(String email) async {
    log.add('resetPassword:$email');
    await _wait();
    final e = resetError;
    if (e != null) throw e;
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
    if (e != null) throw e;
  }
}

class SnapshotListener implements ModelListener {
  SnapshotListener(this.model);
  final AuthSessionModel model;
  final List<ModelEvent> events = <ModelEvent>[];
  final List<({bool busy, bool authenticated, bool pending, Exception? error})>
      snapshots = [];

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
```
setUp: `log = <String>[]; now = DateTime.utc(2026, 1, 1, 12); auth = FakeAuthService(log)..result = (user: user, session: session); deletion = FakeDeletionService(log); model = AuthSessionModel(auth, deletion, clock: () => now); listener = SnapshotListener(model); model.addModelListener(listener);`
Helper `Future<void> signInOk()`: `await model.signIn(email, password);` then `log.clear(); listener.events.clear(); listener.snapshots.clear();`.
Imports: `dart:async`, `package:flutter_test/flutter_test.dart`, `package:mvc_framework/mvc_framework.dart`, `package:pontis/src/contract/domain_contract.dart`, `package:pontis/src/model/auth/auth_service.dart`, `package:pontis/src/model/auth/account_deletion_service.dart`, `package:pontis/src/model/auth/auth_session_model.dart`.
Errors used: `const AuthenticationFailedException('bad credentials')` etc. (keep a reference to assert `same(...)`); `StateError('backend bug')` for MA5.

## Step 3: Test cases (exactly 33; one `test(` call each, no loops)
1. CONTRACT-AuthInitialState: fresh model: isAuthenticated false, getCurrentUser null, getCurrentSession null, isBusy false, getLastError null, isPendingDeletion false.
2. SRS-3.2.5.3-URA-1: `await model.signUp(email, password)` -> log == ['signUp:learner@example.com:correct horse']; getCurrentUser same(user); getCurrentSession same(session); isAuthenticated true; getLastError null; isBusy false.
3. SRS-3.2.5.3-ULS-1: same as 2 using signIn (log 'signIn:...').
4. CONTRACT-AsyncBusySequence: signIn -> events length 2; both sources same(model); messages ['signIn','signIn']; snapshots[0].busy true and .authenticated false; snapshots[1].busy false and .authenticated true.
5. CONTRACT-AsyncBusySequence: same as 4 for signUp (messages ['signUp','signUp']).
6. CONTRACT-AsyncBusySequence: `auth.gate = Completer<void>(); final f = model.signIn(email, password);` (not awaited) -> isBusy true, isAuthenticated false, events length 1; then `auth.gate!.complete(); await f;` -> isBusy false, isAuthenticated true, events length 2.
7. CONTRACT-ErrorRecorded: `final err = const AuthenticationFailedException('bad credentials'); auth.signInError = err;` `await expectLater(model.signIn(email, password), completes);` -> getLastError same(err); isAuthenticated false; user and session null; isBusy false; events length 2; snapshots[1].error same(err).
8. CONTRACT-ErrorRecorded: same as 7 for signUp (signUpError).
9. CONTRACT-ErrorRecorded: after a failed signIn (as in 7), set `auth.signInError = null`, clear listener, signIn again -> snapshots[0].error isNull; getLastError null; isAuthenticated true.
10. CONTRACT-ErrorPropagates: `auth.signInError = StateError('backend bug');` `await expectLater(model.signIn(email, password), throwsA(isA<StateError>()));` -> isBusy false; getLastError null; isAuthenticated false; events length 2.
11. CONTRACT-BusyGuard: gate set; `final f1 = model.signIn(email, password); final f2 = model.signIn(email, password); await f2;` -> log has exactly one 'signIn:...' entry; events length 1; then complete gate, `await f1` -> events length 2, isAuthenticated true.
12. CONTRACT-BusyGuard: `await signInOk();` then gate set; `final f = model.resetPassword(email);` then `await model.signOut(); model.requestAccountDeletion();` -> log == ['resetPassword:learner@example.com']; isPendingDeletion false; isAuthenticated true; events length 1; then complete gate, `await f` -> events length 2.
13. CONTRACT-AlreadySignedIn: `await signInOk(); auth.result = (user: User(id: 'u-2', email: 'other@example.com', displayName: 'Other', createdAt: DateTime.utc(2025, 12, 2)), session: Session(token: 't-2', expiresAt: DateTime.utc(2026, 1, 1, 14)));` then `await model.signIn(email, password); await model.signUp(email, password);` -> log empty; events empty; getCurrentUser same(user); getCurrentSession same(session).
14. CONTRACT-SessionExpiry: `await signInOk(); now = session.expiresAt;` -> isAuthenticated false; getCurrentSession same(session); getCurrentUser same(user).
15. CONTRACT-SessionExpiry: `await signInOk(); now = session.expiresAt.subtract(const Duration(seconds: 1));` -> isAuthenticated true.
16. CONTRACT-SessionExpiry: `await signInOk(); now = session.expiresAt; model.requestAccountDeletion();` -> isPendingDeletion false; events empty.
17. SRS-3.2.5.3-UL-1: `await signInOk(); await model.signOut();` -> log == ['signOut']; user and session null; isAuthenticated false; getLastError null; events length 2; messages ['signOut','signOut']; snapshots[0].busy true.
18. SRS-3.2.5.3-UL-1: `await signInOk(); model.requestAccountDeletion(); await model.signOut();` -> isPendingDeletion false; isAuthenticated false.
19. CONTRACT-SignOutAlwaysClears: `await signInOk(); final err = const AuthenticationFailedException('network'); auth.signOutError = err;` `await expectLater(model.signOut(), completes);` -> user and session null; isAuthenticated false; getLastError same(err).
20. CONTRACT-SignOutWhenSignedOut: fresh model, `await model.signOut();` -> log empty; events empty.
21. SRS-3.2.5.3-PRR-1: fresh model, `await model.resetPassword(email);` -> log == ['resetPassword:learner@example.com']; events length 2; messages ['resetPassword','resetPassword']; isAuthenticated false; getLastError null.
22. SRS-3.2.5.3-PRR-1: `await signInOk(); await model.resetPassword(email);` -> isAuthenticated true; getCurrentSession same(session).
23. SRS-3.2.5.3-PRR-1: `final err = const AuthenticationFailedException('unknown email'); auth.resetError = err;` `await expectLater(model.resetPassword(email), completes);` -> getLastError same(err); events length 2.
24. SRS-3.2.5.3-ADE-2: `await signInOk(); model.requestAccountDeletion();` -> isPendingDeletion true; events length 1 with message 'requestAccountDeletion'; log empty.
25. SRS-3.2.5.3-ADE-2: `await signInOk(); model.requestAccountDeletion(); listener.events.clear(); model.cancelAccountDeletion();` -> isPendingDeletion false; events length 1 with message 'cancelAccountDeletion'; isAuthenticated true; log empty.
26. CONTRACT-DeletionFlagNoop: fresh model, `model.requestAccountDeletion();` -> isPendingDeletion false; events empty.
27. CONTRACT-DeletionFlagNoop: `await signInOk(); model.requestAccountDeletion(); listener.events.clear(); model.requestAccountDeletion();` -> isPendingDeletion true; events empty.
28. CONTRACT-DeletionFlagNoop: `await signInOk(); model.cancelAccountDeletion();` -> isPendingDeletion false; events empty.
29. SRS-3.2.5.3-ADE-3: `await signInOk(); model.requestAccountDeletion(); listener.events.clear(); listener.snapshots.clear(); await model.confirmAccountDeletion();` -> log == ['eraseAccount:u-1', 'signOut']; user and session null; isAuthenticated false; isPendingDeletion false; getLastError null; events length 2; messages ['confirmAccountDeletion','confirmAccountDeletion'].
30. CONTRACT-ConfirmRequiresPending: `await signInOk(); await model.confirmAccountDeletion();` -> log empty; events empty; isAuthenticated true.
31. CONTRACT-ConfirmRequiresPending: `await signInOk(); model.requestAccountDeletion(); listener.events.clear(); now = session.expiresAt; await model.confirmAccountDeletion();` -> log empty; events empty; isPendingDeletion true.
32. CONTRACT-EraseFailure: `await signInOk(); model.requestAccountDeletion(); final err = const AuthenticationFailedException('server'); deletion.eraseError = err;` `await expectLater(model.confirmAccountDeletion(), completes);` -> log == ['eraseAccount:u-1']; isAuthenticated true; getCurrentUser same(user); isPendingDeletion true; getLastError same(err).
33. CONTRACT-SignOutAfterErase: `await signInOk(); model.requestAccountDeletion(); auth.signOutError = const AuthenticationFailedException('session already gone');` `await expectLater(model.confirmAccountDeletion(), completes);` -> log == ['eraseAccount:u-1', 'signOut']; user and session null; isPendingDeletion false; getLastError null.

## Step 4: Verification
Run:
```bash
flutter analyze test/unit/model/auth/auth_session_model_test.dart
flutter test test/unit/model/auth/auth_session_model_test.dart
```
Confirm: analyze reports no issues; the file compiles and loads; all 33 tests FAIL (a summary line ending `+0 -33: Some tests failed.`) because the model stubs throw UnimplementedError. If any test passes or the file fails to load, fix the TEST FILE only and re-run.

### CRITICAL REQUIREMENTS ###
Do NOT modify any file under lib/, scripts/, packages/, or existing test files.
Do NOT run git add, git commit, ./scripts/freeze_tests.sh, or ./scripts/run_verify.sh.
Report: "RED MODEL SUITE COMPLETE: 33 AuthSessionModel tests verified failing. Awaiting human gate."
### CRITICAL REQUIREMENTS ###
