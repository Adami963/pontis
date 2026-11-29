import 'package:flutter/material.dart' hide View;
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/user_progress_controller.dart';
import 'package:pontis/src/model/auth/auth_session_model.dart';
import 'package:pontis/src/model/onboarding/onboarding_model.dart';
import 'package:pontis/src/model/progress/curriculum_outline.dart';
import 'package:pontis/src/model/progress/user_progress_model.dart';
import 'package:pontis/src/view/auth_session_view.dart';
import 'package:pontis/src/view/fill_in_blank_view.dart';
import 'package:pontis/src/view/flashcard_view.dart';
import 'package:pontis/src/view/onboarding_view.dart';
import 'package:pontis/src/view/speech_evaluation_view.dart';
import 'package:pontis/src/view/test_scoring_view.dart';
import 'package:pontis/src/view/user_progress_view.dart';

/// Top-level router for Components 5 and 6 (SRS 3.2.5.2 SR-1..3, 3.2.6.2 SR-2).
///
/// NOT an MVC View: it observes [AuthSessionModel] and [OnboardingModel] to
/// choose which constructor-injected View to show. When progress parameters
/// are provided, its ONLY dispatch is the progress `'load'` (W2) and it hosts
/// the My Progress navigation (W1).
///
/// Onboarding completion is per app run (OV4; per-user persistence deferred).
class AppFlowShell extends StatefulWidget {
  final AuthSessionModel authModel;
  final OnboardingModel onboardingModel;
  final AuthSessionView authView;
  final OnboardingView onboardingView;
  final FlashcardView flashcardView;
  final UserProgressController? progressController;
  final UserProgressModel? progressModel;
  final CurriculumOutline? outline;
  final FillInBlankView? fillInBlankView;
  final SpeechEvaluationView? pronunciationView;
  final TestScoringView? moduleTestView;

  /// Creates an [AppFlowShell] routing between [authView], [onboardingView],
  /// and [flashcardView] based on [authModel] and [onboardingModel], with
  /// optional progress wiring via [progressController], [progressModel], and
  /// [outline], optional fill-in-the-blank navigation via
  /// [fillInBlankView], optional pronunciation navigation via
  /// [pronunciationView], and optional module test navigation via
  /// [moduleTestView].
  const AppFlowShell({
    super.key,
    required this.authModel,
    required this.onboardingModel,
    required this.authView,
    required this.onboardingView,
    required this.flashcardView,
    this.progressController,
    this.progressModel,
    this.outline,
    this.fillInBlankView,
    this.pronunciationView,
    this.moduleTestView,
  });

  @override
  State<AppFlowShell> createState() => _AppFlowShellState();
}

class _AppFlowShellState extends State<AppFlowShell> implements ModelListener {
  bool get _progressEnabled =>
      widget.progressController != null &&
      widget.progressModel != null &&
      widget.outline != null;

  @override
  void initState() {
    super.initState();
    widget.authModel.addModelListener(this);
    widget.onboardingModel.addModelListener(this);
    _maybeLoadProgress();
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

  void _maybeLoadProgress() {
    if (!_progressEnabled) return;
    if (!widget.authModel.isAuthenticated()) return;
    if (!widget.onboardingModel.isCompleted()) return;
    final User? user = widget.authModel.getCurrentUser();
    if (user == null) return;
    widget.progressController!.operation('load', user.id);
  }

  void _openProgress() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => UserProgressView(
          controller: widget.progressController!,
          model: widget.progressModel!,
          outline: widget.outline!,
        ),
      ),
    );
  }

  void _openFillInBlank() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => widget.fillInBlankView!,
      ),
    );
  }

  void _openPronunciation() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => widget.pronunciationView!,
      ),
    );
  }

  void _openModuleTest() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => widget.moduleTestView!,
      ),
    );
  }

  @override
  void modelChanged(ModelEvent event) {
    _maybeLoadProgress();
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.authModel.isAuthenticated()) return widget.authView;
    if (!widget.onboardingModel.isCompleted()) return widget.onboardingView;
    if (!_progressEnabled &&
        widget.fillInBlankView == null &&
        widget.pronunciationView == null &&
        widget.moduleTestView == null) {
      return widget.flashcardView;
    }
    return Material(
      child: Column(
        children: <Widget>[
          Expanded(child: widget.flashcardView),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                if (_progressEnabled)
                  OutlinedButton(
                    key: const Key('nav_progress'),
                    onPressed: _openProgress,
                    child: const Text('My Progress'),
                  ),
                if (widget.fillInBlankView != null)
                  OutlinedButton(
                    key: const Key('nav_fill_in_blank'),
                    onPressed: _openFillInBlank,
                    child: const Text('Fill in the Blank'),
                  ),
                if (widget.pronunciationView != null)
                  OutlinedButton(
                    key: const Key('nav_pronunciation'),
                    onPressed: _openPronunciation,
                    child: const Text('Pronunciation'),
                  ),
                if (widget.moduleTestView != null)
                  OutlinedButton(
                    key: const Key('nav_module_test'),
                    onPressed: _openModuleTest,
                    child: const Text('Module Test'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
