import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/auth_session_controller.dart';
import 'package:pontis/src/controller/flashcard_controller.dart';
import 'package:pontis/src/controller/onboarding_controller.dart';
import 'package:pontis/src/model/auth/account_deletion_service.dart';
import 'package:pontis/src/model/auth/auth_service.dart';
import 'package:pontis/src/model/auth/auth_session_model.dart';
import 'package:pontis/src/model/flashcard/flashcard_model.dart';
import 'package:pontis/src/model/flashcard/fsrs_scheduler.dart';
import 'package:pontis/src/model/onboarding/onboarding_flow.dart';
import 'package:pontis/src/model/onboarding/onboarding_model.dart';
import 'package:pontis/src/view/app_flow_shell.dart';
import 'package:pontis/src/view/auth_session_view.dart';
import 'package:pontis/src/view/flashcard_view.dart';
import 'package:pontis/src/view/onboarding_view.dart';

class FakeAuthService implements AuthService {
  AuthResult _authResult(String email) => (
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
  Future<AuthResult> signUp(String email, String password) async =>
      _authResult(email);

  @override
  Future<AuthResult> signIn(String email, String password) async =>
      _authResult(email);

  @override
  Future<void> signOut() async {}

  @override
  Future<void> resetPassword(String email) async {}
}

class FakeDeletionService implements AccountDeletionService {
  @override
  Future<void> eraseAccount(String userId) async {}
}

const List<Flashcard> _testCards = <Flashcard>[
  Flashcard(id: 'c1', frontText: 'Hola', backText: 'Hello', audioUrl: ''),
  Flashcard(id: 'c2', frontText: 'Gracias', backText: 'Thank you', audioUrl: ''),
];

Future<
    ({
      AuthSessionModel authModel,
      OnboardingModel onboardingModel,
      FlashcardModel flashcardModel,
      AuthSessionController authController,
      OnboardingController onboardingController,
      FlashcardController flashcardController,
    })> _pumpShell(WidgetTester tester) async {
  DateTime fixedClock() => DateTime.utc(2026, 1, 1, 9);

  final AuthSessionModel authModel = AuthSessionModel(
    FakeAuthService(),
    FakeDeletionService(),
    clock: fixedClock,
  );
  final AuthSessionController authController = AuthSessionController()
    ..setModel(authModel);
  final AuthSessionView authView = AuthSessionView(
    controller: authController,
    model: authModel,
  );

  final OnboardingModel onboardingModel = OnboardingModel(
    OnboardingFlow(),
    const UserPreferences(selectedLanguageCode: '', experienceLevel: ''),
  );
  final OnboardingController onboardingController = OnboardingController()
    ..setModel(onboardingModel);
  final OnboardingView onboardingView = OnboardingView(
    controller: onboardingController,
    model: onboardingModel,
  );

  final FlashcardModel flashcardModel = FlashcardModel(
    FSRSScheduler(),
    clock: fixedClock,
  );
  final FlashcardController flashcardController = FlashcardController()
    ..setModel(flashcardModel);
  flashcardController.operation('load', _testCards);
  final FlashcardView flashcardView = FlashcardView(
    controller: flashcardController,
    model: flashcardModel,
  );

  await tester.pumpWidget(
    MaterialApp(
      home: AppFlowShell(
        authModel: authModel,
        onboardingModel: onboardingModel,
        authView: authView,
        onboardingView: onboardingView,
        flashcardView: flashcardView,
      ),
    ),
  );

  return (
    authModel: authModel,
    onboardingModel: onboardingModel,
    flashcardModel: flashcardModel,
    authController: authController,
    onboardingController: onboardingController,
    flashcardController: flashcardController,
  );
}

Future<void> _signIn(
  WidgetTester tester,
  AuthSessionController authController,
) async {
  authController.operation(
    'signIn',
    (email: 'ana@example.com', password: 'secret1'),
  );
  await tester.pump();
}

Future<void> _completeOnboarding(
  WidgetTester tester,
  OnboardingController onboardingController,
) async {
  onboardingController.operation('selectLanguage', 'es');
  await tester.pump();
  onboardingController.operation('next');
  await tester.pump();
  onboardingController.operation('next');
  await tester.pump();
  onboardingController.operation('complete');
  await tester.pump();
}

void main() {
  testWidgets(
    'SRS-3.2.5.2-SR-1: Signed out shows AuthSessionView only',
    (WidgetTester tester) async {
      await _pumpShell(tester);

      expect(find.byType(AuthSessionView), findsOneWidget);
      expect(find.byType(OnboardingView), findsNothing);
      expect(find.byType(FlashcardView), findsNothing);
    },
  );

  testWidgets(
    'SRS-3.2.5.2-SR-2: Successful signIn routes to OnboardingView only',
    (WidgetTester tester) async {
      final h = await _pumpShell(tester);

      await _signIn(tester, h.authController);

      expect(find.byType(AuthSessionView), findsNothing);
      expect(find.byType(OnboardingView), findsOneWidget);
      expect(find.byType(FlashcardView), findsNothing);
    },
  );

  testWidgets(
    'SRS-3.2.5.2-SR-3: Completing onboarding routes to FlashcardView only',
    (WidgetTester tester) async {
      final h = await _pumpShell(tester);

      await _signIn(tester, h.authController);
      await _completeOnboarding(tester, h.onboardingController);

      expect(find.byType(AuthSessionView), findsNothing);
      expect(find.byType(OnboardingView), findsNothing);
      expect(find.byType(FlashcardView), findsOneWidget);
    },
  );

  testWidgets(
    'SRS-3.2.5.3-UL-1: SignOut after completion returns to AuthSessionView and next signIn skips onboarding',
    (WidgetTester tester) async {
      final h = await _pumpShell(tester);

      await _signIn(tester, h.authController);
      await _completeOnboarding(tester, h.onboardingController);

      h.authController.operation('signOut');
      await tester.pump();

      expect(find.byType(AuthSessionView), findsOneWidget);
      expect(find.byType(OnboardingView), findsNothing);
      expect(find.byType(FlashcardView), findsNothing);

      await _signIn(tester, h.authController);

      expect(find.byType(AuthSessionView), findsNothing);
      expect(find.byType(OnboardingView), findsNothing);
      expect(find.byType(FlashcardView), findsOneWidget);
      expect(h.onboardingModel.isCompleted(), isTrue);
    },
  );
}
