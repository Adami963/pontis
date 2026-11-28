import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/auth_session_controller.dart';
import 'package:pontis/src/controller/fill_in_blank_controller.dart';
import 'package:pontis/src/controller/flashcard_controller.dart';
import 'package:pontis/src/controller/onboarding_controller.dart';
import 'package:pontis/src/controller/user_progress_controller.dart';
import 'package:pontis/src/model/auth/account_deletion_service.dart';
import 'package:pontis/src/model/auth/auth_service.dart';
import 'package:pontis/src/model/auth/auth_session_model.dart';
import 'package:pontis/src/model/fillinblank/answer_checker.dart';
import 'package:pontis/src/model/fillinblank/fill_in_blank_model.dart';
import 'package:pontis/src/model/flashcard/flashcard_model.dart';
import 'package:pontis/src/model/flashcard/fsrs_scheduler.dart';
import 'package:pontis/src/model/onboarding/onboarding_flow.dart';
import 'package:pontis/src/model/onboarding/onboarding_model.dart';
import 'package:pontis/src/model/progress/completion_rules_engine.dart';
import 'package:pontis/src/model/progress/curriculum_outline.dart';
import 'package:pontis/src/model/progress/progress_sync_service.dart';
import 'package:pontis/src/model/progress/sync_queue_manager.dart';
import 'package:pontis/src/model/progress/user_progress_model.dart';
import 'package:pontis/src/view/app_flow_shell.dart';
import 'package:pontis/src/view/auth_session_view.dart';
import 'package:pontis/src/view/fill_in_blank_view.dart';
import 'package:pontis/src/view/flashcard_view.dart';
import 'package:pontis/src/view/onboarding_view.dart';

