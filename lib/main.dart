import 'package:flutter/material.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/auth_session_controller.dart';
import 'package:pontis/src/controller/flashcard_controller.dart';
import 'package:pontis/src/controller/onboarding_controller.dart';
import 'package:pontis/src/data/demo/in_memory_demo_auth_service.dart';
import 'package:pontis/src/model/auth/auth_session_model.dart';
import 'package:pontis/src/model/flashcard/flashcard_model.dart';
import 'package:pontis/src/model/flashcard/fsrs_scheduler.dart';
import 'package:pontis/src/model/onboarding/onboarding_flow.dart';
import 'package:pontis/src/model/onboarding/onboarding_model.dart';
import 'package:pontis/src/view/app_flow_shell.dart';
import 'package:pontis/src/view/auth_session_view.dart';
import 'package:pontis/src/view/flashcard_view.dart';
import 'package:pontis/src/view/onboarding_view.dart';

/// TEMPORARY demo deck (Phase 6, Component 1). Replace when a real content
/// source exists (getDueCards and Supabase loading are deferred).
const List<Flashcard> _demoDeck = <Flashcard>[
  Flashcard(id: 'demo-1', frontText: 'Hola', backText: 'Hello', audioUrl: ''),
  Flashcard(id: 'demo-2', frontText: 'Gracias', backText: 'Thank you', audioUrl: ''),
  Flashcard(id: 'demo-3', frontText: 'Por favor', backText: 'Please', audioUrl: ''),
];

/// Phase 6 Component 5 flow auth -> onboarding -> flashcards; uses the
/// DEMO ONLY in-memory auth backend until Supabase exists (OV5).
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

  runApp(
    MaterialApp(
      title: 'Pontis',
      home: AppFlowShell(
        authModel: authModel,
        onboardingModel: onboardingModel,
        authView: authView,
        onboardingView: onboardingView,
        flashcardView: flashcardView,
      ),
    ),
  );
}
