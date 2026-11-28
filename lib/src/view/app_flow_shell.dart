import 'package:flutter/material.dart' hide View;
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/model/auth/auth_session_model.dart';
import 'package:pontis/src/model/onboarding/onboarding_model.dart';
import 'package:pontis/src/view/auth_session_view.dart';
import 'package:pontis/src/view/flashcard_view.dart';
import 'package:pontis/src/view/onboarding_view.dart';

/// Top-level router for Component 5 (SRS 3.2.5.2 SR-1..3).
///
/// NOT an MVC View: it renders no controls and dispatches no actions; it only
/// observes [AuthSessionModel] and [OnboardingModel] and chooses which
/// constructor-injected View to show.
///
/// Onboarding completion is per app run (OV4; per-user persistence deferred).
class AppFlowShell extends StatefulWidget {
  final AuthSessionModel authModel;
  final OnboardingModel onboardingModel;
  final AuthSessionView authView;
  final OnboardingView onboardingView;
  final FlashcardView flashcardView;

  /// Creates an [AppFlowShell] routing between [authView], [onboardingView],
  /// and [flashcardView] based on [authModel] and [onboardingModel].
  const AppFlowShell({
    super.key,
    required this.authModel,
    required this.onboardingModel,
    required this.authView,
    required this.onboardingView,
    required this.flashcardView,
  });

  @override
  State<AppFlowShell> createState() => _AppFlowShellState();
}

class _AppFlowShellState extends State<AppFlowShell> implements ModelListener {
  @override
  void initState() {
    super.initState();
    widget.authModel.addModelListener(this);
    widget.onboardingModel.addModelListener(this);
  }

  @override
  void didUpdateWidget(covariant AppFlowShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.authModel, widget.authModel)) {
      oldWidget.authModel.removeModelListener(this);
      widget.authModel.addModelListener(this);
    }
    if (!identical(oldWidget.onboardingModel, widget.onboardingModel)) {
      oldWidget.onboardingModel.removeModelListener(this);
      widget.onboardingModel.addModelListener(this);
    }
  }

  @override
  void dispose() {
    widget.authModel.removeModelListener(this);
    widget.onboardingModel.removeModelListener(this);
    super.dispose();
  }

  @override
  void modelChanged(ModelEvent event) {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.authModel.isAuthenticated()) return widget.authView;
    if (!widget.onboardingModel.isCompleted()) return widget.onboardingView;
    return widget.flashcardView;
  }
}
