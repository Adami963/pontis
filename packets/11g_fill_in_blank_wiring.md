# Packet 11g — Fill-in-the-Blank wiring: progress bridge + shell nav + main.dart (FW1–FW8)

## CRITICAL REQUIREMENTS (read first, obey throughout)
- NEVER run `git add`, `git commit`, `scripts/freeze_tests.sh`, or `scripts/run_verify.sh`.
- NEVER modify `lib/src/contract/domain_contract.dart` (RATIFIED BY HUMAN TEAM).
- NEVER modify any existing file under `test/`. You only CREATE the two new test files below.
- NEVER modify any file under `lib/src/model/`, `lib/src/view/fill_in_blank_view.dart`,
  any controller other than creating the new bridge, `scripts/`, or `packages/`.
- Files you may touch: CREATE `lib/src/controller/fill_in_blank_progress_bridge.dart`,
  EDIT `lib/src/view/app_flow_shell.dart`, EDIT `lib/main.dart`,
  CREATE `test/unit/controller/fill_in_blank_progress_bridge_test.dart`,
  CREATE `test/widget/app_flow_shell_fill_in_blank_smoke_test.dart`. Nothing else.
- SRS IDs below are DERIVED by the human team. Do NOT grep the SRS for them.
- Widget tests: use `pump()` / `pump(Duration)` only. NEVER `pumpAndSettle`.
- Supabase has no keys: tests use fakes only; no network.

## Read before writing (read fully, do not edit)
- `lib/src/controller/flashcard_progress_bridge.dart`  ← the pattern to mirror
- `test/unit/controller/flashcard_progress_bridge_test.dart`  ← test pattern to mirror
- `lib/src/view/app_flow_shell.dart`
- `test/widget/app_flow_shell_progress_smoke_test.dart`  ← fakes + sign-in/onboarding helper to mirror
- `lib/src/model/fillinblank/fill_in_blank_model.dart` (read-only)
- `lib/src/view/fill_in_blank_view.dart` (read-only)
- `lib/src/data/demo/demo_fill_in_blank_set.dart` (read-only; shows FillInBlankExercise/WordTile constructor shape)
- `lib/main.dart`

## Part 1 — CREATE lib/src/controller/fill_in_blank_progress_bridge.dart (FW1–FW3)
Pure Dart: NO `package:flutter` import. Mirror the import style of flashcard_progress_bridge.dart.
Reads model getters only; dispatches ONLY via `progressController.operation(...)`.
Use this logic exactly (if `isEvaluated` / `getExercise` / exercise `id` differ in
signature — getter vs method — match the real code and REPORT the difference):

```dart
/// Records fill-in-the-blank progress (SRS-3.2.6.3-HCR-2; rulings FW1–FW3).
/// On each false→true transition of isEvaluated(), the current exercise id is
/// added to a set of distinct submitted ids. If the set grew and user progress
/// is loaded, dispatches 'recordClass' with the cumulative distinct count.
class FillInBlankProgressBridge implements ModelListener {
  FillInBlankProgressBridge({
    required FillInBlankModel fillInBlankModel,
    required UserProgressController progressController,
    required UserProgressModel progressModel,
    required String classId,
  })  : _fillInBlankModel = fillInBlankModel,
        _progressController = progressController,
        _progressModel = progressModel,
        _classId = classId,
        _wasEvaluated = fillInBlankModel.isEvaluated() {
    _fillInBlankModel.addModelListener(this);
  }

  final FillInBlankModel _fillInBlankModel;
  final UserProgressController _progressController;
  final UserProgressModel _progressModel;
  final String _classId;
  final Set<String> _submittedIds = <String>{};
  bool _wasEvaluated;
  bool _disposed = false;

  @override
  void modelChanged(ModelEvent event) {
    if (_disposed) return;
    final bool isEvaluated = _fillInBlankModel.isEvaluated();
    final bool justSubmitted = isEvaluated && !_wasEvaluated;
    _wasEvaluated = isEvaluated;
    if (!justSubmitted) return;
    final String? exerciseId = _fillInBlankModel.getExercise()?.id;
    if (exerciseId == null || !_submittedIds.add(exerciseId)) return;
    if (_progressModel.getUserProgress() == null) return; // FW3: id still counted
    _progressController.operation(
      'recordClass',
      (classId: _classId, completedItems: _submittedIds.length),
    );
  }

  /// Idempotent.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _fillInBlankModel.removeModelListener(this);
  }
}
```

## Part 2 — EDIT lib/src/view/app_flow_shell.dart (FW4)
1. Add an optional constructor parameter + field `final FillInBlankView? fillInBlankView;`
   (named, optional, default null). Do not rename/reorder/remove any existing parameter.
2. Add `void _openFillInBlank()` that does
   `Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => widget.fillInBlankView!));`
   mirroring how `_openProgress` is written.
3. In `build`, after the existing auth and onboarding branches (unchanged):
   - If progress is NOT enabled AND `widget.fillInBlankView == null` → `return widget.flashcardView;` (unchanged behaviour).
   - Otherwise return the existing `Material(Column[Expanded(flashcardView), Padding(all 8, ...)])`
     but the Padding child becomes:
     `Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [`
     `  if (_progressEnabled) <the existing nav_progress OutlinedButton, unchanged>,`
     `  if (widget.fillInBlankView != null) OutlinedButton(key: const Key('nav_fill_in_blank'), onPressed: _openFillInBlank, child: const Text('Fill in the Blank')),`
     `])`
