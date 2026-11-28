# PACKET 11B-GREEN: FillInBlankController Implementation

### CRITICAL REQUIREMENTS ###
You are an expert Dart software engineer operating on Fedora Linux in a STRICT GREEN SESSION.
Strictly adhere to the policies in AGENTS.md.
You may modify EXACTLY ONE file: `lib/src/controller/fill_in_blank_controller.dart`.
You are STRICTLY FORBIDDEN from creating, editing or deleting anything under test/, scripts/, packages/, or lib/src/contract/, and any other lib/ file.
Do NOT import package:flutter (any) or dart:ui in the controller.
Do NOT change the public API: keep the class name, the `FillInBlankController()` constructor and the `operation(String action, [dynamic parameter])` signature.
Requirement IDs are DERIVED and do NOT appear in the SRS text: do NOT grep the SRS for them.
Do NOT run git add, git commit or scripts/freeze_tests.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: Read (read-only)
- `test/unit/controller/fill_in_blank_controller_test.dart` (frozen; 18 tests REQ-CTRL-FIB-01..12).
- `lib/src/model/fillinblank/fill_in_blank_model.dart`, `lib/src/contract/domain_contract.dart`, `packages/mvc_framework/lib/src/abstract_controller.dart`.

## Step 2: Replace the whole content of `lib/src/controller/fill_in_blank_controller.dart` with:
```dart
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/fillinblank/fill_in_blank_model.dart';

/// MVC Controller processing user interactions in fill-in-the-blank exercises.
///
/// Actions (ruling FB8): 'load', 'place', 'remove', 'submit', 'reset'.
class FillInBlankController extends AbstractController {
  /// Creates a [FillInBlankController].
  FillInBlankController();

  @override
  void operation(String action, [dynamic parameter]) {
    final model = getModel();
    if (model is! FillInBlankModel) {
      throw StateError(
        'FillInBlankController: a FillInBlankModel must be injected before "$action".',
      );
    }

    switch (action) {
      case 'load':
        if (parameter is FillInBlankExercise) {
          model.loadExercise(parameter);
        } else if (parameter
            is ({FillInBlankExercise exercise, List<WordTile> wordBank})) {
          model.loadExercise(parameter.exercise, wordBank: parameter.wordBank);
        } else {
          throw ArgumentError.value(
            parameter,
            'parameter',
            'Action "load" requires a FillInBlankExercise or '
                '({FillInBlankExercise exercise, List<WordTile> wordBank}).',
          );
        }
      case 'place':
        if (parameter is! WordTile) {
          throw ArgumentError.value(
            parameter,
            'parameter',
            'Action "place" requires a WordTile.',
          );
        }
        model.placeInFirstEmptySlot(parameter);
      case 'remove':
        if (parameter is! int || parameter < 0) {
          throw ArgumentError.value(
            parameter,
            'parameter',
            'Action "remove" requires a slot index int >= 0.',
          );
        }
        model.removeTile(parameter);
      case 'submit':
        model.submit();
      case 'reset':
        model.reset();
      default:
        throw UnsupportedError(
          'FillInBlankController: unknown action "$action".',
        );
    }
  }
}
```

## Step 3: Verification
```bash
dart format lib/src/controller/fill_in_blank_controller.dart
flutter analyze lib/src/controller/fill_in_blank_controller.dart
flutter test test/unit/controller/fill_in_blank_controller_test.dart
./scripts/run_verify.sh
```
Confirm: analysis clean; 18/18 controller tests pass; run_verify passes all 6 gates (verify_frozen untampered, 5 guards pass, full suite green).
If any test fails, fix ONLY the controller file; never touch tests. If a test cannot pass without changing a test or another file, STOP and report it.

### CRITICAL REQUIREMENTS ###
Do NOT touch test files, scripts, the contract or the model.
Do NOT run git add / git commit / freeze_tests.sh.
Report: "GREEN CONTROLLER COMPLETE: 18/18 REQ-CTRL-FIB tests pass; run_verify 6/6. Awaiting human review."
### CRITICAL REQUIREMENTS ###
