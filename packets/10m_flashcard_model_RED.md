# PACKET 10M-RED: FlashcardModel Unit Tests

### CRITICAL REQUIREMENTS ###
You are an expert test engineer operating on Fedora Linux in a STRICT RED SESSION.
Strictly adhere to the policies in AGENTS.md.
You may READ ONLY these files:
  - AGENTS.md
  - docs/srs/SRS_Project_Description.md (section 3.2.1 only)
  - lib/src/contract/domain_contract.dart
  - packages/mvc_framework/lib/ (all files)
  - lib/src/model/flashcard/flashcard_model.dart (skeleton: read only)
  - lib/src/model/flashcard/fsrs_scheduler.dart (read only)
  - test/unit/model/flashcard/fsrs_scheduler_test.dart (FROZEN: read only, for CardReview style)
Do NOT read anything under lib/src/controller/ or lib/src/view/.
Create EXACTLY ONE file: test/unit/model/flashcard/flashcard_model_test.dart.
Do NOT create, modify, or delete any other file (no lib/, scripts/, packets/, existing tests, test/.test_manifest.sha256).
Every test name MUST begin with its requirement ID followed by a colon (e.g. "SRS-3.2.1.3-FGI-1: ...").
Tests must compile cleanly and FAIL because FlashcardModel methods throw UnimplementedError.
Do NOT run git add, git commit, scripts/freeze_tests.sh, or scripts/run_verify.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: Known API
- `FlashcardModel(FSRSScheduler scheduler, {DateTime Function()? clock})` extends AbstractModel.
- Mutators: `loadCards(List<Flashcard>)`, `flipCard()`, `rateCurrentCard(Rating)`, `shuffleCards()`.
- Queries: `getCurrentCard()` -> `Flashcard?`, `getRemainingCount()` -> `int`, `isFlipped()` -> `bool`.
- `getDueCards` is OUT OF SCOPE (deferred). Do not call it.
- `FSRSScheduler()` has a no-arg constructor and `CardReview schedule(CardReview review, Rating rating)`.
- `AbstractModel.addModelListener(ModelListener)`; listeners receive `modelChanged(ModelEvent)`;
  `ModelEvent` has fields `source`, `message`, `payload`.
- `CardSchedulingException` comes from the contract.

## Step 2: Approved behaviour (rulings M1-M10)
1. loadCards stores a COPY of the list, resets to the first card, un-flips. Empty list allowed.
2. Before any load, or after an empty load, getCurrentCard() is null and getRemainingCount() is 0.
3. getRemainingCount() = cards not yet rated in this session.
4. flipCard toggles isFlipped() when a card is active; with no active card it is a no-op:
   no throw, stays unflipped, NO notification.
5. rateCurrentCard(r): builds an input CardReview for the current card and calls
   scheduler.schedule(input, r) exactly once, then advances to the next card and un-flips.
   - input.reviewedAt == the injected clock's value at the moment of rating.
   - First review of a card: input.stability == 0.0 and input.difficulty == 0.0.
   - Later review of the same card id (e.g. after re-loading it): input.stability and
     input.difficulty equal the PREVIOUS schedule() result for that card. Review history
     persists across loadCards.
   - With no active card (nothing loaded, empty deck, or deck finished): throws
     CardSchedulingException, does NOT call the scheduler, sends NO notification.
   - After the last card is rated: getCurrentCard() is null, getRemainingCount() is 0.
6. shuffleCards randomizes ONLY the not-yet-rated cards, keeps the remaining count, un-flips.
   Never assert a specific order.
7. Each successful mutation (loadCards, flipCard with a card, rateCurrentCard, shuffleCards)
   sends EXACTLY ONE ModelEvent whose source is identical to the model. Rejected calls send none.

## Step 3: Test doubles and fixtures (define inside the test file)
```dart
class RecordingScheduler extends FSRSScheduler {
  final List<(CardReview, Rating)> inputs = <(CardReview, Rating)>[];
  final List<CardReview> outputs = <CardReview>[];

  @override
  CardReview schedule(CardReview review, Rating rating) {
    inputs.add((review, rating));
    final CardReview result = super.schedule(review, rating);
    outputs.add(result);
    return result;
  }
}

class RecordingListener implements ModelListener {
  final List<ModelEvent> events = <ModelEvent>[];

  @override
  void modelChanged(ModelEvent event) => events.add(event);
}
```
- Fixed clock: a mutable `DateTime now = DateTime.utc(2026, 1, 1, 9);` passed as `clock: () => now`.
- Cards: three `Flashcard(id: 'c1'|'c2'|'c3', frontText: ..., backText: ..., audioUrl: '')`.
- setUp may ONLY construct the scheduler, listener, clock, cards, and model and register the
  listener. Do NOT call any model mutator in setUp; each test calls what it needs.
