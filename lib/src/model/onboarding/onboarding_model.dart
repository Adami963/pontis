import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'onboarding_flow.dart';

/// MVC Model managing user onboarding and preference configuration.
///
/// Rulings O1-O7, MO1-MO6: language required before leaving step 0;
/// experience survey optional; `''` means "not set" (O6); preferences kept in
/// memory only (O4); every accepted mutation sends one event; after
/// completion all mutators are no-ops (MO1).
class OnboardingModel extends AbstractModel {
  /// Allowed experience levels (SRS-3.2.5.3-TLS-2, ruling O3).
  static const Set<String> _experienceLevels = {
    'complete_beginner',
    'some_prior_exposure',
  };

  /// Underlying state machine driving the sequential onboarding steps.
  final OnboardingFlow _flow;

  /// Learner preferences configured throughout the onboarding process.
  UserPreferences _preferences;

  /// Target language codes the learner may select (O2, copied and locked, MO3).
  final Set<String> _supportedLanguageCodes;

  /// Creates an [OnboardingModel] with the required [_flow] and initial
  /// [_preferences], and the [supportedLanguageCodes] the learner may choose.
  OnboardingModel(this._flow, this._preferences,
      {Set<String> supportedLanguageCodes = const {'es', 'fr', 'de'}})
      : _supportedLanguageCodes = Set.unmodifiable(supportedLanguageCodes);

  /// Advances to the next step.
  ///
  /// Throws [StateError] at step 0 when no language is selected.
  void nextStep() {
    if (_flow.isCompleted) return;
    if (_flow.currentStep == 0 && _preferences.selectedLanguageCode.isEmpty) {
      throw StateError('Select a target language before continuing.');
    }
    if (_flow.currentStep >= _flow.stepCount - 1) return;
    _flow.next();
    _notify('nextStep');
  }

  /// Returns to the previous step (no-op at step 0).
  void previousStep() {
    if (_flow.isCompleted || _flow.currentStep == 0) return;
    _flow.back();
    _notify('previousStep');
  }

  /// Selects the target language by [code].
  ///
  /// Throws [ArgumentError] if [code] is not an exact supported code.
  void selectLanguage(String code) {
    if (_flow.isCompleted) return;
    if (!_supportedLanguageCodes.contains(code)) {
      throw ArgumentError.value(code, 'code', 'Unsupported target language code.');
    }
    _preferences = UserPreferences(
      selectedLanguageCode: code,
      experienceLevel: _preferences.experienceLevel,
    );
    _notify('selectLanguage');
  }

  /// Sets the learner's self-reported experience [level].
  ///
  /// Throws [ArgumentError] unless [level] is 'complete_beginner' or
  /// 'some_prior_exposure'.
  void setExperienceLevel(String level) {
    if (_flow.isCompleted) return;
    if (!_experienceLevels.contains(level)) {
      throw ArgumentError.value(level, 'level', 'Unsupported experience level.');
    }
    _preferences = UserPreferences(
      selectedLanguageCode: _preferences.selectedLanguageCode,
      experienceLevel: level,
    );
    _notify('setExperienceLevel');
  }

  /// Completes onboarding (preferences stay in memory, ruling O4).
  ///
  /// Throws [StateError] unless at the final step with a language selected.
  void completeOnboarding() {
    if (_flow.isCompleted) return;
    if (_flow.currentStep != _flow.stepCount - 1) {
      throw StateError('Onboarding can only be completed at the final step.');
    }
    if (_preferences.selectedLanguageCode.isEmpty) {
      throw StateError('Onboarding cannot complete without a target language.');
    }
    _flow.complete();
    _notify('completeOnboarding');
  }

  /// Returns the current step index.
  int getCurrentStep() => _flow.currentStep;

  /// Returns the current [UserPreferences].
  UserPreferences getPreferences() => _preferences;

  /// Returns the selectable target language codes (unmodifiable, ruling O7).
  Set<String> getSupportedLanguageCodes() => _supportedLanguageCodes;

  /// Returns `true` if onboarding is completed.
  bool isCompleted() => _flow.isCompleted;

  /// Sends one [ModelEvent] whose source is this model.
  void _notify(String action) =>
      notifyChanged(ModelEvent(source: this, message: action));
}
