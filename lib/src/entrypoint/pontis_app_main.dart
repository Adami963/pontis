import 'package:flutter/widgets.dart';
import 'package:pontis/src/model/auth/account_deletion_service.dart';
import 'package:pontis/src/model/auth/auth_service.dart';
import 'package:pontis/src/model/auth/auth_session_model.dart';
import 'package:pontis/src/model/fillinblank/fill_in_blank_model.dart';
import 'package:pontis/src/model/flashcard/flashcard_model.dart';
import 'package:pontis/src/model/onboarding/onboarding_model.dart';
import 'package:pontis/src/model/progress/progress_sync_service.dart';
import 'package:pontis/src/model/progress/user_progress_model.dart';
import 'package:pontis/src/model/pronunciation/speech_evaluation_model.dart';
import 'package:pontis/src/model/test/test_scoring_model.dart';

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
    throw UnimplementedError('Pending implementation.');
  }

  /// Entry point for the Pontis application: runs `build()` with the default
  /// [PontisAppConfig] and passes its [PontisAppWiring.app] to `runApp`.
  /// [args] is currently unused.
  static void main(List<String> args) {
    throw UnimplementedError('Pending implementation.');
  }
}
