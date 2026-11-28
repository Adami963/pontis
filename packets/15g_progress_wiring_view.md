# PACKET 15G-VIEW: Progress Wiring (navigation, SR-1 bridge, PCR-1) + Smoke Tests

### CRITICAL REQUIREMENTS ###
You are an expert Flutter engineer operating on Fedora Linux in a VIEW/WIRING SESSION.
Strictly adhere to the policies in AGENTS.md.
You may CREATE, MODIFY or DELETE ONLY these files:
  lib/src/view/app_flow_shell.dart                          (modify)
  lib/src/controller/flashcard_progress_bridge.dart         (new)
  lib/main.dart                                             (modify)
  lib/src/data/demo/demo_curriculum_outline.dart            (modify: ONLY c-es-1 itemCount 10 -> 3)
  lib/main_progress_demo.dart                               (DELETE)
  test/widget/app_flow_shell_progress_smoke_test.dart       (new)
  test/unit/controller/flashcard_progress_bridge_test.dart  (new)
You may READ: lib/src/contract/domain_contract.dart, lib/src/model/**, lib/src/controller/**, lib/src/view/**,
lib/src/data/demo/**, lib/main_progress_demo.dart (before deleting it), packages/mvc_framework/lib/src/*.dart,
test/widget/app_flow_shell_smoke_test.dart (harness pattern ONLY; it is FROZEN), the other test/widget/*_smoke_test.dart files.
Do NOT modify lib/src/model/, lib/src/contract/, existing files in lib/src/controller/, any other view, scripts/, packages/
or ANY existing test (the 4 AppFlowShell tests are frozen and MUST keep passing unchanged).
The domain contract is NEVER changed. Do NOT run git add, git commit, scripts/freeze_tests.sh or scripts/run_verify.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: AppFlowShell (approved rulings W1, W2)
- Add OPTIONAL named constructor parameters (keep every existing parameter and the const constructor):
  `UserProgressController? progressController`, `UserProgressModel? progressModel`, `CurriculumOutline? outline`.
  "Progress enabled" = all three non-null.
- Update the class doc comment: router for Components 5 and 6; NOT an MVC View; its ONLY dispatch is the progress
  'load' (W2) and it hosts the My Progress navigation (W1).
- W2: private `_maybeLoadProgress()` called at the end of initState and in modelChanged (before setState): if progress
  enabled AND authModel.isAuthenticated() AND onboardingModel.isCompleted() AND authModel.getCurrentUser() != null,
  call `widget.progressController!.operation('load', user.id)`. Never call a model mutator directly. Never dispatch in build.
- W1 build: unchanged for the auth and onboarding branches. Post-onboarding branch: if progress NOT enabled return
  widget.flashcardView EXACTLY as today. If enabled return
  `Material(child: Column(children: [Expanded(child: widget.flashcardView), Padding(padding: const EdgeInsets.all(8),
   child: OutlinedButton(key: const Key('nav_progress'), onPressed: _openProgress, child: const Text('My Progress')))]))`.
- `_openProgress`: Navigator.of(context).push(MaterialPageRoute<void>(builder: ...)) showing
  `UserProgressView(controller: progressController!, model: progressModel!, outline: outline!)`.
  If UserProgressView builds its own Scaffold, push it directly; otherwise wrap it in
  `Scaffold(appBar: AppBar(title: const Text('My Progress')), body: <view>)`.

## Step 2: FlashcardProgressBridge (approved ruling W3, SR-1) — lib/src/controller/flashcard_progress_bridge.dart
- NO package:flutter import. `class FlashcardProgressBridge implements ModelListener`.
- Constructor `FlashcardProgressBridge({required FlashcardModel flashcardModel, required UserProgressController
  progressController, required UserProgressModel progressModel, required String classId})`: stores them,
  `_lastRemaining = _deckSize = flashcardModel.getRemainingCount()`, then flashcardModel.addModelListener(this).
- `void dispose()` removes the listener (idempotent).
- modelChanged: final r = flashcardModel.getRemainingCount();
  if r > _lastRemaining: _deckSize = r (a new or reloaded deck);
  if _lastRemaining > 0 && r == 0 && _deckSize > 0 && progressModel.getUserProgress() != null:
     progressController.operation('recordClass', (classId: classId, completedItems: _deckSize));
  _lastRemaining = r.
  (Reads progress GETTERS only; dispatches only through the controller. Sticky completion in the model handles repeats, PCR-1.)
- Doc comment: DEMO deck-to-class mapping is configured in lib/main.dart (temporary, open issue 8).

## Step 3: Wiring (approved ruling W4)
- lib/main.dart: keep the existing flow. Add CompletionRulesEngine(), SyncQueueManager(DemoProgressSyncService()),
  UserProgressModel(engine, queue, demoCurriculumOutline), UserProgressController()..setModel(progressModel);
  FlashcardProgressBridge(flashcardModel: ..., progressController: ..., progressModel: ..., classId: 'c-es-1')
  constructed AFTER the deck 'load'; pass progressController, progressModel and outline: demoCurriculumOutline to AppFlowShell.
  Update the main() doc comment (Components 5 and 6 flow; DEMO ONLY auth and progress backends).
- demo_curriculum_outline.dart: change ONLY c-es-1 itemCount from 10 to 3 (matches the 3-card demo deck); add one
  doc-comment line saying so.
- Delete lib/main_progress_demo.dart.

## Step 4: Tests (exactly 11; group = ID; names in SINGLE quotes starting with '<ID>: ')
Never pumpAndSettle; use `await tester.pump();` and, after navigation, `await tester.pump(const Duration(milliseconds: 500));`.
No DateTime.now(); inject clocks (DateTime.utc(2026, 3, 1)). Spy controllers EXTEND the real controller, record
(action, parameter) and call super. Complete any gate you create.

A) test/widget/app_flow_shell_progress_smoke_test.dart (4): copy the frozen harness pattern (fake auth backend, sign-in
   and onboarding helpers) into THIS file; add a real UserProgressModel (real engine, SyncQueueManager with an instant fake
   ProgressSyncService, injected clock) with a SpyUserProgressController and a small outline (m1 'Spanish 1' es t1: l1 [c1 flashcard 3]).
   CONTRACT-ProgressNav:
    1. shell WITHOUT progress params: after sign-in + onboarding, FlashcardView found and find.byKey(Key('nav_progress')) findsNothing.
    2. shell WITH progress params: after sign-in + onboarding, FlashcardView findsOneWidget and nav_progress findsOneWidget.
    4. tap nav_progress, pump, pump 500 ms: UserProgressView findsOneWidget; pop the route
       (Navigator.of(tester.element(find.byType(UserProgressView))).pop()), pump, pump 500 ms: UserProgressView findsNothing,
       FlashcardView findsOneWidget.
   SRS-3.2.6.2-SR-2:
    3. with progress params: before onboarding completes the spy has NO 'load' call; after it completes the spy has at
       least one call, every call is ('load', <signed-in user id>), and progressModel.getUserProgress()!.userId equals that id.
B) test/unit/controller/flashcard_progress_bridge_test.dart (7): real FlashcardModel(FSRSScheduler(), clock: ...),
   real UserProgressModel with outline m1 es t1: l1 [cX flashcard 3], SyncQueueManager with an instant fake service,
   SpyUserProgressController..setModel(progressModel). Helper `completeDeck()` = for each card: do exactly what
   rateCurrentCard requires (flip first if required), then rateCurrentCard(<a valid Rating>). Three cards.
   SRS-3.2.6.2-SR-1:
    5. progress loaded ('u1'), deck of 3 loaded, bridge built, completeDeck(): spy has exactly one
       ('recordClass', (classId: 'cX', completedItems: 3)); progressModel.isClassComplete('cX') true; pending sync 1.
    6. rating 2 of 3 cards: spy has no calls; isClassComplete false.
    7. progress NOT loaded: completeDeck() does not throw; spy has no calls.
    8. bridge built BEFORE any deck is loaded (remaining 0), then loadCards(3 cards): spy has no calls;
       completeDeck(): exactly one 'recordClass' with completedItems 3.
   SRS-3.2.6.3-PCR-1:
    9. after completion, loadCards(same 3 cards) and completeDeck() again: spy has two 'recordClass' calls; isClassComplete
       still true; the c-class ClassCompletion.completedAt unchanged; pending sync still 1 (no second record).
   10. after completion, loadCards(same 3 cards): getCurrentCard() is not null and getRemainingCount() == 3 (review still
       possible); isClassComplete('cX') still true.
   CONTRACT-BridgeLifecycle:
   11. dispose() then completeDeck(): spy has no calls; calling dispose() twice does not throw.

## Step 5: Verification (run ONLY these)
```bash
flutter analyze
flutter test test/widget/app_flow_shell_smoke_test.dart
flutter test test/widget/app_flow_shell_progress_smoke_test.dart
flutter test test/unit/controller/flashcard_progress_bridge_test.dart
bash scripts/guards/guard_mvc_boundaries.sh "$PWD"
```
Expected: "No issues found!"; frozen shell tests 4/4; new 4/4 and 7/7; MVC guard passed.
Fix only the files you own. If a frozen test fails, fix the SHELL, never the test.

### CRITICAL REQUIREMENTS ###
Only the seven paths above. Never modify the contract, models, existing controllers, other views, scripts or existing tests.
Do NOT run run_verify.sh, freeze_tests.sh, git add or git commit.
Report: "WIRING COMPLETE: frozen shell 4/4, new shell 4/4, bridge 7/7, MVC guard passed. Awaiting human gate."
### CRITICAL REQUIREMENTS ###
