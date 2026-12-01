import 'package:flutter/material.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/account_purge_bridge.dart';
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
import 'package:pontis/src/model/progress/progress_sync_service.dart';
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
  Flashcard(
    id: 'demo-2',
    frontText: 'Gracias',
    backText: 'Thank you',
    audioUrl: '',
  ),
  Flashcard(
    id: 'demo-3',
    frontText: 'Por favor',
    backText: 'Please',
    audioUrl: '',
  ),
];

/// Overrides for [PontisAppMain.build] (Phase 7 ruling R3).
///
/// Every field is optional. The defaults reproduce the DEMO ONLY wiring that
/// `lib/main.dart` used at the end of Phase 6, so `PontisAppMain.build()`
/// with no arguments builds the same app.
class PontisAppConfig {
  /// Delay of the default in-memory DEMO auth service (600 ms in Phase 6).
  final Duration authDelay;

  /// Auth service; when null, an in-memory DEMO service using [authDelay].
  final AuthService? authService;

  /// Account deletion service; when null, the same object as the auth
  /// service if it implements [AccountDeletionService], else the DEMO one.
  final AccountDeletionService? deletionService;

  /// Progress sync service; when null, the DEMO service with
  /// [syncFailFirstPushes] simulated network failures.
  final ProgressSyncService? progressSyncService;

  /// Simulated failures of the default DEMO sync service (1 in Phase 6).
  final int syncFailFirstPushes;

  /// Latency of the DEMO speech engine (400 ms in Phase 6).
  final Duration speechLatency;

  /// Index in the DEMO pronunciation set whose first recording start is
  /// denied as a simulated microphone failure (3 in Phase 6); null = never.
  final int? denyFirstMicStartAtPhraseIndex;

  /// Clock passed to every model constructor that accepts one; when null,
  /// each model keeps its own default.
  final DateTime Function()? clock;

  /// Creates a [PontisAppConfig]; all defaults match Phase 6 `main.dart`.
  const PontisAppConfig({
    this.authDelay = const Duration(milliseconds: 600),
    this.authService,
    this.deletionService,
    this.progressSyncService,
    this.syncFailFirstPushes = 1,
    this.speechLatency = const Duration(milliseconds: 400),
    this.denyFirstMicStartAtPhraseIndex = 3,
    this.clock,
  });
}

/// The wired application returned by [PontisAppMain.build].
///
/// [app] is the root widget passed to `runApp`. The models are exposed so
/// tests can assert on state through getters; callers must not call model
/// mutators (all input goes through the views and controllers).
class PontisAppWiring {
  /// Root widget (a `MaterialApp` hosting `AppFlowShell`).
  final Widget app;

  /// Component 5 auth model.
  final AuthSessionModel authModel;

  /// Component 5 onboarding model.
  final OnboardingModel onboardingModel;

  /// Component 1 flashcard model.
  final FlashcardModel flashcardModel;

  /// Component 2 fill-in-the-blank model.
  final FillInBlankModel fillInBlankModel;

  /// Component 3 pronunciation model.
  final SpeechEvaluationModel speechModel;

  /// Component 4 module test model.
  final TestScoringModel testModel;

  /// Component 6 progress model.
  final UserProgressModel progressModel;

  /// Creates a [PontisAppWiring].
  const PontisAppWiring({
    required this.app,
    required this.authModel,
    required this.onboardingModel,
    required this.flashcardModel,
    required this.fillInBlankModel,
    required this.speechModel,
    required this.testModel,
    required this.progressModel,
  });
}

