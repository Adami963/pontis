import 'package:pontis/src/contract/domain_contract.dart';

/// Spaced repetition scheduler implementing the FSRS algorithm.
class FSRSScheduler {
  /// Creates an instance of [FSRSScheduler].
  FSRSScheduler();

  /// Schedules the next review for [review] given a recall [rating].
  ///
  /// Throws [CardSchedulingException] if [review] parameters or [rating] are invalid.
  CardReview schedule(CardReview review, Rating rating) {
    throw UnimplementedError('Pending implementation.');
  }

  /// Returns cards that are currently due for review for [userId].
  List<Flashcard> getDueCards(String userId) {
    throw UnimplementedError('Pending implementation.');
  }
}
