import 'package:flutter/material.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/auth_session_controller.dart';
import 'package:pontis/src/controller/fill_in_blank_controller.dart';
import 'package:pontis/src/controller/fill_in_blank_progress_bridge.dart';
import 'package:pontis/src/controller/flashcard_controller.dart';
import 'package:pontis/src/controller/flashcard_progress_bridge.dart';
import 'package:pontis/src/controller/onboarding_controller.dart';
import 'package:pontis/src/controller/pronunciation_progress_bridge.dart';
import 'package:pontis/src/controller/speech_evaluation_controller.dart';
import 'package:pontis/src/controller/test_progress_bridge.dart';
import 'package:pontis/src/controller/test_scoring_controller.dart';
import 'package:pontis/src/controller/user_progress_controller.dart';
import 'package:pontis/src/data/demo/demo_curriculum_outline.dart';
import 'package:pontis/src/data/demo/demo_fill_in_blank_set.dart';
import 'package:pontis/src/data/demo/demo_module_test.dart';
import 'package:pontis/src/data/demo/demo_progress_sync_service.dart';
import 'package:pontis/src/data/demo/demo_pronunciation_set.dart';
import 'package:pontis/src/data/demo/demo_speech_engine.dart';
import 'package:pontis/src/data/demo/in_memory_demo_auth_service.dart';
import 'package:pontis/src/model/auth/auth_session_model.dart';
import 'package:pontis/src/model/fillinblank/answer_checker.dart';
import 'package:pontis/src/model/fillinblank/fill_in_blank_model.dart';
import 'package:pontis/src/model/flashcard/flashcard_model.dart';
import 'package:pontis/src/model/flashcard/fsrs_scheduler.dart';
import 'package:pontis/src/model/onboarding/onboarding_flow.dart';
import 'package:pontis/src/model/onboarding/onboarding_model.dart';
import 'package:pontis/src/model/progress/completion_rules_engine.dart';
import 'package:pontis/src/model/progress/sync_queue_manager.dart';
import 'package:pontis/src/model/progress/user_progress_model.dart';
import 'package:pontis/src/model/pronunciation/azure_pronunciation_assessor.dart';
import 'package:pontis/src/model/pronunciation/speech_evaluation_model.dart';
import 'package:pontis/src/model/test/test_scoring_model.dart';
import 'package:pontis/src/view/app_flow_shell.dart';
import 'package:pontis/src/view/auth_session_view.dart';
import 'package:pontis/src/view/fill_in_blank_view.dart';
import 'package:pontis/src/view/flashcard_view.dart';
import 'package:pontis/src/view/onboarding_view.dart';
import 'package:pontis/src/view/speech_evaluation_view.dart';
import 'package:pontis/src/view/test_scoring_view.dart';

/// TEMPORARY demo deck (Phase 6, Component 1). Replace when a real content
/// source exists (getDueCards and Supabase loading are deferred).
const List<Flashcard> _demoDeck = <Flashcard>[
  Flashcard(id: 'demo-1', frontText: 'Hola', backText: 'Hello', audioUrl: ''),
  Flashcard(id: 'demo-2', frontText: 'Gracias', backText: 'Thank you', audioUrl: ''),
  Flashcard(id: 'demo-3', frontText: 'Por favor', backText: 'Please', audioUrl: ''),
];