/// Application entry point configuring and executing John Hunt MVC startup wiring.
class PontisAppMain {
  /// Builds the complete Pontis app (models, controllers, views, progress
  /// bridges and `AppFlowShell`) using [config] for injectable parts.
  ///
  /// Follows the John Hunt MVC Startup Wiring Sequence: model, controller,
  /// controller.setModel, view, controller.setView, view registers on model.
  ///
  /// Throws [ArgumentError] if [PontisAppConfig.denyFirstMicStartAtPhraseIndex]
  /// is not null and not a valid index of the DEMO pronunciation set.
  /// Throws [ArgumentError] if [PontisAppConfig.syncFailFirstPushes] is negative.
  static PontisAppWiring build([PontisAppConfig config = const PontisAppConfig()]) {
    if (config.syncFailFirstPushes < 0) {
      throw ArgumentError.value(
        config.syncFailFirstPushes,
        'syncFailFirstPushes',
        'Must be non-negative.',
      );
    }
    final List<PronunciationExercise> pronunciationSet = demoPronunciationSet();
    final int? denyIndex = config.denyFirstMicStartAtPhraseIndex;
    if (denyIndex != null &&
        (denyIndex < 0 || denyIndex >= pronunciationSet.length)) {
      throw ArgumentError.value(
        denyIndex,
        'denyFirstMicStartAtPhraseIndex',
        'Must be a valid index into demoPronunciationSet().',
      );
    }

    late final InMemoryDemoAuthService demoAuth = InMemoryDemoAuthService(
      delay: config.authDelay,
    );
    final AuthService authService = config.authService ?? demoAuth;
    final AccountDeletionService? configuredDeletion = config.deletionService;
    final Object authCandidate = authService;
    final AccountDeletionService deletionService = configuredDeletion ??
        (authCandidate is AccountDeletionService ? authCandidate : demoAuth);
    final AuthSessionModel authModel = AuthSessionModel(
      authService,
      deletionService,
      clock: config.clock,
    );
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

    final FlashcardModel flashcardModel = FlashcardModel(
      FSRSScheduler(),
      clock: config.clock,
    );
    final FlashcardController flashcardController = FlashcardController()
      ..setModel(flashcardModel);
    flashcardController.operation('load', _demoDeck);
    final FlashcardView flashcardView = FlashcardView(
      controller: flashcardController,
      model: flashcardModel,
    );
    flashcardController.setView(flashcardView);

    final CompletionRulesEngine engine = CompletionRulesEngine();
    final ProgressSyncService progressSyncService =
        config.progressSyncService ??
        DemoProgressSyncService(failFirstPushes: config.syncFailFirstPushes);
    final SyncQueueManager syncQueue = SyncQueueManager(progressSyncService);
    final UserProgressModel progressModel = UserProgressModel(
      engine,
      syncQueue,
      demoCurriculumOutline,
      clock: config.clock,
    );
    final UserProgressController progressController = UserProgressController()
      ..setModel(progressModel);
    // ADE-4 local purge after a confirmed account deletion (S-H3).
    AccountPurgeBridge(
      authModel: authModel,
      progressController: progressController,
    );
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
      latency: config.speechLatency,
    );
    final String? denyPhrase =
        denyIndex == null ? null : pronunciationSet[denyIndex].phrase;
    speechModel = SpeechEvaluationModel(
      demoSpeechEngine,
      AzurePronunciationAssessor('https://assessor.invalid'), // never called (PR1)
      capture: DemoAudioCapture(
        currentPhrase: currentPhrase,
        denyFirstStartForPhrase: denyPhrase,
      ),
      transcriber: demoSpeechEngine,
    );
    final SpeechEvaluationController speechController =
        SpeechEvaluationController()..setModel(speechModel);
    final SpeechEvaluationView speechView = SpeechEvaluationView(
      controller: speechController,
      model: speechModel,
      exercises: pronunciationSet,
    );
    speechController.setView(speechView);
    PronunciationProgressBridge(
      speechModel: speechModel,
      progressController: progressController,
      progressModel: progressModel,
      classId: demoPronunciationClassId,
    );

    // DEMO ONLY: module test t-es-1 (Phase 6 Component 4, MW2/GW6).
    final TestScoringModel testModel = TestScoringModel(
      prerequisiteCheck: progressModel.getTestLock,
      clock: config.clock,
    );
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

    final Widget app = MaterialApp(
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
    );

    return PontisAppWiring(
      app: app,
      authModel: authModel,
      onboardingModel: onboardingModel,
      flashcardModel: flashcardModel,
      fillInBlankModel: fillInBlankModel,
      speechModel: speechModel,
      testModel: testModel,
      progressModel: progressModel,
    );
  }

  /// Entry point for the Pontis application: runs `build()` with the default
  /// [PontisAppConfig] and passes its [PontisAppWiring.app] to `runApp`.
  /// [args] is currently unused.
  static void main(List<String> args) {
    runApp(build().app);
  }
}