4. Do not call any model mutator. Do not change any other existing behaviour.

## Part 3 — EDIT lib/main.dart (FW5)
Add, mirroring the existing flashcard/progress wiring style:
- `final FillInBlankModel fillInBlankModel = FillInBlankModel(AnswerChecker());`
- `final FillInBlankController fillInBlankController = FillInBlankController()..setModel(fillInBlankModel);`
- `final FillInBlankView fillInBlankView = FillInBlankView(controller: fillInBlankController, model: fillInBlankModel, exercises: demoFillInBlankSet());`
- `fillInBlankController.setView(fillInBlankView);` ONLY if the existing controllers in main.dart call setView; otherwise mirror what they do and report it.
- A `FillInBlankProgressBridge(fillInBlankModel: ..., progressController: <existing UserProgressController>, progressModel: <existing UserProgressModel>, classId: demoFillInBlankClassId)`
  kept alive EXACTLY the way main.dart keeps the existing FlashcardProgressBridge alive.
- Pass `fillInBlankView: fillInBlankView` to AppFlowShell.
- Comment above the block: `// DEMO ONLY: fill-in-the-blank set c-es-2 (Phase 6 Component 2, FW5).`
`flutter analyze` must report no issues.

## Part 4 — CREATE test/unit/controller/fill_in_blank_progress_bridge_test.dart (7 tests)
Mirror flashcard_progress_bridge_test.dart: `_InstantFakeProgressSyncService`,
`_SpyUserProgressController` (records `(action, parameter)` then calls super),
a real `UserProgressModel(CompletionRulesEngine(), SyncQueueManager(fake), _testOutline, clock: fixed)`.
`_testOutline`: one module/lesson with ONE class `OutlineClass(id: 'cF', classType: 'fillInBlank', itemCount: 5)`.
Use a real `FillInBlankModel(AnswerChecker(), random: Random(1))` driven DIRECTLY through its
methods (loadExercise / placeTile or placeInFirstEmptySlot / removeTile / submit / reset).
Define TEST-LOCAL const exercises (copy the constructor shape from demo_fill_in_blank_set.dart;
do NOT import the demo file): at least two single-blank exercises with distinct ids, each with
a correct tile and one distractor tile. Helper `_fillAndSubmit(model, exercise, bank, {bool correct = true})`.
Assert on `spy.calls` filtered to action 'recordClass', comparing payloads by record equality,
e.g. `(classId: 'cF', completedItems: 1)`.

Test names MUST start with the ID shown:
1. `SRS-3.2.6.3-HCR-2: first submit records completedItems 1` (user loaded via progressModel.loadProgress('u1') before the bridge is built)
2. `SRS-3.2.6.3-HCR-2: a second distinct exercise records completedItems 2` (exact list [1, 2])
3. `SRS-3.2.6.3-HCR-2: a wrong answer still counts as a submission` (submit wrong → 1 dispatch with 1)
4. `CONTRACT-FB10: reset and resubmit of the same exercise does not dispatch again` (exactly 1 dispatch total)
5. `CONTRACT-FB10: no dispatch before user progress is loaded; the count carries over` (submit ex1 with no user → 0 calls; loadProgress('u1'); submit ex2 → exactly one call with completedItems 2)
6. `CONTRACT-FB10: load, place and remove events do not dispatch` (0 recordClass calls)
7. `CONTRACT-FB10: dispose stops dispatches and is idempotent` (dispose twice without error, then submit → 0 calls)

## Part 5 — CREATE test/widget/app_flow_shell_fill_in_blank_smoke_test.dart (3 tests)
Copy the fakes and the shell pump + sign-in + onboarding helper from
app_flow_shell_progress_smoke_test.dart (adapted: add a `withFillInBlank`/`withProgress`
choice and build a real FillInBlankModel/Controller/View with ONE test-local single-blank exercise).
Navigation after a push/pop: `await tester.pump(); await tester.pump(const Duration(seconds: 1));`.
1. `CONTRACT-FB12: without progress wiring, the Fill in the Blank button is shown` (nav_fill_in_blank found; nav_progress not found)
2. `CONTRACT-FB12: tapping Fill in the Blank opens the exercise screen and back returns` (tap → fib_counter found with "Exercise 1 of 1"; `tester.pageBack()` → fib_counter gone, nav_fill_in_blank found)
3. `CONTRACT-FB12: with progress wiring, both nav buttons are shown` (nav_progress and nav_fill_in_blank both found)

## Self-check before reporting (you MAY run these; do NOT run run_verify.sh)
- `flutter analyze` → No issues found.
- `flutter test --no-pub test/unit/controller/fill_in_blank_progress_bridge_test.dart test/widget/app_flow_shell_fill_in_blank_smoke_test.dart` → 10 passing.
- `flutter test --no-pub` → all passing.
- `grep -n "package:flutter" lib/src/controller/fill_in_blank_progress_bridge.dart` → no output.

## Report
List every file created/edited, any signature differences you matched (getter vs method),
how main.dart keeps the bridges alive, and the self-check outputs.

## CRITICAL REQUIREMENTS (repeat)
No git add/commit, no freeze_tests.sh, no run_verify.sh. No edits to the contract, existing
tests, models, the FillInBlankView, scripts or packages. Only the 5 files listed. pump(), never pumpAndSettle.
