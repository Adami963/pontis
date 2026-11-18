import 'dart:math' as math;

import 'package:pontis/src/contract/domain_contract.dart';

/// Spaced repetition scheduler implementing the FSRS algorithm.
///
/// Open contract issues: (1) the controller layer must stamp
/// CardReview.reviewedAt with the rating moment, because the scheduler has no
/// clock; (2) getDueCards is intentionally unimplemented until a data source and
/// clock abstraction exist; (3) parameters are the FSRS-4.5 defaults and are
/// not optimized per user. Resolve before the controller layer is built.
class FSRSScheduler {
  static const List<double> _w = <double>[
    0.4872,
    1.4003,
    3.7145,
    13.8206,
    5.1618,
    1.2298,
    0.8975,
    0.031,
    1.6474,
    0.1367,
    1.0461,
    2.1072,
    0.0793,
    0.3246,
    1.587,
    0.2272,
    2.8755,
  ];

  static const double _retention = 0.9;
  static const double _minDifficulty = 1.0;
  static const double _maxDifficulty = 10.0;

  /// Creates an instance of [FSRSScheduler].
  FSRSScheduler();

  /// Schedules the next review for [review] given a recall [rating].
  ///
  /// This method never reads a system clock; the caller must stamp
  /// [CardReview.reviewedAt] with the moment of the rating.
  ///
  /// A [CardReview.stability] equal to 0.0 indicates a card that has never been
  /// reviewed. Later reviews assume the card was reviewed on time (target
  /// retrievability 0.9). Default FSRS-4.5 parameters are used for calculation,
  /// and difficulty is kept within 1.0 to 10.0 inclusive.
  ///
  /// A rating of [Rating.again] gives an interval of 0 days, while other ratings
  /// yield an interval of at least 1 day. No maximum interval is applied
  /// because the SRS does not define one.
  ///
  /// Throws [CardSchedulingException] if [review] parameters (negative or NaN
  /// stability or difficulty) or [rating] are invalid.
  CardReview schedule(CardReview review, Rating rating) {
    if (review.stability.isNaN || review.stability < 0.0) {
      throw const CardSchedulingException(
        'Card stability must be non-negative and finite.',
      );
    }
    if (review.difficulty.isNaN || review.difficulty < 0.0) {
      throw const CardSchedulingException(
        'Card difficulty must be non-negative and finite.',
      );
    }

    final int g = switch (rating) {
      Rating.again => 1,
      Rating.hard => 2,
      Rating.good => 3,
      Rating.easy => 4,
    };

    final double stability;
    final double difficulty;

    if (review.stability == 0.0) {
      stability = _w[g - 1];
      difficulty = _clampDifficulty(_w[4] - _w[5] * (g - 3));
    } else {
      final double s = review.stability;
      final double d = _clampDifficulty(review.difficulty);
      const double r = _retention;

      difficulty = _clampDifficulty(
        _w[7] * _w[4] + (1 - _w[7]) * (d - _w[6] * (g - 3)),
      );

      if (g == 1) {
        stability = math.min(
          s,
          _w[11] *
              math.pow(d, -_w[12]) *
              (math.pow(s + 1, _w[13]) - 1) *
              math.exp(_w[14] * (1 - r)),
        );
      } else {
        final double hardPenalty = (g == 2) ? _w[15] : 1.0;
        final double easyBonus = (g == 4) ? _w[16] : 1.0;
        stability = s *
            (1 +
                math.exp(_w[8]) *
                    (11 - d) *
                    math.pow(s, -_w[9]) *
                    (math.exp(_w[10] * (1 - r)) - 1) *
                    hardPenalty *
                    easyBonus);
      }
    }

    final int intervalDays;
    if (rating == Rating.again) {
      intervalDays = 0;
    } else {
      final int rounded = stability.round();
      intervalDays = rounded < 1 ? 1 : rounded;
    }

    return CardReview(
      cardId: review.cardId,
      reviewedAt: review.reviewedAt,
      rating: rating,
      stability: stability,
      difficulty: difficulty,
      dueDate: review.reviewedAt.add(Duration(days: intervalDays)),
    );
  }

  /// Returns cards that are currently due for review for [userId].
  List<Flashcard> getDueCards(String userId) {
    throw UnimplementedError('Pending implementation.');
  }

  static double _clampDifficulty(double difficulty) {
    if (difficulty < _minDifficulty) {
      return _minDifficulty;
    }
    if (difficulty > _maxDifficulty) {
      return _maxDifficulty;
    }
    return difficulty;
  }
}
