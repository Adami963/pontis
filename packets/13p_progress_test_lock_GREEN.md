# PACKET 13P-GREEN: UserProgressModel.getTestLock Implementation (Component 4, ruling MT2)

### CRITICAL REQUIREMENTS ###
You are an expert Dart software engineer operating on Fedora Linux in a STRICT GREEN SESSION.
Strictly adhere to the policies in AGENTS.md.
You may READ: test/unit/model/progress/user_progress_test_lock_test.dart (frozen, failing),
lib/src/model/progress/user_progress_model.dart, lib/src/model/progress/curriculum_outline.dart,
lib/src/contract/domain_contract.dart, and this packet.
Modify EXACTLY ONE file: lib/src/model/progress/user_progress_model.dart, and inside it ONLY the body
(and, if needed, the doc comment) of `getTestLock`. Change no other line of the file.
Do NOT run `dart format` or any formatter on any file.
You are STRICTLY FORBIDDEN from creating, editing, or deleting anything under test/ or scripts/,
and from modifying any other lib/ file.
Do NOT change the public API (keep `PrerequisiteNotMetException? getTestLock(String testId)` exactly).
The ID CONTRACT-MT2 is DERIVED: do NOT grep the SRS for it.
NEVER run git add, git commit, or scripts/freeze_tests.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: Implementation
Replace ONLY the stub body `throw UnimplementedError('Pending implementation.');` of getTestLock with:
```dart
    final OutlineModule? module = _modulesByTestId[testId];
    if (module == null) {
      throw ArgumentError.value(testId, 'testId', 'Unknown test id');
    }
    for (final OutlineLesson lesson in module.lessons) {
      for (final OutlineClass studyClass in lesson.classes) {
        if (!isClassComplete(studyClass.id)) {
          return PrerequisiteNotMetException(module.id, studyClass.id);
        }
      }
    }
    return null;
```
No event is emitted and nothing else is changed (pure read). Keep the existing doc comment.

## Step 2: Verification
Run, in order:
  flutter analyze                                                              (No issues found!)
  flutter test test/unit/model/progress/user_progress_test_lock_test.dart      (11 pass)
  ./scripts/run_verify.sh                                                      (all 6 gates pass)
If a test fails, fix the getTestLock body only. Never edit a test.

### CRITICAL REQUIREMENTS ###
Do NOT touch test/ or scripts/. Do NOT modify any line outside the getTestLock body. Do NOT run a formatter.
Do NOT run git add, git commit, or freeze_tests.sh.
Report exactly: "GREEN PROGRESS LOCK COMPLETE: 11/11 lock tests pass; run_verify 6/6. Awaiting human review."
Then pause and wait for human review.
### CRITICAL REQUIREMENTS ###
