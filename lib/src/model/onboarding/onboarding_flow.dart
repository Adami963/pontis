/// State machine tracking the multi-step learner onboarding sequence.
///
/// Ruling O1: step 0 = target language (required), step 1 = experience
/// survey (optional), step 2 = curriculum structure introduction.
/// Tested through OnboardingModel.
class OnboardingFlow {
  /// The current step index in the onboarding flow.
  int currentStep;

  /// Total number of steps (valid indices are 0 to stepCount - 1).
  final int stepCount;

  /// Whether [complete] has been called.
  bool _completed = false;

  /// Creates an [OnboardingFlow] starting at [currentStep] with [stepCount] steps.
  OnboardingFlow({this.currentStep = 0, this.stepCount = 3});

  /// Returns `true` once [complete] has been called.
  bool get isCompleted => _completed;

  /// Advances to the next onboarding step (no-op at the last step).
  void next() {
    if (currentStep < stepCount - 1) currentStep++;
  }

  /// Returns to the previous onboarding step (no-op at step 0).
  void back() {
    if (currentStep > 0) currentStep--;
  }

  /// Marks the onboarding flow as complete.
  void complete() {
    _completed = true;
  }
}
