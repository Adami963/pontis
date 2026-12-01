# Packet 26: GREEN fix for open issue 34 (Next after pass followed by failed retry)

Phase 7 Step 21b, ruling S-K4 = A1. GREEN packet for the frozen tests CONTRACT-P7-J1 and CONTRACT-P7-J2 in `test/widget/speech_next_after_retry_smoke_test.dart` (committed at 606667d).

## Rules (read first)
- You change exactly ONE file: `lib/src/view/speech_evaluation_view.dart`. Touch nothing else. Never touch `test/`, `integration_test/`, `scripts/`, `packets/`, the domain contract, the model or the controller. Never change a test.
- No public API change: no new, renamed or removed public members, constructor parameters or keys. No new imports of engines or `data/demo`.
- The view must not call model mutators (MVC guard). Reading model getters is allowed, and the view already does it.
- Do not run `dart format` on the file and do not reformat unrelated lines. The diff must be small and confined to the Next button.
- Never run `git`, `freeze_tests.sh`, `run_verify.sh`, `run_acceptance.sh` or `run_benchmarks.sh`.
- You may run only: `flutter analyze --no-pub lib/src/view/speech_evaluation_view.dart` and `flutter test --no-pub test/widget/speech_next_after_retry_smoke_test.dart test/widget/speech_evaluation_view_smoke_test.dart`.
- Do not grep the SRS for requirement IDs.

## The change
In `SpeechEvaluationView`, the `btn_next` ElevatedButton is currently enabled when the session status is idle AND the last result passed (`result?.passed == true`). Change the enabling condition to: status is idle AND (the last result passed OR the current phrase is already completed).

"Current phrase is already completed" is computed from existing model getters, in the same way the view already reads the model: `getCompletedCount() > getCurrentIndex()`. This holds because a phrase can only be left through Next (which requires it completed) or Skip (which marks it completed), so every phrase before the current one is completed; hence the count exceeds the index exactly when the current phrase is completed too. Do not add model API for this.

Keep the Next button's key, label, dispatch (`'next'`) and every other widget as they are. Add one short comment line above the condition mentioning issue 34 (S-K4).

## Done when
- `flutter analyze` reports no issues for the file.
- Both listed test files pass completely: J1 and J2 pass, and the existing speech view smoke tests still pass unchanged.
- Report the diff (it should be a few lines, in one hunk) and the test counts. Do not stage or commit anything.