/// Phase 6 Components 1, 2, 3, 4, 5, and 6 flow: auth -> onboarding ->
/// flashcards + fill-in-the-blank (Component 2) + pronunciation (Component 3) +
/// module test (Component 4) + progress dashboard; uses DEMO ONLY auth,
/// speech, and progress backends until Supabase exists (OV5, W4, WR5).
void main() {
  final InMemoryDemoAuthService demoAuth = InMemoryDemoAuthService();
  final AuthSessionModel authModel = AuthSessionModel(demoAuth, demoAuth);
  final AuthSessionController authController = AuthSessionController()
    ..setModel(authModel);
  final AuthSessionView authView = AuthSessionView(
    controller: authController,
    model: authModel,
  );
  authController.setView(authView);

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
  onboardingController.setView(onboardingView);

  final FlashcardModel flashcardModel = FlashcardModel(FSRSScheduler());
  final FlashcardController flashcardController = FlashcardController()
    ..setModel(flashcardModel);
  flashcardController.operation('load', _demoDeck);
  final FlashcardView flashcardView = FlashcardView(
    controller: flashcardController,
    model: flashcardModel,
  );
  flashcardController.setView(flashcardView);

  final CompletionRulesEngine engine = CompletionRulesEngine();
  final SyncQueueManager syncQueue = SyncQueueManager(DemoProgressSyncService());
  final UserProgressModel progressModel = UserProgressModel(
    engine,
    syncQueue,
    demoCurriculumOutline,
  );
  final UserProgressController progressController = UserProgressController()
    ..setModel(progressModel);
  FlashcardProgressBridge(
    flashcardModel: flashcardModel,
    progressController: progressController,
    progressModel: progressModel,
    classId: 'c-es-1',
  );

  // DEMO ONLY: fill-in-the-blank set c-es-2 (Phase 6 Component 2, FW5).
  final FillInBlankModel fillInBlankModel = FillInBlankModel(AnswerChecker());
  final FillInBlankController fillInBlankController = FillInBlankController()
    ..setModel(fillInBlankModel);
  final FillInBlankView fillInBlankView = FillInBlankView(
    controller: fillInBlankController,
    model: fillInBlankModel,
    exercises: demoFillInBlankSet(),
  );
  fillInBlankController.setView(fillInBlankView);
  FillInBlankProgressBridge(
    fillInBlankModel: fillInBlankModel,
    progressController: progressController,
    progressModel: progressModel,
    classId: demoFillInBlankClassId,
  );

  // DEMO ONLY: pronunciation set c-es-3 (Phase 6 Component 3, WR5).
  late final SpeechEvaluationModel speechModel;
  String currentPhrase() => speechModel.getExercise()?.phrase ?? '';
  final DemoSpeechEngine demoSpeechEngine = DemoSpeechEngine(
    currentPhrase: currentPhrase,
    latency: const Duration(milliseconds: 400),
  );
  speechModel = SpeechEvaluationModel(
    demoSpeechEngine,
    AzurePronunciationAssessor('https://assessor.invalid'), // never called (PR1)
    capture: DemoAudioCapture(
      currentPhrase: currentPhrase,
      denyFirstStartForPhrase: demoPronunciationSet()[3].phrase,
    ),
    transcriber: demoSpeechEngine,
  );
  final SpeechEvaluationController speechController =
      SpeechEvaluationController()..setModel(speechModel);
  final SpeechEvaluationView speechView = SpeechEvaluationView(
    controller: speechController,
    model: speechModel,
    exercises: demoPronunciationSet(),
  );
  speechController.setView(speechView);
  PronunciationProgressBridge(
    speechModel: speechModel,
    progressController: progressController,
    progressModel: progressModel,
    classId: demoPronunciationClassId,
  );

  // DEMO ONLY: module test t-es-1 (Phase 6 Component 4, MW2/GW6).
  final TestScoringModel testModel =
      TestScoringModel(prerequisiteCheck: progressModel.getTestLock);
  final TestScoringController testController = TestScoringController()
    ..setModel(testModel);
  final TestScoringView testView = TestScoringView(
    controller: testController,
    model: testModel,
    test: demoModuleTest(),
    userIdProvider: () => authModel.getCurrentUser()?.id ?? '',
  );
  testController.setView(testView);
  TestProgressBridge(
    testModel: testModel,
    progressController: progressController,
    progressModel: progressModel,
  );

  runApp(
    MaterialApp(
      title: 'Pontis',
      home: AppFlowShell(
        authModel: authModel,
        onboardingModel: onboardingModel,
        authView: authView,
        onboardingView: onboardingView,
        flashcardView: flashcardView,
        progressController: progressController,
        progressModel: progressModel,
        outline: demoCurriculumOutline,
        fillInBlankView: fillInBlankView,
        pronunciationView: speechView,
        moduleTestView: testView,
      ),
    ),
  );
}
