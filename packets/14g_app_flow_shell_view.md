# Packet 14g: AppFlowShell + lib/main.dart flow (Component 5, View wiring)

## CRITICAL REQUIREMENTS (read first, obey throughout)
1. You MAY create/modify ONLY these 3 files:
   - lib/src/view/app_flow_shell.dart               (new)
   - lib/main.dart                                  (rewrite)
   - test/widget/app_flow_shell_smoke_test.dart     (new)
   Do NOT touch any other file. Do NOT delete files (the human deletes lib/main_auth_demo.dart and lib/main_onboarding_demo.dart).
2. Do NOT run: git (any write command), ./scripts/freeze_tests.sh, ./scripts/run_verify.sh, flutter pub upgrade, rm.
   You MAY run: flutter analyze, flutter test test/widget/app_flow_shell_smoke_test.dart, bash scripts/guards/guard_mvc_boundaries.sh.
3. Do NOT change any model, controller, view, contract, data, or mvc_framework API or file.
4. AppFlowShell must NOT call `operation(` and must NOT call any model mutator (the MVC guard scans lib/src/view).
   It may only READ: AuthSessionModel.isAuthenticated() and OnboardingModel.isCompleted(), plus add/removeModelListener.
5. No try/catch. No pumpAndSettle in tests.

## Context (verified against the real code)
- Views (constructor-injected, already implemented): AuthSessionView(controller:, model:), OnboardingView(controller:, model:),
  FlashcardView(controller:, model:) in lib/src/view/.
- Models: AuthSessionModel(AuthService, AccountDeletionService, {DateTime Function()? clock}); OnboardingModel(OnboardingFlow, UserPreferences,
  {Set<String> supportedLanguageCodes}); FlashcardModel(FSRSScheduler(), {DateTime Function()? clock}). All extend AbstractModel
  (addModelListener/removeModelListener; listeners are notified synchronously).
- Controllers (no-arg ctors): AuthSessionController ('signIn'/'signUp' with ({String email, String password}), 'signOut', ...),
  OnboardingController ('selectLanguage' String, 'next', 'back', 'complete'), FlashcardController ('load' List<Flashcard>, ...).
- DEMO ONLY backend: InMemoryDemoAuthService in lib/src/data/demo/in_memory_demo_auth_service.dart implements AuthService and AccountDeletionService.
- Current lib/main.dart builds the flashcard demo (_demoDeck, model -> controller..setModel -> operation('load') -> view -> setView -> runApp). Keep its _demoDeck and comment.
- Approved rulings: OV3 shell routes signed out -> AuthSessionView, signed in + onboarding incomplete -> OnboardingView, completed -> FlashcardView;
  OV4 onboarding shown after the first sign-in of an app run and stays completed for that run; OV5 main.dart uses the DEMO ONLY backend;
  OV7 no sign-out from the flashcard screen.

## Requirement trace (test name must START with the ID shown; IDs are derived, do NOT grep the SRS for them)
| Test | Name prefix | Behavior | Trace |
|---|---|---|---|
| S1 | SRS-3.2.5.2-SR-1 | Signed out -> AuthSessionView shown; OnboardingView and FlashcardView absent | SR-1 |
| S2 | SRS-3.2.5.2-SR-2 | After a successful 'signIn' -> OnboardingView shown | SR-2, OV3 |
| S3 | SRS-3.2.5.2-SR-3 | After onboarding 'complete' -> FlashcardView shown | SR-3, OV3 |
| S4 | SRS-3.2.5.3-UL-1 | After completion, 'signOut' -> AuthSessionView; 'signIn' again -> FlashcardView (onboarding not repeated) | UL-1, OV4 |

## Step 1: lib/src/view/app_flow_shell.dart
- Doc comment: top-level router for Component 5 (SRS 3.2.5.2 SR-1..3). NOT an MVC View: it renders no controls and dispatches
  no actions; it only observes AuthSessionModel and OnboardingModel and chooses which constructor-injected View to show.
  Onboarding completion is per app run (OV4; per-user persistence deferred).
- `class AppFlowShell extends StatefulWidget` (does NOT implement View) with
  `const AppFlowShell({super.key, required this.authModel, required this.onboardingModel, required this.authView, required this.onboardingView, required this.flashcardView})`
  and final fields typed AuthSessionModel, OnboardingModel, AuthSessionView, OnboardingView, FlashcardView.
