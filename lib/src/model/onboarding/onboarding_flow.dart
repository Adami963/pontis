/// State machine tracking the multi-step learner onboarding sequence.
class OnboardingFlow {
  /// The current step index in the onboarding flow.
  int currentStep;

  /// Creates an [OnboardingFlow] starting at [currentStep].
  OnboardingFlow({this.currentStep = 0});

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
