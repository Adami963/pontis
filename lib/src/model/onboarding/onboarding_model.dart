import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'onboarding_flow.dart';

/// MVC Model managing user onboarding and preference configuration.
class OnboardingModel extends AbstractModel {
  /// Underlying state machine driving the sequential onboarding steps.
  final OnboardingFlow _flow;

  /// Learner preferences configured throughout the onboarding process.
  UserPreferences _preferences;

  /// Creates an [OnboardingModel] with the required [_flow] and initial [_preferences].
  OnboardingModel(this._flow, this._preferences);

  /// Advances to the next step.
  void nextStep() {
    _flow;
    throw UnimplementedError('Pending implementation.');
  }

  /// Returns to the previous step.
  void previousStep() {
    _flow;
    throw UnimplementedError('Pending implementation.');
  }

  /// Selects the target language by [code].
  void selectLanguage(String code) {
    _preferences = UserPreferences(
      selectedLanguageCode: code,
      experienceLevel: _preferences.experienceLevel,
    );
    throw UnimplementedError('Pending implementation.');
  }

  /// Sets the learner's self-reported experience [level].
  void setExperienceLevel(String level) {
    _preferences = UserPreferences(
      selectedLanguageCode: _preferences.selectedLanguageCode,
      experienceLevel: level,
    );
    throw UnimplementedError('Pending implementation.');
  }

  /// Completes onboarding and persists preferences.
  void completeOnboarding() {
    _flow;
    throw UnimplementedError('Pending implementation.');
  }

  /// Returns the current step index.
  int getCurrentStep() {
    _flow;
    throw UnimplementedError('Pending implementation.');
  }

  /// Returns the current [UserPreferences].
  UserPreferences getPreferences() {
    _preferences;
    throw UnimplementedError('Pending implementation.');
  }

  /// Returns `true` if onboarding is completed.
  bool isCompleted() {
    _flow;
    throw UnimplementedError('Pending implementation.');
  }
}
