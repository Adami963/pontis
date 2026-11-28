# PACKET 14N-RED: OnboardingModel Unit Tests

### CRITICAL REQUIREMENTS ###
You are an expert test engineer operating on Fedora Linux in a STRICT RED SESSION.
Strictly adhere to the policies in AGENTS.md.
You may read ONLY: this packet, lib/src/contract/domain_contract.dart, lib/src/model/onboarding/ (onboarding_flow.dart, onboarding_model.dart: stubs, read for the API only), packages/mvc_framework/, and test/unit/model/flashcard/flashcard_model_test.dart (style reference only).
Do NOT modify any file under lib/, scripts/, packages/, or any existing file under test/.
Create exactly ONE file: test/unit/model/onboarding/onboarding_model_test.dart.
Every test name MUST begin with its ID followed by ": " (e.g. "SRS-3.2.5.3-TLS-1: ..." or "CONTRACT-StepBounds: ...").
Tests must compile and FAIL against the unimplemented stubs (they throw UnimplementedError).
Do NOT use DateTime.now(), timers, or network access.
Do NOT run git add, git commit, ./scripts/freeze_tests.sh, or ./scripts/run_verify.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: Model under test (approved rulings O1-O7, MO1-MO6)
`OnboardingModel(OnboardingFlow flow, UserPreferences prefs, {Set<String> supportedLanguageCodes = const {'es','fr','de'}})` with mutators `nextStep()`, `previousStep()`, `selectLanguage(String code)`, `setExperienceLevel(String level)`, `completeOnboarding()` and getters `getCurrentStep()`, `getPreferences()`, `getSupportedLanguageCodes()`, `isCompleted()`. `OnboardingFlow({int currentStep = 0, int stepCount = 3})` exposes `currentStep` and `isCompleted`.

Behaviour:
- Steps: 0 = language (required), 1 = experience survey (optional), 2 = curriculum intro.
- Every accepted mutation sends exactly one ModelEvent with `source` = the model and `message` = the mutator name. Rejected or no-op calls change nothing and send no event.
- MO1: after completion, every mutator (including a second completeOnboarding) is a no-op with no event. (The completion check happens before any validation.)
- selectLanguage: code must be an exact, case-sensitive member of the supported set (MO6), else ArgumentError. Keeps experienceLevel. Allowed at any step before completion (MO4). Re-selecting the same code is accepted and notifies (MO2).
- setExperienceLevel: 'complete_beginner' or 'some_prior_exposure' only, else ArgumentError. Keeps selectedLanguageCode. Allowed at any step before completion (MO4); repeat values notify (MO2).
- nextStep: at step 0 with selectedLanguageCode == '' -> StateError; 0->1 and 1->2 notify; at step 2 no-op. Skipping step 1 leaves experienceLevel '' (O6).
- previousStep: decrements and notifies when step > 0; no-op at 0.
- completeOnboarding: only at step 2 with a non-empty language (MO5), else StateError; sets completed; step stays 2.
- MO3: the supported set is copied at construction and returned unmodifiable (add throws UnsupportedError).
- The model drives the injected OnboardingFlow: flow.currentStep and flow.isCompleted reflect the model's state.

## Step 2: Fixtures and helpers
```dart
class RecordingListener implements ModelListener {
  final List<ModelEvent> events = <ModelEvent>[];
  @override
  void modelChanged(ModelEvent event) => events.add(event);
}

const emptyPrefs = UserPreferences(selectedLanguageCode: '', experienceLevel: '');
```
setUp: `flow = OnboardingFlow(); model = OnboardingModel(flow, emptyPrefs); listener = RecordingListener(); model.addModelListener(listener);`
Helper `void toFinalStep()`: `model.selectLanguage('es'); model.nextStep(); model.nextStep(); listener.events.clear();`
Imports: `package:flutter_test/flutter_test.dart`, `package:mvc_framework/mvc_framework.dart`, `package:pontis/src/contract/domain_contract.dart`, `package:pontis/src/model/onboarding/onboarding_flow.dart`, `package:pontis/src/model/onboarding/onboarding_model.dart`.
Unknown-mutation matcher for test 4: `throwsA(allOf(isA<UnsupportedError>(), isNot(isA<UnimplementedError>())))`.

