# PACKET 14D-RED: OnboardingController Unit Tests

### CRITICAL REQUIREMENTS ###
You are an expert test engineer operating on Fedora Linux in a STRICT RED SESSION.
Strictly adhere to the policies in AGENTS.md.
You may read ONLY: this packet, lib/src/contract/domain_contract.dart, lib/src/model/onboarding/ (onboarding_flow.dart, onboarding_model.dart), packages/mvc_framework/, and test/unit/controller/auth_session_controller_test.dart (style reference only).
Do NOT read or modify any file under lib/src/controller/.
Do NOT modify any file under lib/, scripts/, packages/, or any existing file under test/.
Create exactly ONE file: test/unit/controller/onboarding_controller_test.dart.
Every test name MUST begin with its requirement ID (e.g. "REQ-CTRL-ONB-01: ...").
Tests must compile and FAIL against the unimplemented controller stub (it throws UnimplementedError).
Do NOT run git add, git commit, ./scripts/freeze_tests.sh, or ./scripts/run_verify.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: Controller under test
- Import: `package:pontis/src/controller/onboarding_controller.dart`.
- API: `OnboardingController()`, `setModel(model)`, `operation(String action, [dynamic parameter])` (returns void, synchronous).
- Valid actions:

| Action | Payload | Model call |
|---|---|---|
| 'next' | none | `nextStep()` |
| 'back' | none | `previousStep()` |
| 'selectLanguage' | non-blank `String` code | `selectLanguage(code)` |
| 'setExperience' | non-blank `String` level | `setExperienceLevel(level)` |
| 'complete' | none | `completeOnboarding()` |

- Payload type checks throw `ArgumentError` before any model call. Values are passed through unchanged. The controller does NOT validate which codes/levels are allowed (the model does).
- Exceptions thrown by the model propagate unchanged (same instance).

## Step 2: Requirements and trace table
| ID | Requirement | Traces to |
|---|---|---|
| REQ-CTRL-ONB-01 | 'next' calls model.nextStep() exactly once | SRS-3.2.5.2-SR-3, SRS-3.2.5.3-TLS-1 |
| REQ-CTRL-ONB-02 | 'back' calls model.previousStep() exactly once | SRS-3.2.5.2-SR-3 |
| REQ-CTRL-ONB-03 | 'selectLanguage' with a String code calls model.selectLanguage(code) exactly once with the identical value | SRS-3.2.5.3-TLS-1 |
| REQ-CTRL-ONB-04 | 'selectLanguage' with an invalid payload throws ArgumentError and makes zero model calls | CONTRACT-LanguagePayload |
| REQ-CTRL-ONB-05 | 'setExperience' with a String level calls model.setExperienceLevel(level) exactly once with the identical value | SRS-3.2.5.3-TLS-2 |
| REQ-CTRL-ONB-06 | 'setExperience' with an invalid payload throws ArgumentError and makes zero model calls | CONTRACT-ExperiencePayload |
| REQ-CTRL-ONB-07 | 'complete' calls model.completeOnboarding() exactly once | SRS-3.2.5.3-CSI-1, SRS-3.2.5.2-SR-3 |
| REQ-CTRL-ONB-08 | an exception thrown by the model propagates out of operation as the same instance | CONTRACT-ModelErrorPropagation |
| REQ-CTRL-ONB-09 | an unknown action throws UnsupportedError that is NOT an UnimplementedError, with zero model calls | CONTRACT-UnknownAction |
| REQ-CTRL-ONB-10 | operation with no model injected, or with a model that is not an OnboardingModel, throws StateError | CONTRACT-ModelRequired |

