import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'fsrs_scheduler.dart';

/// MVC Model managing flashcard review sessions.
class FlashcardModel extends AbstractModel {
  /// Spaced repetition scheduler responsible for card intervals.
  final FSRSScheduler _scheduler;

  /// Active cards loaded for the review session.
  List<Flashcard> _cards = <Flashcard>[];

  /// Zero-based index of the card currently presented.
  int _currentIndex = 0;

  /// Indicates whether the active flashcard is flipped to show its back.
  bool _isFlipped = false;

  /// Clock used to stamp [CardReview.reviewedAt] when a card is rated.
  ///
  /// Injected for deterministic tests; defaults to [DateTime.now].
  final DateTime Function() _clock;

  /// Creates a [FlashcardModel] with the provided [_scheduler] and an
  /// optional [clock] (defaults to [DateTime.now]).
  FlashcardModel(this._scheduler, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  /// Loads [cards] into the active study session.
  void loadCards(List<Flashcard> cards) {
    _cards = cards;
    _currentIndex = 0;
    throw UnimplementedError('Pending implementation.');
  }

  /// Flips the current flashcard to reveal the reverse side.
  void flipCard() {
    _isFlipped = !_isFlipped;
    throw UnimplementedError('Pending implementation.');
  }

  /// Rates the current flashcard using spaced repetition [rating].
  ///
  /// Throws [CardSchedulingException] if no active card is loaded or scheduling fails.
  void rateCurrentCard(Rating rating) {
    _scheduler;
    _clock;
    throw UnimplementedError('Pending implementation.');
  }

  /// Randomizes the presentation order of cards.
  void shuffleCards() {
    throw UnimplementedError('Pending implementation.');
  }

  /// Retrieves cards due for review for [userId].
  List<Flashcard> getDueCards(String userId) {
    throw UnimplementedError('Pending implementation.');
  }

  /// Returns the flashcard currently presented for review.
  Flashcard? getCurrentCard() {
    _cards;
    _currentIndex;
    throw UnimplementedError('Pending implementation.');
  }

  /// Returns the count of remaining unreviewed cards in this session.
  int getRemainingCount() {
    throw UnimplementedError('Pending implementation.');
  }

  /// Indicates whether the current card is currently flipped.
  bool isFlipped() {
    _isFlipped;
    throw UnimplementedError('Pending implementation.');
  }
}
