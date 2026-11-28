# PACKET 10A-RED: Flashcard Controller Unit Tests

### CRITICAL REQUIREMENTS ###
You are an expert test engineer operating on Fedora Linux in a STRICT RED SESSION.
Strictly adhere to the policies in AGENTS.md.
You may READ ONLY these files:
  - AGENTS.md
  - docs/srs/SRS_Project_Description.md (section 3.2.1 only)
  - lib/src/contract/domain_contract.dart
  - packages/mvc_framework/lib/ (all files)
  - lib/src/model/flashcard/flashcard_model.dart
  - lib/src/model/flashcard/fsrs_scheduler.dart
  - test/unit/model/flashcard/fsrs_scheduler_test.dart (ONLY to copy how FSRSScheduler is constructed)
Do NOT read or modify anything under lib/src/controller/. You are told its API below.
Create EXACTLY ONE file: test/unit/controller/flashcard_controller_test.dart.
Do NOT create, modify, or delete any other file (no lib/, scripts/, packets/, existing tests, test/.test_manifest.sha256).
Every test name MUST begin with its requirement ID (e.g. "REQ-CTRL-FLSH-01: ...").
Tests must compile cleanly and FAIL against the unimplemented controller stub.
Do NOT run git add, git commit, scripts/freeze_tests.sh, or scripts/run_verify.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: Known API (do not read the controller file)
- `FlashcardController` is at `package:pontis/src/controller/flashcard_controller.dart`.
- It has a no-argument constructor `FlashcardController()` and extends `AbstractController`
  (`setModel(Model)`, `getModel()`, `operation(String action, [dynamic parameter])`).
- Its `operation` currently throws `UnimplementedError('Pending implementation.')`.
- `FlashcardModel` (lib/src/model/flashcard/flashcard_model.dart) has constructor
  `FlashcardModel(FSRSScheduler scheduler)` and mutators `flipCard()`,
  `rateCurrentCard(Rating)`, `shuffleCards()`, `loadCards(List<Flashcard>)`.
  Every one of its methods currently throws UnimplementedError.
- `Flashcard` and `Rating` come from `package:pontis/src/contract/domain_contract.dart`.
  Construct cards as `Flashcard(id: ..., frontText: ..., backText: ..., audioUrl: ...)`.

## Step 2: Requirements under test
| ID | Behaviour | Traces to |
|----|-----------|-----------|
| REQ-CTRL-FLSH-01 | action 'flip' calls model.flipCard() exactly once | SRS-3.2.1.3-FGI-1 |
| REQ-CTRL-FLSH-02 | action 'rate' with a Rating calls model.rateCurrentCard exactly once with that same Rating (one test per Rating value: again, hard, good, easy) | SRS-3.2.1.3-RAF-1, SRS-3.2.1.3-RAF-2 |
| REQ-CTRL-FLSH-03 | action 'rate' with a payload that is not a Rating (null, the String 'good', the int 2) throws ArgumentError and makes ZERO model calls (one test per payload) | CONTRACT-ControllerPayload |
| REQ-CTRL-FLSH-04 | action 'shuffle' calls model.shuffleCards() exactly once | SRS-3.2.1.3-OR-1 |
| REQ-CTRL-FLSH-05 | action 'load' with a List<Flashcard> calls model.loadCards exactly once with the IDENTICAL list instance; payloads null, the String 'cards', and the List<String> ['a'] each throw ArgumentError with ZERO model calls (4 tests total) | SRS-3.2.1.2-SR-1 |
| REQ-CTRL-FLSH-06 | an unknown action ('jump', and the empty string '') throws UnsupportedError that is NOT an UnimplementedError, with ZERO model calls (2 tests) | CONTRACT-ControllerDispatch |
| REQ-CTRL-FLSH-07 | calling operation('flip') on a FlashcardController with NO model injected throws StateError | CONTRACT-ControllerDispatch |

Out of scope (do NOT test): navigation/'next' (SRS-3.2.1.3-NM-1, deferred), due reviews
and getDueCards (FDR-1/FDR-2, deferred), any clock or reviewedAt, FSRS interval values,
model state such as isFlipped() or getCurrentCard().

## Step 3: Write the test file
Create `test/unit/controller/flashcard_controller_test.dart` with:
1. Imports: `package:flutter_test/flutter_test.dart`, the contract, the controller,
   `flashcard_model.dart`, and `fsrs_scheduler.dart` (all via `package:pontis/...`).
2. A recording test double defined INSIDE this file. It must EXTEND FlashcardModel, must
   NOT call super in any overridden mutator, and must NOT override listener methods:
```dart
class RecordingFlashcardModel extends FlashcardModel {
  // Construct FSRSScheduler EXACTLY as test/unit/model/flashcard/fsrs_scheduler_test.dart does.
  RecordingFlashcardModel() : super(/* FSRSScheduler(...) */);

  final List<(String, Object?)> calls = <(String, Object?)>[];

  @override
  void flipCard() => calls.add(('flipCard', null));

  @override
  void rateCurrentCard(Rating rating) => calls.add(('rateCurrentCard', rating));

  @override
  void shuffleCards() => calls.add(('shuffleCards', null));

  @override
  void loadCards(List<Flashcard> cards) => calls.add(('loadCards', cards));
}
```
3. `setUp`: a fresh `RecordingFlashcardModel` and a `FlashcardController` with `setModel(model)`.
4. Assertions:
   - Dispatch tests: `expect(model.calls, equals([('flipCard', null)]))` style, exact list equality.
   - REQ-05 valid case: `calls.single.$1 == 'loadCards'` and `calls.single.$2` is `same(cards)`.
   - Error tests: `expect(() => controller.operation(...), throwsA(isA<ArgumentError>()))`
     (or `isA<StateError>()`), then `expect(model.calls, isEmpty)`.
   - REQ-06 MUST use `throwsA(allOf(isA<UnsupportedError>(), isNot(isA<UnimplementedError>())))`,
     because UnimplementedError implements UnsupportedError and would otherwise pass against the stub.
   - REQ-07 uses a separate `FlashcardController()` that never had setModel called.
5. Group tests by requirement ID. Total: exactly 16 tests.

## Step 4: Verification
Execute:
```bash
flutter analyze test/unit/controller/flashcard_controller_test.dart
flutter test test/unit/controller/flashcard_controller_test.dart
git status --short
```
Confirm:
1. Analyzer reports "No issues found!".
2. 16 tests run, 0 pass, 16 fail, and every failure is caused by UnimplementedError('Pending implementation.')
   thrown from FlashcardController.operation. If ANY test passes, the test is defective: fix the test.
3. git status shows ONLY `?? test/unit/controller/`.

### CRITICAL REQUIREMENTS ###
Do NOT modify lib/src/controller/flashcard_controller.dart or any file other than the one test file.
Do NOT run git add, git commit, freeze_tests.sh, or run_verify.sh.
Report: "RED CONTROLLER SUITE COMPLETE: 16 tests verified failing. Awaiting human gate."
### CRITICAL REQUIREMENTS ###
