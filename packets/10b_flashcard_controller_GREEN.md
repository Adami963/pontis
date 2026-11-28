# PACKET 10B-GREEN: Flashcard Controller Implementation

### CRITICAL REQUIREMENTS ###
You are an expert Dart software engineer operating on Fedora Linux in a STRICT GREEN SESSION.
Strictly adhere to the policies in AGENTS.md.
You may READ ONLY these files:
  - AGENTS.md
  - test/unit/controller/flashcard_controller_test.dart (FROZEN: read only)
  - lib/src/contract/domain_contract.dart
  - packages/mvc_framework/lib/ (all files)
  - lib/src/model/flashcard/flashcard_model.dart (read only, to learn its API)
  - lib/src/controller/flashcard_controller.dart (the file you will edit)
You may MODIFY EXACTLY ONE file: lib/src/controller/flashcard_controller.dart.
You are STRICTLY FORBIDDEN from creating, editing, or deleting anything in test/, scripts/,
lib/src/model/, lib/src/contract/, packages/, or test/.test_manifest.sha256.
Do NOT widen or change any model API. Do NOT import package:flutter or dart:ui in the controller.
Do NOT run git add, git commit, or scripts/freeze_tests.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: Implement the controller
Replace the contents of `lib/src/controller/flashcard_controller.dart` with:
```dart
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/flashcard/flashcard_model.dart';

/// MVC Controller processing user interactions in flashcard study sessions.
///
/// Supported actions (REQ-CTRL-FLSH-01..07):
/// - `'flip'`: no payload; calls [FlashcardModel.flipCard].
/// - `'rate'`: payload [Rating]; calls [FlashcardModel.rateCurrentCard].
/// - `'shuffle'`: no payload; calls [FlashcardModel.shuffleCards].
/// - `'load'`: payload `List<Flashcard>`; calls [FlashcardModel.loadCards]
///   with the identical list instance.
///
/// Throws [StateError] if no [FlashcardModel] has been injected,
/// [ArgumentError] for an invalid payload (no model call is made), and
/// [UnsupportedError] for an unknown action.
class FlashcardController extends AbstractController {
  /// Creates a [FlashcardController].
  FlashcardController();

  @override
  void operation(String action, [dynamic parameter]) {
    final model = getModel();
    if (model is! FlashcardModel) {
      throw StateError('FlashcardController: no FlashcardModel has been injected.');
    }

    switch (action) {
      case 'flip':
        model.flipCard();
      case 'rate':
        if (parameter is! Rating) {
          throw ArgumentError.value(
              parameter, 'parameter', 'Action "rate" requires a Rating payload.');
        }
        model.rateCurrentCard(parameter);
      case 'shuffle':
        model.shuffleCards();
      case 'load':
        if (parameter is! List<Flashcard>) {
          throw ArgumentError.value(
              parameter, 'parameter', 'Action "load" requires a List<Flashcard> payload.');
        }
        model.loadCards(parameter);
      default:
        throw UnsupportedError('FlashcardController: unknown action "$action".');
    }
  }
}
```
Rules: pass the `load` list through unchanged (no copying). Do not add a 'next' action.
Do not add any import beyond the three shown.

## Step 2: Verification
Execute:
```bash
flutter analyze
flutter test test/unit/controller/flashcard_controller_test.dart
./scripts/run_verify.sh
git status --short
```
Confirm:
1. flutter analyze: "No issues found!".
2. Controller suite: 16/16 pass.
3. run_verify.sh: all 6 gates pass, including verify_frozen.sh (tests untampered) and the
   MVC boundary guard; the full suite reports +122 with zero failures; exit code 0.
4. git status shows ONLY ` M lib/src/controller/flashcard_controller.dart`.

### CRITICAL REQUIREMENTS ###
Do NOT touch test files. Do NOT touch model files.
Do NOT run git add or git commit.
Report: "GREEN CONTROLLER COMPLETE: 16/16 passing, run_verify.sh exit 0. Awaiting human review."
Pause execution and wait for human review.
### CRITICAL REQUIREMENTS ###