## Step 3: Test cases (exactly 30; one `test(` call each, no loops)
1. CONTRACT-OnboardingInitialState: getCurrentStep() 0; isCompleted() false; getPreferences().selectedLanguageCode ''; getPreferences().experienceLevel ''.
2. CONTRACT-SupportedLanguages: getSupportedLanguageCodes() equals {'es', 'fr', 'de'}.
3. CONTRACT-SupportedLanguages: `final input = <String>{'es', 'it'}; final m = OnboardingModel(OnboardingFlow(), emptyPrefs, supportedLanguageCodes: input); input.add('pt');` -> m.getSupportedLanguageCodes() equals {'es', 'it'}.
4. CONTRACT-SupportedLanguages: `final codes = model.getSupportedLanguageCodes();` (OUTSIDE the closure) then `expect(() => codes.add('pt'), throwsA(allOf(isA<UnsupportedError>(), isNot(isA<UnimplementedError>()))));` and getSupportedLanguageCodes() still equals {'es','fr','de'}.
5. SRS-3.2.5.3-TLS-1: `model.selectLanguage('es');` -> selectedLanguageCode 'es'; experienceLevel ''; events length 1; message 'selectLanguage'; source same(model).
6. SRS-3.2.5.3-TLS-1: `expect(() => model.selectLanguage('it'), throwsA(isA<ArgumentError>()));` -> selectedLanguageCode ''; events empty.
7. CONTRACT-LanguageCodeExact: 'ES' -> throwsA(isA<ArgumentError>()); selectedLanguageCode ''; events empty.
8. CONTRACT-LanguageCodeExact: ' es' -> same expectations as 7.
9. CONTRACT-LanguageCodeExact: '' -> same expectations as 7.
10. SRS-3.2.5.3-TLS-1: `expect(() => model.nextStep(), throwsA(isA<StateError>()));` -> getCurrentStep() 0; events empty.
11. SRS-3.2.5.2-SR-3: `model.selectLanguage('fr'); listener.events.clear(); model.nextStep();` -> getCurrentStep() 1; events length 1; message 'nextStep'.
12. SRS-3.2.5.3-TLS-2: `model.selectLanguage('fr'); model.nextStep(); listener.events.clear(); model.setExperienceLevel('complete_beginner');` -> experienceLevel 'complete_beginner'; selectedLanguageCode 'fr'; events length 1; message 'setExperienceLevel'.
13. SRS-3.2.5.3-TLS-2: `model.setExperienceLevel('some_prior_exposure');` -> experienceLevel 'some_prior_exposure'; events length 1.
14. SRS-3.2.5.3-TLS-2: `expect(() => model.setExperienceLevel('expert'), throwsA(isA<ArgumentError>()));` -> experienceLevel ''; events empty.
15. SRS-3.2.5.3-TLS-2: `expect(() => model.setExperienceLevel(''), throwsA(isA<ArgumentError>()));` -> experienceLevel ''; events empty.
16. CONTRACT-SurveyOptional: `model.selectLanguage('es'); model.nextStep(); model.nextStep();` -> getCurrentStep() 2; experienceLevel ''.
17. SRS-3.2.5.3-CSI-1: `toFinalStep(); model.completeOnboarding();` -> isCompleted() true; getCurrentStep() 2; selectedLanguageCode 'es'; events length 1; message 'completeOnboarding'.
18. CONTRACT-StepBounds: `toFinalStep(); model.nextStep();` -> getCurrentStep() 2; events empty.
19. CONTRACT-StepBounds: `model.previousStep();` -> getCurrentStep() 0; events empty.
20. CONTRACT-StepBounds: `toFinalStep(); model.previousStep();` -> step 1, events length 1 with message 'previousStep'; `model.previousStep();` -> step 0, events length 2.
21. CONTRACT-CompleteRequiresFinalStep: `model.selectLanguage('es'); listener.events.clear();` then `expect(() => model.completeOnboarding(), throwsA(isA<StateError>()));` -> isCompleted() false; events empty.
22. CONTRACT-CompleteRequiresFinalStep: `model.selectLanguage('es'); model.nextStep(); listener.events.clear();` then completeOnboarding -> throwsA(isA<StateError>()); isCompleted() false; events empty.
23. CONTRACT-CompleteRequiresLanguage: `final m = OnboardingModel(OnboardingFlow(currentStep: 2), emptyPrefs);` `expect(() => m.completeOnboarding(), throwsA(isA<StateError>()));` -> m.isCompleted() false.
24. CONTRACT-AfterCompletion: `toFinalStep(); model.completeOnboarding(); listener.events.clear(); model.completeOnboarding();` -> isCompleted() true; events empty.
25. CONTRACT-AfterCompletion: `toFinalStep(); model.completeOnboarding(); listener.events.clear();` then `model.nextStep(); model.previousStep(); model.selectLanguage('de'); model.setExperienceLevel('some_prior_exposure');` -> events empty; getCurrentStep() 2; selectedLanguageCode 'es'; experienceLevel ''.
26. CONTRACT-RepeatSelection: `model.selectLanguage('es'); model.selectLanguage('es');` -> selectedLanguageCode 'es'; events length 2.
27. CONTRACT-AnyStepPreferences: `toFinalStep(); model.selectLanguage('de');` -> selectedLanguageCode 'de'; getCurrentStep() 2; events length 1.
28. CONTRACT-AnyStepPreferences: at step 0, `model.setExperienceLevel('complete_beginner');` -> experienceLevel 'complete_beginner'; getCurrentStep() 0; events length 1.
29. CONTRACT-FlowDelegation: `toFinalStep(); model.completeOnboarding();` -> flow.currentStep 2; flow.isCompleted true.
30. CONTRACT-FlowDelegation: `model.selectLanguage('es'); model.nextStep();` -> flow.currentStep 1; then `model.previousStep();` -> flow.currentStep 0.

## Step 4: Verification
Run:
```bash
flutter analyze test/unit/model/onboarding/onboarding_model_test.dart
flutter test test/unit/model/onboarding/onboarding_model_test.dart
```
Confirm: analyze reports no issues; the file compiles and loads; all 30 tests FAIL (a summary line ending `+0 -30: Some tests failed.`). If any test passes or the file fails to load, fix the TEST FILE only and re-run.

### CRITICAL REQUIREMENTS ###
Do NOT modify any file under lib/, scripts/, packages/, or existing test files.
Do NOT run git add, git commit, ./scripts/freeze_tests.sh, or ./scripts/run_verify.sh.
Report: "RED MODEL SUITE COMPLETE: 30 OnboardingModel tests verified failing. Awaiting human gate."
### CRITICAL REQUIREMENTS ###