- To observe order after shuffling, rate through the deck and collect getCurrentCard() ids.

## Step 4: Required tests (exactly 28)
| # | ID | Test |
|---|----|------|
| 1 | SRS-3.2.1.2-SR-1 | after loading [c1,c2,c3], getCurrentCard() is c1 (same instance) and isFlipped() is false |
| 2 | SRS-3.2.1.3-PI-1 | after loading 3 cards, getRemainingCount() is 3 |
| 3 | SRS-3.2.1.2-SR-1 | loading an empty list gives getCurrentCard() null and getRemainingCount() 0 |
| 4 | SRS-3.2.1.2-SR-1 | before any load, getCurrentCard() is null and getRemainingCount() is 0 |
| 5 | SRS-3.2.1.2-SR-1 | re-loading [c3] after flipping and rating resets: current c3, remaining 1, not flipped |
| 6 | CONTRACT-LoadCopies | clearing the caller's list after loadCards leaves current c1 and remaining 3 |
| 7 | SRS-3.2.1.3-FGI-1 | flipCard sets isFlipped() true; a second flipCard sets it false |
| 8 | SRS-3.2.1.3-FGI-1 | flipCard does not change getCurrentCard() or getRemainingCount() |
| 9 | SRS-3.2.1.3-RAF-2 | rating c1 Good calls schedule once with cardId c1, reviewedAt == clock, stability 0.0, difficulty 0.0, rating good |
| 10 | SRS-3.2.1.2-SR-3 | after rating c1, current is c2, not flipped, remaining 2 |
| 11-14 | SRS-3.2.1.3-RAF-1 | one test per Rating value: the rating passed to schedule equals the rating given (a loop with interpolated names is allowed) |
| 15 | SRS-3.2.1.3-RAF-2 | advancing the clock to a later time before rating c2 stamps input.reviewedAt with that later time |
| 16 | SRS-3.2.1.3-RAF-2 | rate c1, re-load [c1], advance clock, rate again: second input has the first output's stability and difficulty and the new reviewedAt |
| 17 | SRS-3.2.1.2-SR-3 | after rating all three cards, getCurrentCard() is null and getRemainingCount() is 0 |
| 18 | CONTRACT-NoActiveCard | rateCurrentCard with nothing loaded throws CardSchedulingException and schedule is never called |
| 19 | CONTRACT-NoActiveCard | rateCurrentCard after the deck is finished throws CardSchedulingException |
| 20 | CONTRACT-NoActiveCard | flipCard with no active card does not throw, isFlipped() stays false, zero events |
| 21 | SRS-3.2.1.3-OR-1 | shuffling a fresh deck keeps remaining 3 and the presented ids (rated through) are exactly {c1,c2,c3} |
| 22 | SRS-3.2.1.3-OR-1 | after rating c1 then shuffling, the cards presented afterwards are exactly {c2,c3} (c1 never reappears) |
| 23 | SRS-3.2.1.3-OR-1 | shuffling after a flip leaves isFlipped() false |
| 24 | CONTRACT-ModelNotify | loadCards sends exactly one event whose source is the model |
| 25 | CONTRACT-ModelNotify | flipCard with an active card sends exactly one event |
| 26 | CONTRACT-ModelNotify | rateCurrentCard sends exactly one event |
| 27 | CONTRACT-ModelNotify | shuffleCards sends exactly one event |
| 28 | CONTRACT-ModelNotify | a rejected rateCurrentCard (nothing loaded) sends zero events |
For event-count tests, clear the listener's events after any setup mutations inside the test,
then perform the one action under test. Use `same(model)` for the source check.
Exception tests use specific matchers: `throwsA(isA<CardSchedulingException>())`.

## Step 5: Verification
Execute:
```bash
flutter analyze test/unit/model/flashcard/flashcard_model_test.dart
flutter test test/unit/model/flashcard/flashcard_model_test.dart
git status --short
```
Confirm:
1. Analyzer: "No issues found!".
2. 28 tests run, 0 pass, 28 fail, every failure caused by UnimplementedError('Pending implementation.').
   If ANY test passes, it is defective: fix the test.
3. git status shows ONLY `?? test/unit/model/flashcard/flashcard_model_test.dart`.

### CRITICAL REQUIREMENTS ###
Do NOT modify lib/src/model/flashcard/flashcard_model.dart or any file other than the one test file.
Do NOT run git add, git commit, freeze_tests.sh, or run_verify.sh.
Report: "RED MODEL SUITE COMPLETE: 28 tests verified failing. Awaiting human gate."
### CRITICAL REQUIREMENTS ###
