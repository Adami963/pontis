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

  /// Creates an [OnboardingFlow] starting at [currentStep] with [stepCount] steps.
  OnboardingFlow({this.currentStep = 0, this.stepCount = 3});

  /// Returns `true` once [complete] has been called.
  bool get isCompleted {
    throw UnimplementedError('Pending implementation.');
  }

  /// Advances to the next onboarding step.
  void next() {
    throw UnimplementedError('Pending implementation.');
  }

  /// Returns to the previous onboarding step.
  void back() {
    throw UnimplementedError('Pending implementation.');
  }

  /// Marks the onboarding flow as complete.
  void complete() {
    throw UnimplementedError('Pending implementation.');
  }
}
