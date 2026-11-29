# PACKET 13P-RED: UserProgressModel.getTestLock Tests (Component 4, ruling MT2)

### CRITICAL REQUIREMENTS ###
You are an expert test engineer operating on Fedora Linux in a STRICT RED SESSION.
Strictly adhere to the policies in AGENTS.md.
You may READ ONLY: lib/src/contract/domain_contract.dart, packages/mvc_framework/,
the files under lib/src/model/progress/ (signatures and doc comments, to construct a UserProgressModel),
the files under lib/src/data/ ONLY to see which sync-service interface exists (do not import lib/src/data/demo/),
and this packet.
Create EXACTLY ONE file: test/unit/model/progress/user_progress_test_lock_test.dart.
Do NOT create, modify, or delete any other file (nothing under lib/, scripts/, or other test files).
The ID CONTRACT-MT2 is a DERIVED ID. It does NOT appear in the SRS: do NOT grep the SRS for it.
Every test name MUST start with 'CONTRACT-MT2: ' inside group('CONTRACT-MT2', ...).
Tests must compile and FAIL against the current stub.
You may run ONLY:
  flutter analyze test/unit/model/progress/user_progress_test_lock_test.dart
  flutter test test/unit/model/progress/user_progress_test_lock_test.dart
NEVER run git add, git commit, scripts/freeze_tests.sh, or scripts/run_verify.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: Behaviour under test (approved ruling MT2)
`PrerequisiteNotMetException? getTestLock(String testId)` on UserProgressModel:
- Finds the outline module whose testId == testId. Unknown testId -> ArgumentError.
- If that module has NO classes (no lessons, or only lessons with no classes) -> returns null (unlocked),
  even when no user is loaded.
- Otherwise, if no user is loaded -> returns PrerequisiteNotMetException(moduleId, <first class id in outline order>).
- Otherwise returns null when every class of the module is complete (isClassComplete), else
  PrerequisiteNotMetException(moduleId, <first INCOMPLETE class id in outline order: lessons in order, classes in order>).
- Only classes of that module count. It is a pure read: no event, no sync-queue change.

## Step 2: Trace
| ID | Tests | Traces to |
|---|---|---|
| CONTRACT-MT2 | 11 | SRS-3.2.4.3-PCG-1, SRS-3.2.4.2-SR-1 |
TOTAL: exactly 11 test() cases. Do NOT generate extra tests with loops.

## Step 3: Fixtures
Use this test-only outline VERBATIM (import curriculum_outline.dart):
```dart
const CurriculumOutline lockOutline = CurriculumOutline(
  modules: <OutlineModule>[
    OutlineModule(
      id: 'm-a',
      languageCode: 'es',
      title: 'Module A',
      testId: 't-a',
      lessons: <OutlineLesson>[
        OutlineLesson(id: 'l-a1', classes: <OutlineClass>[
          OutlineClass(id: 'c-a1', classType: 'flashcard', itemCount: 2),
          OutlineClass(id: 'c-a2', classType: 'fillInBlank', itemCount: 3),
        ]),
        OutlineLesson(id: 'l-a2', classes: <OutlineClass>[
          OutlineClass(id: 'c-a3', classType: 'pronunciation', itemCount: 1),
        ]),
      ],
    ),
    OutlineModule(
      id: 'm-b',
      languageCode: 'es',
      title: 'Module B',
      testId: 't-b',
      lessons: <OutlineLesson>[],
    ),
    OutlineModule(
      id: 'm-c',
      languageCode: 'fr',
      title: 'Module C',
      testId: 't-c',
      lessons: <OutlineLesson>[
        OutlineLesson(id: 'l-c1', classes: <OutlineClass>[
          OutlineClass(id: 'c-c1', classType: 'flashcard', itemCount: 1),
        ]),
        OutlineLesson(id: 'l-c2', classes: <OutlineClass>[]),
      ],
    ),
  ],
);
```
Build the model as `UserProgressModel(CompletionRulesEngine(), SyncQueueManager(<fake>), lockOutline, clock: () => DateTime.utc(2026, 3, 1, 9))`.
The <fake> is the smallest test-local class implementing whatever service type SyncQueueManager's constructor requires;
every method of the fake must throw StateError('not used') or return an empty/never-completing result (no sync is triggered).
Complete a class ONLY via `model.recordClassProgress(classId, itemCount)` with the itemCount from the outline.
Use a syncThrow helper (returns the synchronously thrown object or null) for the one expected throw.
A small `SnapshotListener implements ModelListener` recording event messages is allowed for test i.
Never use DateTime.now(). Never import lib/src/data/demo/ or any controller.

## Step 4: Write EXACTLY these 11 tests (all inside group('CONTRACT-MT2', ...))
Call getTestLock DIRECTLY in every test except f. For an expected exception `x`, assert
`isA<PrerequisiteNotMetException>()` and `x.moduleId` / `x.uncompletedItem`.
 a. no user loaded: getTestLock('t-a') -> ('m-a', 'c-a1').
 b. loadProgress('u-1'), nothing complete: getTestLock('t-a') -> ('m-a', 'c-a1').
 c. loaded; complete c-a1: getTestLock('t-a') -> ('m-a', 'c-a2').
 d. loaded; complete c-a3 then c-a1 (c-a2 left): getTestLock('t-a') -> ('m-a', 'c-a2')  (outline order, not completion order).
 e. loaded; complete c-a1, c-a2, c-a3: getTestLock('t-a') isNull.
 f. e = syncThrow(() => model.getTestLock('t-unknown')) -> isA<ArgumentError>().
 g. loaded: getTestLock('t-b') isNull (module with no lessons).
 h. NOT loaded: getTestLock('t-b') isNull (no classes => unlocked even before load).
 i. loaded; complete c-a1; record listener messages and getPendingSyncCount(); call getTestLock('t-a') twice ->
    listener messages and getPendingSyncCount() are unchanged (pure read).
 j. loaded; complete c-a1, c-a2, c-a3: getTestLock('t-c') -> ('m-c', 'c-c1')  (other module's classes do not count);
    then complete c-c1: getTestLock('t-c') isNull (empty lesson l-c2 does not block).
 k. load 'u-1'; complete c-a1, c-a2, c-a3; getTestLock('t-a') isNull; loadProgress('u-2'): getTestLock('t-a') -> ('m-a', 'c-a1').

## Step 5: Verification
  flutter analyze test/unit/model/progress/user_progress_test_lock_test.dart   (No issues found!)
  flutter test test/unit/model/progress/user_progress_test_lock_test.dart
Expected against the stub: 11 tests, 0 passing: 10 UnimplementedError errors (a-e, g-k) and 1 assertion failure (f).
If any test passes, or errors with anything other than UnimplementedError, fix the TEST.

### CRITICAL REQUIREMENTS ###
Do NOT modify lib/ or scripts/ or any other test file.
Do NOT run git add, git commit, freeze_tests.sh, or run_verify.sh.
Report exactly: "RED PROGRESS LOCK SUITE COMPLETE: 11 tests (1 failure + 10 error), all failing. Awaiting human gate."
### CRITICAL REQUIREMENTS ###