- State implements ModelListener: initState adds itself to BOTH models; didUpdateWidget re-subscribes each model whose instance changed;
  dispose removes itself from both; modelChanged -> `if (mounted) setState(() {});`.
- build(): `if (!widget.authModel.isAuthenticated()) return widget.authView;`
  `if (!widget.onboardingModel.isCompleted()) return widget.onboardingView;` `return widget.flashcardView;`

## Step 2: lib/main.dart (rewrite)
- Keep the existing imports that are still used, the TEMPORARY _demoDeck const and its doc comment.
- Doc comment on main(): Phase 6 Component 5 flow auth -> onboarding -> flashcards; uses the DEMO ONLY in-memory auth backend until Supabase exists (OV5).
- main() wires, with explicit types, in this order:
  1. `final InMemoryDemoAuthService demoAuth = InMemoryDemoAuthService();`
     `final AuthSessionModel authModel = AuthSessionModel(demoAuth, demoAuth);`
     `final AuthSessionController authController = AuthSessionController()..setModel(authModel);`
     `final AuthSessionView authView = AuthSessionView(controller: authController, model: authModel);` `authController.setView(authView);`
  2. OnboardingModel(OnboardingFlow(), UserPreferences with both fields ''), OnboardingController..setModel, OnboardingView, setView.
  3. Flashcards exactly as today (FlashcardModel(FSRSScheduler()), FlashcardController..setModel, operation('load', _demoDeck), FlashcardView, setView).
  4. `runApp(MaterialApp(title: 'Pontis', home: AppFlowShell(authModel: authModel, onboardingModel: onboardingModel, authView: authView, onboardingView: onboardingView, flashcardView: flashcardView)));`

## Step 3: test/widget/app_flow_shell_smoke_test.dart (exactly 4 testWidgets, S1-S4)
- Do NOT import InMemoryDemoAuthService. Define in this file a `FakeAuthService implements AuthService` (signIn/signUp return immediately a User id 'u1'
  with the given email and a Session expiring 2027-01-01 UTC; signOut/resetPassword complete immediately) and `FakeDeletionService implements AccountDeletionService`.
- Harness `_pumpShell(tester)`: AuthSessionModel(FakeAuthService(), FakeDeletionService(), clock: () => DateTime.utc(2026, 1, 1, 9));
  OnboardingModel(OnboardingFlow(), UserPreferences both ''); FlashcardModel(FSRSScheduler(), clock: same) loaded via
  FlashcardController operation('load', <two test Flashcards>); real controllers (setModel); the three views; pump
  `MaterialApp(home: AppFlowShell(...))`; return a record with the three models and three controllers.
- Drive state ONLY through the controllers' operation(...) calls (not by tapping), then `await tester.pump();`.
  Sign in: authController.operation('signIn', (email: 'ana@example.com', password: 'secret1')).
  Complete onboarding: operation('selectLanguage', 'es'), ('next'), ('next'), ('complete') with a pump after each.
- Assertions use find.byType(AuthSessionView) / find.byType(OnboardingView) / find.byType(FlashcardView) (findsOneWidget / findsNothing).
- S1: initial -> AuthSessionView only.
- S2: sign in -> OnboardingView only.
- S3: sign in, complete onboarding -> FlashcardView only.
- S4: sign in, complete onboarding, authController.operation('signOut') -> AuthSessionView only; sign in again -> FlashcardView only; onboardingModel.isCompleted() still true.

## Verification (run these yourself; fix only the 3 allowed files)
1. `flutter analyze` -> No issues found.
2. `flutter test test/widget/app_flow_shell_smoke_test.dart` -> All tests passed (4).
3. `bash scripts/guards/guard_mvc_boundaries.sh` -> passes.
4. `grep -c "operation(" lib/src/view/app_flow_shell.dart` -> 0.
5. `git status --short` -> exactly ` M lib/main.dart`, `?? lib/src/view/app_flow_shell.dart`, `?? test/widget/app_flow_shell_smoke_test.dart`
   (plus `?? packets/14g_app_flow_shell_view.md`).

## Report (final message, one block)
`14g REPORT: analyze=<result> tests=<passed>/<total> guard=<pass|fail> shell_operation_calls=<n> files=<list>`

## CRITICAL REQUIREMENTS (repeat)
Only the 3 listed files; no deletions; no git writes, no freeze, no run_verify. Shell is not a View, reads two getters only,
calls no operation( and no mutator. No API changes. No pumpAndSettle.
