# PACKET 15C-VIEW: UserProgressView Dashboard + DEMO ONLY pieces + Smoke Tests

### CRITICAL REQUIREMENTS ###
You are an expert Flutter engineer operating on Fedora Linux in a VIEW SESSION.
Strictly adhere to the policies in AGENTS.md.
You may CREATE or MODIFY ONLY these files:
  lib/src/view/user_progress_view.dart                (replace the stub entirely)
  lib/src/data/demo/demo_curriculum_outline.dart      (new)
  lib/src/data/demo/demo_progress_sync_service.dart   (new)
  lib/main_progress_demo.dart                         (new, temporary)
  <SMOKE_DIR>/user_progress_view_smoke_test.dart      (new; SMOKE_DIR = the directory that contains
                                                       auth_session_view_smoke_test.dart; find it with
                                                       `find test -name auth_session_view_smoke_test.dart`)
You may READ: lib/src/contract/domain_contract.dart, lib/src/model/progress/*.dart, lib/src/controller/user_progress_controller.dart,
lib/src/view/auth_session_view.dart and lib/src/view/onboarding_view.dart (THE view pattern to copy),
lib/src/data/demo/in_memory_demo_auth_service.dart (DEMO ONLY header pattern), lib/main.dart (wiring pattern),
the existing *_view_smoke_test.dart files (smoke-test pattern), packages/mvc_framework/lib/src/*.dart,
scripts/guards/guard_mvc_boundaries.sh.
Do NOT modify lib/src/model/, lib/src/controller/, lib/src/contract/, lib/main.dart, scripts/, packages/ or any existing test.
The domain contract is NEVER changed. Do NOT run git add, git commit, scripts/freeze_tests.sh or scripts/run_verify.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: UserProgressView (approved rulings PV1-PV6, G1)
- Copy the AuthSessionView pattern exactly: `import 'package:flutter/material.dart' hide View;`,
  `class UserProgressView extends StatefulWidget implements View`, constructor
  `UserProgressView({super.key, required UserProgressController controller, required UserProgressModel model,
  required CurriculumOutline outline})`, getController/getModel return them, setController/setModel throw
  UnsupportedError, the State implements ModelListener (initState add, didUpdateWidget re-subscribe, dispose remove,
  `if (mounted) setState(() {})`). Build a Scaffold/AppBar ONLY if AuthSessionView does (title 'My Progress').
- The ONLY `operation(` call in the file is inside one `_dispatch(String action, [Object? parameter])` helper.
  The view reads model GETTERS only and NEVER calls a model mutator. The view NEVER dispatches 'load' (PV2).
  No try/catch around dispatch; disabled buttons instead. No Radio widgets. No Form.
- getUserProgress() == null -> show Text('No progress loaded yet.', key: Key('progress_empty')) plus the sync area.
- Otherwise a ListView (fully expanded, NO ExpansionTile) with, in order:
  1. Overall: LinearProgressIndicator(value: pct/100, key: Key('progress_overall_bar')) and
     Text('Overall: ${pct.toStringAsFixed(0)}%', key: Key('progress_overall_percent')).
  2. One row per distinct outline languageCode in first-appearance order:
     Text('${code.toUpperCase()}: ${getLanguagePercent(code).toStringAsFixed(0)}%', key: Key('progress_language_$code')).
  3. For each outline module (title from the outline): Text(title, key: Key('progress_module_${id}_title')),
     LinearProgressIndicator(value: percentComplete/100), Text('${percentComplete.toStringAsFixed(0)}%', key: Key('progress_module_${id}_percent')),
     badge Text(key: Key('progress_module_${id}_badge')), and test line Text(key: Key('progress_module_${id}_test')):
     'Test: not taken' when testResult == null, else 'Test: best ${bestScore}, ${attempts} attempts'.
     Then for each lesson (outline order, index i): Text('Lesson ${i + 1}') and badge Text(key: Key('progress_lesson_${lessonId}_badge')).
     Then for each class: type label ('flashcard' -> 'Flashcards', 'fillInBlank' -> 'Fill in the blank',
     'pronunciation' -> 'Pronunciation') and badge Text(key: Key('progress_class_${classId}_badge')).
- Badges (PV4, text only, NO lock badges): exactly 'Complete', 'In progress', 'Not started'.
  Class: isClassComplete(id) ? 'Complete' : 'Not started'.
  Lesson: isComplete ? 'Complete' : (any of its classes complete ? 'In progress' : 'Not started').
  Module: testPassed ? 'Complete' : (any class complete or testResult != null ? 'In progress' : 'Not started').
- Sync area (always shown, PV6): Text('Pending sync: ${getPendingSyncCount()}', key: Key('progress_pending_count'));
  FilledButton(key: Key('progress_sync_button'), child: Text('Sync now'), onPressed: disabled (null) when isSyncing()
  or pending == 0, else () => _dispatch('sync')); while isSyncing() show
  CircularProgressIndicator(key: Key('progress_sync_spinner')).
  getLastSyncError() is SyncNetworkException -> Text(key: Key('progress_sync_error')) with EXACTLY:
  'No internet connection. Your progress is saved on this device and will sync when you reconnect.'
  any other non-null Exception -> same key with EXACTLY 'Sync failed. Your progress is saved on this device.'
  null -> no error text.

## Step 2: DEMO ONLY pieces (PV7) — every file starts with a DEMO ONLY doc comment like in_memory_demo_auth_service.dart
- demo_curriculum_outline.dart: `const CurriculumOutline demoCurriculumOutline` with
  m-es-1 'Spanish 1' es testId 't-es-1': lesson l-es-1 [c-es-1 flashcard 10, c-es-2 fillInBlank 5], lesson l-es-2 [c-es-3 pronunciation 4];
  m-fr-1 'French 1' fr testId 't-fr-1': lesson l-fr-1 [c-fr-1 flashcard 8].
- demo_progress_sync_service.dart: `class DemoProgressSyncService implements ProgressSyncService`,
  constructor `DemoProgressSyncService({int failFirstPushes = 1})`; pushRecords awaits
  Future<void>.delayed(const Duration(milliseconds: 600)), then while failures remain decrements and throws
  SyncNetworkException('demo-progress', 'DEMO ONLY: simulated offline'); otherwise completes (discards items).
- lib/main_progress_demo.dart (temporary, removed in 15g): wire like lib/main.dart: CompletionRulesEngine(),
  SyncQueueManager(DemoProgressSyncService()), UserProgressModel(engine, queue, demoCurriculumOutline),
  UserProgressController()..setModel(model); then THROUGH THE CONTROLLER: operation('load', 'demo-user'),
  operation('recordClass', (classId: 'c-es-1', completedItems: 10)), operation('recordClass', (classId: 'c-es-3', completedItems: 4)),
  operation('recordAttempt', TestAttempt(id: 'demo-a1', testId: 't-fr-1', userId: 'demo-user',
  startedAt: DateTime.utc(2026, 1, 1), score: 70, passed: false)); runApp(MaterialApp(home: <view as C5 entries do>)).
  No DateTime.now() anywhere in these files.

## Step 3: Smoke tests (exactly 12; group = ID; names in SINGLE quotes starting with '<ID>: ')
Fixture (in the test file): outline m1 'Spanish 1' es t1: l1 [c1 flashcard 2, c2 fillInBlank 2];
m2 'French 1' fr t2: l2 [c3 pronunciation 1]. Real CompletionRulesEngine, real SyncQueueManager with a
FakeProgressSyncService (received list, Completer? gate, Object? errorToThrow), real UserProgressModel with
clock: () => DateTime.utc(2026, 3, 1), SpyUserProgressController extends UserProgressController (records every
(action, parameter) then calls super) with setModel(model). Tests may call MODEL mutators directly to arrange state.
Pump with `await tester.pump();` (repeat up to 3 times after async work). NEVER pumpAndSettle. No DateTime.now().
Always complete any gate you create.
CONTRACT-ProgressViewSetup (2):
 1. before load: 'No progress loaded yet.' shown (progress_empty); sync button disabled; 'Pending sync: 0'.
 2. setController and setModel throw UnsupportedError.
SRS-3.2.6.2-SR-2 (1):
 3. after model.loadProgress('u1') + pump: titles 'Spanish 1' and 'French 1'; 'Overall: 0%'; every module, lesson and
    class badge is 'Not started'; both test lines 'Test: not taken'.
SRS-3.2.6.3-PDV-1 (2):
 4. load, recordClassProgress('c1', 2): 'Overall: 20%'; m1 percent '33%'; c1 badge 'Complete'; c2 'Not started';
    l1 'In progress'; m1 'In progress'; m2 'Not started'.
 5. load, complete c1 and c2: l1 'Complete', m1 'In progress'; then a passing t1 attempt: m1 'Complete'.
SRS-3.2.6.3-MLT-1 (1):
 6. load, complete c1: 'ES: 33%' and 'FR: 0%'.
SRS-3.2.6.3-MTH-1 (1):
 7. load: m1 'Test: not taken'; t1 attempts score 60 then 80 (passed false): 'Test: best 80, 2 attempts'.
SRS-3.2.6.3-OPS-2 (3):
 8. load, complete c1: 'Pending sync: 1' and button enabled; tap it: spy recorded exactly one ('sync', null);
    after pumps 'Pending sync: 0' and button disabled.
 9. gate held: tap sync, pump: spinner shown and button disabled; complete gate, pumps: spinner gone.
10. load and record c1 and one attempt with pumps in between: spy recorded NO calls (the view never dispatches by itself).
CONTRACT-OfflineAlert (2):
11. errorToThrow = SyncNetworkException('progress', 'offline'): tap sync, pumps: progress_sync_error shows exactly
    'No internet connection. Your progress is saved on this device and will sync when you reconnect.'; pending still 1;
    then errorToThrow = null, tap again, pumps: no progress_sync_error; pending 0.
12. errorToThrow = const FormatException('bad payload'): tap sync, pumps: progress_sync_error shows exactly
    'Sync failed. Your progress is saved on this device.'

## Step 4: Verification (run ONLY these)
```bash
flutter analyze
flutter test <SMOKE_DIR>/user_progress_view_smoke_test.dart
bash scripts/guards/guard_mvc_boundaries.sh "$PWD"
```
Expected: "No issues found!"; 12/12 pass; "GUARD PASSED: MVC architectural boundaries strictly honored."
Fix only the five files you own. Do NOT run run_verify.sh, freeze_tests.sh, git add or git commit.

### CRITICAL REQUIREMENTS ###
Only the five files above. Never modify the contract, model, controller, lib/main.dart, scripts or existing tests.
Report: "VIEW COMPLETE: UserProgressView 12/12 smoke tests passing, MVC guard passed. Awaiting human gate."
### CRITICAL REQUIREMENTS ###