## Step 3: Test doubles (use exactly these, at the bottom of the test file)
```dart
/// Records mutator calls without calling super. These override signatures
/// are frozen with this file and must never change.
class RecordingOnboardingModel extends OnboardingModel {
  RecordingOnboardingModel()
      : super(
          OnboardingFlow(),
          const UserPreferences(selectedLanguageCode: '', experienceLevel: ''),
        );

  final List<({String name, List<Object?> args})> calls = [];

  /// When non-null, nextStep() records the call and then throws this object.
  Object? throwOnNextStep;

  @override
  void nextStep() {
    calls.add((name: 'nextStep', args: []));
    final error = throwOnNextStep;
    if (error != null) throw error;
  }

  @override
  void previousStep() => calls.add((name: 'previousStep', args: []));

  @override
  void selectLanguage(String code) =>
      calls.add((name: 'selectLanguage', args: [code]));

  @override
  void setExperienceLevel(String level) =>
      calls.add((name: 'setExperienceLevel', args: [level]));

  @override
  void completeOnboarding() =>
      calls.add((name: 'completeOnboarding', args: []));
}

class _OtherModel extends AbstractModel {}
```
Imports needed: `package:flutter_test/flutter_test.dart`, `package:mvc_framework/mvc_framework.dart`, `package:pontis/src/contract/domain_contract.dart`, `package:pontis/src/model/onboarding/onboarding_flow.dart`, `package:pontis/src/model/onboarding/onboarding_model.dart`, `package:pontis/src/controller/onboarding_controller.dart`.

## Step 4: Test cases (exactly 20)
Use `setUp` to create a fresh `RecordingOnboardingModel` and an `OnboardingController` with `setModel(model)`.
"Zero model calls" means `model.calls` is empty after the expectation.

1. REQ-CTRL-ONB-01 (1 test): 'next' -> exactly one entry, name 'nextStep', args [].
2. REQ-CTRL-ONB-02 (1 test): 'back' -> exactly one entry, name 'previousStep', args [].
3. REQ-CTRL-ONB-03 (1 test): 'selectLanguage' with 'es' -> exactly one entry, name 'selectLanguage', args ['es'].
4. REQ-CTRL-ONB-04 (5 tests): 'selectLanguage' with each of: null, int 42, '' (empty), '   ' (blank), `const Language(name: 'Spanish', code: 'es')` -> `throwsA(isA<ArgumentError>())`, zero model calls. Put the payload label in the test name.
5. REQ-CTRL-ONB-05 (2 tests): 'setExperience' with 'complete_beginner' -> exactly one entry, name 'setExperienceLevel', args ['complete_beginner']; same with 'some_prior_exposure'.
6. REQ-CTRL-ONB-06 (4 tests): 'setExperience' with each of: null, bool true, '' (empty), '   ' (blank) -> `throwsA(isA<ArgumentError>())`, zero model calls.
7. REQ-CTRL-ONB-07 (1 test): 'complete' -> exactly one entry, name 'completeOnboarding', args [].
8. REQ-CTRL-ONB-08 (1 test): `final error = StateError('no language selected'); model.throwOnNextStep = error;` then `expect(() => controller.operation('next'), throwsA(same(error)))` and exactly one entry recorded with name 'nextStep'.
9. REQ-CTRL-ONB-09 (2 tests): actions 'setTargetLanguage' and '' -> `throwsA(allOf(isA<UnsupportedError>(), isNot(isA<UnimplementedError>())))`, zero model calls.
10. REQ-CTRL-ONB-10 (2 tests): a fresh controller with NO model, operation('next') -> `throwsA(isA<StateError>())`; a fresh controller with `setModel(_OtherModel())`, operation('next') -> `throwsA(isA<StateError>())`.

## Step 5: Verification
Run:
```bash
flutter analyze test/unit/controller/onboarding_controller_test.dart
flutter test test/unit/controller/onboarding_controller_test.dart
```
Confirm: analyze reports no issues; the suite compiles; all 20 tests FAIL (a summary line ending `+0 -20: Some tests failed.`), each because the controller stub throws UnimplementedError. If any test passes or the file fails to load/compile, fix the TEST FILE only and re-run.

### CRITICAL REQUIREMENTS ###
Do NOT modify lib/src/controller/onboarding_controller.dart or any other file under lib/.
Do NOT modify scripts/, packages/, or existing test files.
Do NOT run git add, git commit, ./scripts/freeze_tests.sh, or ./scripts/run_verify.sh.
Report: "RED CONTROLLER SUITE COMPLETE: 20 tests (REQ-CTRL-ONB-01..10) verified failing. Awaiting human gate."
### CRITICAL REQUIREMENTS ###
