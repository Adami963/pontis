# PACKET 15B-GREEN: UserProgressController Implementation

### CRITICAL REQUIREMENTS ###
You are an expert Dart engineer operating on Fedora Linux in a STRICT GREEN SESSION.
Strictly adhere to the policies in AGENTS.md.
You may READ: test/unit/controller/user_progress_controller_test.dart (frozen, failing),
lib/src/contract/domain_contract.dart, packages/mvc_framework/, lib/src/model/progress/ (public signatures),
and lib/src/controller/auth_session_controller.dart as a style reference.
You may MODIFY ONLY: lib/src/controller/user_progress_controller.dart
You are STRICTLY FORBIDDEN from editing, creating or deleting anything under test/, scripts/, packages/,
lib/src/model/, lib/src/contract/ or lib/src/view/.
Do NOT change any model API. Do NOT import package:flutter or dart:ui in the controller.
Do NOT run git add, git commit or scripts/freeze_tests.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: Requirements being satisfied
REQ-CTRL-PROG-01..10 as cited in the frozen test file (actions 'load', 'recordClass', 'recordAttempt', 'sync';
ArgumentError for bad payloads before any model call; UnsupportedError (not UnimplementedError) for unknown actions;
StateError when no UserProgressModel is injected; model exceptions propagate unchanged).

## Step 2: Implement lib/src/controller/user_progress_controller.dart
Replace the stub with EXACTLY this implementation (adjust only if `flutter analyze` reports an issue, and report any change):
```dart
import 'dart:async';

import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/progress/user_progress_model.dart';

/// MVC Controller translating user intents into [UserProgressModel] mutations.
///
/// Actions (ruling P9): 'load' (String userId), 'recordClass'
/// (`({String classId, int completedItems})`), 'recordAttempt' ([TestAttempt]),
/// 'sync' (fire-and-forget).
class UserProgressController extends AbstractController {
  /// Creates a [UserProgressController].
  UserProgressController();

  @override
  void operation(String action, [dynamic parameter]) {
    final model = getModel();
    if (model is! UserProgressModel) {
      throw StateError(
          'UserProgressController: no UserProgressModel has been injected.');
    }

    switch (action) {
      case 'load':
        if (parameter is! String || parameter.trim().isEmpty) {
          throw ArgumentError.value(parameter, 'parameter',
              "Action 'load' requires a non-blank String userId.");
        }
        model.loadProgress(parameter);
      case 'recordClass':
        if (parameter is! ({String classId, int completedItems})) {
          throw ArgumentError.value(parameter, 'parameter',
              "Action 'recordClass' requires ({String classId, int completedItems}).");
        }
        if (parameter.classId.trim().isEmpty) {
          throw ArgumentError.value(parameter, 'parameter',
              "Action 'recordClass' requires a non-blank classId.");
        }
        if (parameter.completedItems < 0) {
          throw ArgumentError.value(parameter, 'parameter',
              "Action 'recordClass' requires completedItems >= 0.");
        }
        model.recordClassProgress(parameter.classId, parameter.completedItems);
      case 'recordAttempt':
        if (parameter is! TestAttempt) {
          throw ArgumentError.value(parameter, 'parameter',
              "Action 'recordAttempt' requires a TestAttempt.");
        }
        model.recordTestAttempt(parameter);
      case 'sync':
        unawaited(model.syncPendingProgress());
      default:
        throw UnsupportedError(
            "UserProgressController: unknown action '$action'.");
    }
  }
}
```

## Step 3: Verification (run in this order)
```bash
flutter analyze
flutter test test/unit/controller/user_progress_controller_test.dart
./scripts/run_verify.sh
```
Expected: analyze "No issues found!"; the controller suite 30/30 passing; run_verify reaches
"=== [6/6] ALL VERIFICATION GATES PASSED SUCCESSFULLY ===" with "+329: All tests passed!".
If anything fails, fix ONLY lib/src/controller/user_progress_controller.dart. NEVER edit a test to make it pass.
If a test cannot pass without changing a test or a model API, STOP and report.

### CRITICAL REQUIREMENTS ###
Do NOT touch test files, scripts, models, the contract or views.
Do NOT run git add, git commit or freeze_tests.sh.
Report: "GREEN CONTROLLER COMPLETE: REQ-CTRL-PROG-01..10 passing (30/30), run_verify 6/6 with 329 tests. Awaiting human review."
### CRITICAL REQUIREMENTS ###
