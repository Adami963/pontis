# PACKET 10M-GREEN: FlashcardModel Implementation

### CRITICAL REQUIREMENTS ###
You are an expert Dart software engineer operating on Fedora Linux in a STRICT GREEN SESSION.
Strictly adhere to the policies in AGENTS.md.
You may READ ONLY these files:
  - AGENTS.md
  - test/unit/model/flashcard/flashcard_model_test.dart (FROZEN: read only)
  - test/unit/controller/flashcard_controller_test.dart (FROZEN: read only; its fake extends FlashcardModel)
  - lib/src/contract/domain_contract.dart
  - packages/mvc_framework/lib/ (all files)
  - lib/src/model/flashcard/fsrs_scheduler.dart (read only)
  - lib/src/model/flashcard/flashcard_model.dart (the file you will edit)
You may MODIFY EXACTLY ONE file: lib/src/model/flashcard/flashcard_model.dart.
You are STRICTLY FORBIDDEN from creating, editing, or deleting anything in test/, scripts/,
lib/src/contract/, lib/src/controller/, lib/src/view/, packages/, fsrs_scheduler.dart,
or test/.test_manifest.sha256.
Do NOT change the signature of the constructor or of any public method: the frozen controller
test overrides flipCard(), rateCurrentCard(Rating), shuffleCards(), loadCards(List<Flashcard>).
Do NOT import package:flutter, dart:ui, dart:io, or any networking package.
Do NOT call DateTime.now() directly; use the injected clock.
Do NOT implement getDueCards: it stays a stub (deferred by ruling M9).
Do NOT run git add, git commit, or scripts/freeze_tests.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: Implement the model
Replace the contents of `lib/src/model/flashcard/flashcard_model.dart` with:
```dart
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'fsrs_scheduler.dart';

/// MVC Model managing flashcard review sessions.
///
/// Every successful mutation sends exactly one [ModelEvent] whose source is
/// this model. Rejected calls send none.
class FlashcardModel extends AbstractModel {
  /// Spaced repetition scheduler responsible for card intervals.
  final FSRSScheduler _scheduler;

  /// Clock used to stamp [CardReview.reviewedAt] when a card is rated.
  ///
  /// Injected for deterministic tests; defaults to [DateTime.now].
  final DateTime Function() _clock;

  /// Active cards loaded for the review session (a private copy).
  List<Flashcard> _cards = <Flashcard>[];

  /// Zero-based index of the card currently presented.
  int _currentIndex = 0;

  /// Indicates whether the active flashcard is flipped to show its back.
  bool _isFlipped = false;

  /// Latest FSRS review result per card id. Persists across [loadCards].
  final Map<String, CardReview> _reviews = <String, CardReview>{};

  /// Creates a [FlashcardModel] with the provided [_scheduler] and an
  /// optional [clock] (defaults to [DateTime.now]).
  FlashcardModel(this._scheduler, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  /// Loads a copy of [cards] into the active study session, presenting the
  /// first card unflipped.
  void loadCards(List<Flashcard> cards) {
    _cards = List<Flashcard>.of(cards);
    _currentIndex = 0;
    _isFlipped = false;
    _notify('loadCards');
  }

  /// Flips the current flashcard to reveal the reverse side.
  ///
  /// Does nothing (and sends no event) when no card is active.
  void flipCard() {
    if (getCurrentCard() == null) {
      return;
    }
    _isFlipped = !_isFlipped;
    _notify('flipCard');
  }

  /// Rates the current flashcard using spaced repetition [rating], then
  /// advances to the next card unflipped.
  ///
  /// Throws [CardSchedulingException] if no active card is loaded or scheduling fails.
  void rateCurrentCard(Rating rating) {
    final Flashcard? card = getCurrentCard();
    if (card == null) {
      throw const CardSchedulingException('No active flashcard to rate.');
    }
    final DateTime reviewedAt = _clock();
    final CardReview? previous = _reviews[card.id];
    final CardReview input = CardReview(
      cardId: card.id,
      reviewedAt: reviewedAt,
      rating: rating,
      stability: previous?.stability ?? 0.0,
      difficulty: previous?.difficulty ?? 0.0,
      dueDate: previous?.dueDate ?? reviewedAt,
    );
    _reviews[card.id] = _scheduler.schedule(input, rating);
    _currentIndex++;
    _isFlipped = false;
    _notify('rateCurrentCard');
  }

  /// Randomizes the presentation order of the cards not yet rated.
  void shuffleCards() {
    final List<Flashcard> remaining = _cards.sublist(_currentIndex)..shuffle();
    _cards = <Flashcard>[..._cards.sublist(0, _currentIndex), ...remaining];
    _isFlipped = false;
    _notify('shuffleCards');
  }

  /// Retrieves cards due for review for [userId].
  ///
  /// Deferred (ruling M9): no data source exists yet.
  List<Flashcard> getDueCards(String userId) {
    throw UnimplementedError('Pending implementation.');
  }

  /// Returns the flashcard currently presented for review, or null when no
  /// card is active (nothing loaded, empty deck, or deck finished).
  Flashcard? getCurrentCard() =>
      _currentIndex < _cards.length ? _cards[_currentIndex] : null;

  /// Returns the count of remaining unreviewed cards in this session.
  int getRemainingCount() => _cards.length - _currentIndex;

  /// Indicates whether the current card is currently flipped.
  bool isFlipped() => _isFlipped;

  void _notify(String action) =>
      notifyChanged(ModelEvent(source: this, message: action));
}
```

## Step 2: Verification
Execute:
```bash
flutter analyze
flutter test test/unit/model/flashcard/flashcard_model_test.dart
flutter test test/unit/controller/flashcard_controller_test.dart
./scripts/run_verify.sh
git status --short
```
Confirm:
1. flutter analyze: "No issues found!".
2. Model suite 28/28 pass; controller suite still 16/16 pass.
3. run_verify.sh: all 6 gates pass (verify_frozen, 5 guards); full suite +150 with zero failures; exit 0.
4. git status shows ONLY ` M lib/src/model/flashcard/flashcard_model.dart`.

### CRITICAL REQUIREMENTS ###
Do NOT touch test files. Do NOT change any public signature.
Do NOT run git add or git commit.
Report: "GREEN MODEL COMPLETE: 28/28 model + 16/16 controller passing, run_verify.sh exit 0. Awaiting human review."
Pause execution and wait for human review.
### CRITICAL REQUIREMENTS ###
