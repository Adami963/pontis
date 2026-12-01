# Packet 21b — Fix screen-leave race in sync idempotency test (ruling S-F8)

Edit EXACTLY ONE file: integration_test/edge/sync_idempotency_test.dart.
Do not create, edit or delete any other file. Do not run git add, git commit,
scripts/freeze_tests.sh or scripts/run_verify.sh.

## Change 1 — replace the private helper `_leaveScreen` (top of file) with:

    Future<void> _leaveScreen(WidgetTester tester, Key gone) async {
      await tester.pageBack();
      for (int i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        if (find.byKey(gone).evaluate().isEmpty) {
          await pumpFrames(tester);
          return;
        }
      }
      fail('_leaveScreen: $gone still present after 40 frames');
    }

## Change 2 — update EVERY call of `_leaveScreen(tester)` in the file
(including inside the other private helpers) to pass the key of the screen
being left:
- leaving My Progress (the screen opened by openProgress):
  `_leaveScreen(tester, const Key('progress_overall_percent'))`
- leaving the finished module test screen (after answerModuleTest):
  `_leaveScreen(tester, const Key('mt_summary'))`

## Rules
- Change nothing else: no test names, IDs, comments, imports, expectations,
  answer lists or step order. Do not remove or loosen any `expect`.
- No pumpAndSettle, Future.delayed or Timer.
- Then run once:
  `flutter test --no-pub integration_test/edge/sync_idempotency_test.dart -d linux`
  and report the result. If anything fails, stop and report; do not change
  assertions.
