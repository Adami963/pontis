# Packet 13l — G1 test-lock badge in UserProgressView (ruling MT3)

## Scope (exactly two files)
1. EDIT  lib/src/view/user_progress_view.dart  (only inside _buildModuleSection)
2. CREATE test/widget/user_progress_test_lock_view_smoke_test.dart

Touch NOTHING else. Do NOT modify any existing file under test/. Do NOT run
git add, git commit, scripts/freeze_tests.sh, or scripts/run_verify.sh.
Do NOT change any model, controller, contract, guard, or main.dart.
Do NOT grep the SRS for test IDs; the IDs below are given.

## 1. View edit
In _buildModuleSection, the widget currently at the module's test line is:

    Text(
      testText,
      key: Key('progress_module_${module.id}_test'),
    ),

Replace ONLY that Text with a Row (same position in the Column, no new
SizedBox, no new rows anywhere else):

    Row(
      children: <Widget>[
        Expanded(
          child: Text(
            testText,
            key: Key('progress_module_${module.id}_test'),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            lockText,
            key: Key('progress_module_${module.id}_test_lock'),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    ),

Compute lockText near the top of _buildModuleSection (next to testText):
- Call model.getTestLock(<the module's test id field>) exactly once. Read the
  field name from lib/src/model/progress/curriculum_outline.dart (OutlineModule).
- null  -> 'Test unlocked'
- non-null -> 'Test locked: complete <class id>' where <class id> is the
  exception's class-id field. Read the field name from
  lib/src/contract/domain_contract.dart (PrerequisiteNotMetException) and copy
  the exact wording/field used by lib/src/view/test_scoring_view.dart's mt_lock
  text. Do NOT edit domain_contract.dart.

Rules: the existing testText strings, every existing key, _buildSyncArea,
build(), the lesson/class items, and the empty state stay byte-identical.
The view calls no model mutator and no new controller action. Keep the
module-level doc comment accurate (one sentence about the lock badge is fine).

## 2. Smoke tests (7 tests, file test/widget/user_progress_test_lock_view_smoke_test.dart)
Setup: copy the harness pattern (repository/fake, controller, model
construction, MaterialApp wrapping, loading progress) from
test/widget/user_progress_view_smoke_test.dart. Use a TEST-LOCAL outline (do
not import the frozen file's private outline):
  m-a / testId t-a: lesson l-a1 [c-a1, c-a2]
  m-b / testId t-b: no lessons
Mark classes complete ONLY via public UserProgressModel/controller calls that
the existing frozen tests already use (look in
test/widget/user_progress_view_smoke_test.dart and
test/unit/model/progress/user_progress_test_lock_test.dart). Add no model
methods. Use tester.pump(), never pumpAndSettle. Default surface size.

Test names (prefix exactly):
1. 'CONTRACT-MT3 locked: no class complete shows "Test locked: complete c-a1"'
2. 'CONTRACT-MT3 partial: c-a1 complete shows "Test locked: complete c-a2"'
3. 'CONTRACT-MT3 unlocked: all classes complete shows "Test unlocked"'
4. 'CONTRACT-MT3 empty module: m-b shows "Test unlocked"'
5. 'CONTRACT-MT3 live update: completing the last class after first pump flips m-a to "Test unlocked" (same widget, one pump)'
6. 'CONTRACT-MT3 not loaded: progress_empty shown and no _test_lock key exists'
7. 'CONTRACT-MT3 existing row: progress_module_m-a_test still reads "Test: not taken" and progress_sync_button is found'

Assert texts via tester.widget<Text>(find.byKey(...)).data with exact
strings.

## 3. Self-check (run these yourself, report output)
- flutter analyze            -> No issues found!
- flutter test --no-pub test/widget/user_progress_test_lock_view_smoke_test.dart -> All tests passed (7)
- flutter test --no-pub test/widget/user_progress_view_smoke_test.dart test/widget/app_flow_shell_progress_smoke_test.dart -> all pass
- bash scripts/guards/guard_mvc_boundaries.sh -> passes
- git status --porcelain     -> only the two files above (plus this packet)

Stop after reporting. Do not commit.
