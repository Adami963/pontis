# PACKET 14E-GREEN: OnboardingController Implementation

### CRITICAL REQUIREMENTS ###
You are an expert Dart software engineer operating on Fedora Linux in a STRICT GREEN SESSION.
Strictly adhere to the policies in AGENTS.md.
You may read: this packet, test/unit/controller/onboarding_controller_test.dart (FROZEN), lib/src/model/onboarding/ (read-only), lib/src/contract/domain_contract.dart, packages/mvc_framework/.
You are STRICTLY FORBIDDEN from creating, editing, or deleting any file under test/.
You may modify ONLY lib/src/controller/onboarding_controller.dart.
Do NOT modify lib/src/model/, lib/src/contract/, scripts/, or packages/. Do NOT change any model API.
Do NOT import package:flutter (any) or dart:ui in the controller.
Do NOT run git add, git commit, or ./scripts/freeze_tests.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: Behaviour to implement (rulings O1-O3)
| Action | Payload | Model call |
|---|---|---|
| 'next' | none | `nextStep()` |
| 'back' | none | `previousStep()` |
| 'selectLanguage' | non-blank `String` | `selectLanguage(code)` |
| 'setExperience' | non-blank `String` | `setExperienceLevel(level)` |
| 'complete' | none | `completeOnboarding()` |

Rules:
1. Model check first: if `getModel()` is not an `OnboardingModel` (including null) throw `StateError`.
2. Payload type checks throw `ArgumentError` before any model call; values pass through unchanged. Do NOT validate allowed codes/levels (the model does).
3. Never catch model exceptions; they must propagate as the same instance.
4. Unknown actions throw `UnsupportedError` (never `UnimplementedError`) with real interpolation of the action name.

## Step 2: Implement `lib/src/controller/onboarding_controller.dart`
Replace the file with:
```dart
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/model/onboarding/onboarding_model.dart';

/// MVC Controller processing user interactions in the onboarding flow.
///
/// Actions: 'next', 'back', 'selectLanguage' (payload `String` code),
/// 'setExperience' (payload `String` level), 'complete'. Allowed codes and
/// levels are validated by the model (rulings O2, O3); model exceptions
/// propagate unchanged.
class OnboardingController extends AbstractController {
  /// Creates an [OnboardingController].
  OnboardingController();

  @override
  void operation(String action, [dynamic parameter]) {
    final model = getModel();
    if (model is! OnboardingModel) {
      throw StateError(
          'OnboardingController: an OnboardingModel must be injected before operation("$action").');
    }

    switch (action) {
      case 'next':
        model.nextStep();
      case 'back':
        model.previousStep();
      case 'selectLanguage':
        model.selectLanguage(_nonBlankString(action, parameter));
      case 'setExperience':
        model.setExperienceLevel(_nonBlankString(action, parameter));
      case 'complete':
        model.completeOnboarding();
      default:
        throw UnsupportedError(
            'OnboardingController: unknown action "$action".');
    }
  }

  /// Returns [parameter] if it is a non-blank String; otherwise throws
  /// [ArgumentError] naming [action].
  static String _nonBlankString(String action, Object? parameter) {
    if (parameter is! String || parameter.trim().isEmpty) {
      throw ArgumentError.value(parameter, 'parameter',
          'Action "$action" requires a non-blank String.');
    }
    return parameter;
  }
}
```
If the analyzer reports an issue, fix it inside this file only, without changing the behaviour above.

## Step 3: Verification
Run, in order:
```bash
flutter analyze
flutter test test/unit/controller/onboarding_controller_test.dart
./scripts/run_verify.sh
```
Confirm:
1. `flutter analyze`: No issues found.
2. The controller suite: `+20: All tests passed!`
3. run_verify.sh: [1/6] clean, [2/6] FROZEN TEST CHECK PASSED, [3/6] all 5 guards passed, [5/6] `+214: All tests passed!`, [6/6] ALL VERIFICATION GATES PASSED.
If a test fails, change ONLY the controller file. Never edit a test.

### CRITICAL REQUIREMENTS ###
Do NOT touch test files. Do NOT modify any file other than lib/src/controller/onboarding_controller.dart.
Do NOT run git add, git commit, or ./scripts/freeze_tests.sh.
Report: "GREEN CONTROLLER COMPLETE: REQ-CTRL-ONB-01..10 passing (20/20); run_verify 6/6 with 214 tests. Awaiting human review."
### CRITICAL REQUIREMENTS ###
