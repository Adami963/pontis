# PACKET 14N-GREEN: OnboardingModel + OnboardingFlow Implementation

### CRITICAL REQUIREMENTS ###
You are an expert Dart software engineer operating on Fedora Linux in a STRICT GREEN SESSION.
Strictly adhere to the policies in AGENTS.md.
You may read: this packet, test/unit/model/onboarding/onboarding_model_test.dart (FROZEN), lib/src/model/onboarding/, lib/src/contract/domain_contract.dart, packages/mvc_framework/.
You are STRICTLY FORBIDDEN from creating, editing, or deleting any file under test/.
You may modify ONLY lib/src/model/onboarding/onboarding_flow.dart and lib/src/model/onboarding/onboarding_model.dart.
Do NOT modify lib/src/contract/, lib/src/controller/, lib/src/model/auth/, scripts/, or packages/.
Do NOT change any public signature in either file (private members are allowed).
Do NOT import package:flutter, dart:ui, dart:io, or any network package.
Do NOT run git add, git commit, or ./scripts/freeze_tests.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: Rulings implemented
O1-O7 and MO1-MO6 (see the frozen test file and packets/14n_onboarding_model_RED.md Step 1).

## Step 2: Implement `lib/src/model/onboarding/onboarding_flow.dart`
Replace the file with:
```dart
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
```

## Step 3: Implement `lib/src/model/onboarding/onboarding_model.dart`
Replace the file with:
```dart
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
```
If the analyzer reports an issue, fix it inside these two files only, without changing behaviour or public signatures.

## Step 4: Verification
Run, in order:
```bash
flutter analyze
flutter test test/unit/model/onboarding/onboarding_model_test.dart
./scripts/run_verify.sh
```
Confirm:
1. `flutter analyze`: No issues found.
2. The model suite: `+30: All tests passed!`
3. run_verify.sh: [2/6] FROZEN TEST CHECK PASSED, [3/6] all 5 guards passed, [5/6] `+277: All tests passed!`, [6/6] ALL VERIFICATION GATES PASSED.
If a test fails, change ONLY the two onboarding model files. Never edit a test.

### CRITICAL REQUIREMENTS ###
Do NOT touch test files. Do NOT modify any file other than the two onboarding model files.
Do NOT run git add, git commit, or ./scripts/freeze_tests.sh.
Report: "GREEN MODEL COMPLETE: OnboardingModel 30/30; run_verify 6/6 with 277 tests. Awaiting human review."
### CRITICAL REQUIREMENTS ###