class _FakeAuthService implements AuthService {
  AuthResult _authResult(String email) => (
        user: User(
          id: 'u1',
          email: email,
          displayName: email.split('@').first,
          createdAt: DateTime.utc(2026, 3, 1),
        ),
        session: Session(
          token: 'tok-1',
          expiresAt: DateTime.utc(2027, 3, 1),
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

class _FakeDeletionService implements AccountDeletionService {
  @override
  Future<void> eraseAccount(String userId) async {}
}

class _InstantFakeProgressSyncService implements ProgressSyncService {
  @override
  Future<void> pushRecords(List<SyncQueueItem> items) async {}
}

class _SpyUserProgressController extends UserProgressController {
  final List<(String action, dynamic parameter)> calls =
      <(String action, dynamic parameter)>[];

  @override
  void operation(String action, [dynamic parameter]) {
    calls.add((action, parameter));
    super.operation(action, parameter);
  }
}

const CurriculumOutline _testOutline = CurriculumOutline(
  modules: <OutlineModule>[
    OutlineModule(
      id: 'm1',
      languageCode: 'es',
      title: 'Spanish 1',
      testId: 't1',
      lessons: <OutlineLesson>[
        OutlineLesson(
          id: 'l1',
          classes: <OutlineClass>[
            OutlineClass(id: 'c1', classType: 'flashcard', itemCount: 3),
          ],
        ),
      ],
    ),
  ],
);

const List<Flashcard> _testCards = <Flashcard>[
  Flashcard(id: 'c1', frontText: 'Hola', backText: 'Hello', audioUrl: ''),
  Flashcard(id: 'c2', frontText: 'Gracias', backText: 'Thank you', audioUrl: ''),
];

const List<FillInBlankItem> _testExercises = <FillInBlankItem>[
  (
    exercise: FillInBlankExercise(
      id: 'smoke-ex-1',
      prompt: 'Complete the sentence',
      hint: 'beber, 1st person singular',
      sentence: Sentence(
        text: 'Yo ___ agua',
        translation: 'I drink water',
        languageCode: 'es',
        blanks: <Blank>[Blank(position: 1, correctAnswer: 'bebo')],
      ),
    ),
    wordBank: <WordTile>[
      WordTile(id: 'smoke-ex-1-bebo', text: 'bebo'),
      WordTile(id: 'smoke-ex-1-como', text: 'como', isDistractor: true),
    ],
  ),
];

Future<
    ({
      AuthSessionModel authModel,
      OnboardingModel onboardingModel,
      FlashcardModel flashcardModel,
      AuthSessionController authController,
      OnboardingController onboardingController,
      FlashcardController flashcardController,
      UserProgressModel progressModel,
      _SpyUserProgressController progressController,
      FillInBlankModel fillInBlankModel,
      FillInBlankController fillInBlankController,
    })> _pumpShell(
  WidgetTester tester, {
  required bool withProgress,
  required bool withFillInBlank,
}) async {
  DateTime fixedClock() => DateTime.utc(2026, 3, 1);

  final AuthSessionModel authModel = AuthSessionModel(
    _FakeAuthService(),
    _FakeDeletionService(),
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

  final UserProgressModel progressModel = UserProgressModel(
    CompletionRulesEngine(),
    SyncQueueManager(_InstantFakeProgressSyncService()),
    _testOutline,
    clock: fixedClock,
  );
  final _SpyUserProgressController progressController =
      _SpyUserProgressController()..setModel(progressModel);

  final FillInBlankModel fillInBlankModel = FillInBlankModel(AnswerChecker());
  final FillInBlankController fillInBlankController = FillInBlankController()
    ..setModel(fillInBlankModel);
  final FillInBlankView fillInBlankView = FillInBlankView(
    controller: fillInBlankController,
    model: fillInBlankModel,
    exercises: _testExercises,
  );

  await tester.pumpWidget(
    MaterialApp(
      home: AppFlowShell(
        authModel: authModel,
        onboardingModel: onboardingModel,
        authView: authView,
        onboardingView: onboardingView,
        flashcardView: flashcardView,
        progressController: withProgress ? progressController : null,
        progressModel: withProgress ? progressModel : null,
        outline: withProgress ? _testOutline : null,
        fillInBlankView: withFillInBlank ? fillInBlankView : null,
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
    progressModel: progressModel,
    progressController: progressController,
    fillInBlankModel: fillInBlankModel,
    fillInBlankController: fillInBlankController,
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
  group('CONTRACT-FB12', () {
    testWidgets(
      'CONTRACT-FB12: without progress wiring, the Fill in the Blank button is shown',
      (WidgetTester tester) async {
        final h = await _pumpShell(
          tester,
          withProgress: false,
          withFillInBlank: true,
        );

        await _signIn(tester, h.authController);
        await _completeOnboarding(tester, h.onboardingController);

        expect(find.byKey(const Key('nav_fill_in_blank')), findsOneWidget);
        expect(find.byKey(const Key('nav_progress')), findsNothing);
      },
    );

    testWidgets(
      'CONTRACT-FB12: tapping Fill in the Blank opens the exercise screen and back returns',
      (WidgetTester tester) async {
        final h = await _pumpShell(
          tester,
          withProgress: false,
          withFillInBlank: true,
        );

        await _signIn(tester, h.authController);
        await _completeOnboarding(tester, h.onboardingController);

        await tester.tap(find.byKey(const Key('nav_fill_in_blank')));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(find.byKey(const Key('fib_counter')), findsOneWidget);
        expect(find.text('Exercise 1 of 1'), findsOneWidget);

        await tester.pageBack();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(find.byKey(const Key('fib_counter')), findsNothing);
        expect(find.byKey(const Key('nav_fill_in_blank')), findsOneWidget);
      },
    );

    testWidgets(
      'CONTRACT-FB12: with progress wiring, both nav buttons are shown',
      (WidgetTester tester) async {
        final h = await _pumpShell(
          tester,
          withProgress: true,
          withFillInBlank: true,
        );

        await _signIn(tester, h.authController);
        await _completeOnboarding(tester, h.onboardingController);

        expect(find.byKey(const Key('nav_progress')), findsOneWidget);
        expect(find.byKey(const Key('nav_fill_in_blank')), findsOneWidget);
      },
    );
  });
}
