# Packet 25: RED test for open issue 34 (Next after pass followed by failed retry)

Phase 7 Step 21b, ruling S-K4 = A1. This is a RED packet: you add ONE new test file, and one of its two tests is expected to FAIL.

## Rules (read first)
- You write exactly one new file: `test/widget/speech_next_after_retry_smoke_test.dart`. Touch no other file. Never edit existing tests, `lib/`, `scripts/`, `integration_test/` or the domain contract.
- Never run `git`, `freeze_tests.sh`, `run_verify.sh`, `run_acceptance.sh` or `run_benchmarks.sh`.
- You may run only: `flutter analyze --no-pub test/widget/speech_next_after_retry_smoke_test.dart` and `flutter test --no-pub test/widget/speech_next_after_retry_smoke_test.dart`.
- Do not grep the SRS for requirement IDs. The IDs below are final.
- Use `await tester.pump(...)` only. Never `pumpAndSettle`. No timers, no real keys, no network.
- Tests read model state through getters only and act through taps (keys) on the view. Never call a model mutator from the test body (MVC guard).

## Defect being specified (issue 34)
In `SpeechEvaluationView`, the `btn_next` button is enabled only when the status is idle AND the last result passed. After a phrase has been passed, `btn_mic` ("Record") is still usable. Starting a new recording clears the last result, so a failed retry leaves the screen with a failed result and a disabled Next, although the model still counts the phrase as completed (the pass is never undone). Only Skip remains. Expected behaviour: once the current phrase has been passed, Next stays enabled, including after a failed retry.

## What to read before writing (do not change them)
1. `test/widget/speech_evaluation_view_smoke_test.dart` -- copy its way of building the model, controller, engine fakes and view, its pump helper style and imports. Reuse the same fakes or DEMO engine it uses.
2. `lib/src/view/speech_evaluation_view.dart` -- keys: `btn_mic` (label Record / Stop / Checking...), `btn_next`, `btn_skip`, `spe_result_pass`, `spe_result_fail`, `spe_counter`.
3. `lib/src/model/pronunciation/speech_evaluation_model.dart` and the DEMO speech engine in `lib/src/data/demo/demo_speech_engine.dart` (it fails some attempts and matches others; check how the attempt counter works, per phrase or global). If the DEMO engine cannot give the pass-then-fail order, use a scripted fake transcriber/capture exactly the way the existing smoke test or `test/unit/model/pronunciation/` tests do. Latency must be zero. No mic denial.

## Tests (one file, one group with a plain label such as 'Speech Next after retry', which must not contain an ID)
Test names must START with the ID, exactly as below.

1. `CONTRACT-P7-J1: Next stays enabled after a pass followed by a failed retry`
   - Load a phrase set with at least two phrases and show the view.
   - Attempt A passes: tap `btn_mic` (Record), pump, tap `btn_mic` (Stop), pump until `spe_result_pass` is present and the button label is Record again. Assert `btn_next` is enabled.
   - Attempt B fails on the SAME phrase: tap Record, Stop, pump until `spe_result_fail` is present and the label is Record again.
   - Assert the model getter `getCompletedCount()` is 1 (the pass was kept) and `getCurrentIndex()` is still 0.
   - Assert `btn_next` is enabled. This final assertion must fail in RED, as an ASSERTION failure (not an exception).
   - Optionally finish by tapping Next and asserting `getCurrentIndex()` is 1.
2. `CONTRACT-P7-J2: Next stays disabled after a failed first attempt`
   - Fresh phrase, first attempt fails: assert `spe_result_fail` is present and `btn_next` is disabled. This test must PASS in RED (it guards against widening the rule too far). Also assert `getCompletedCount()` is 0.

Enabled check: find the `ElevatedButton` that carries the key and read `onPressed != null`.

## Done when
- `flutter analyze` reports no issues for the file.
- `flutter test` on the file shows exactly 2 tests: J2 passes, J1 fails with an assertion on `btn_next`. Report both results and the failure message. If J1 errors with an exception instead (not an assertion), fix the test, do not touch lib/.
- Report the file's line count. Do not stage or commit anything.
