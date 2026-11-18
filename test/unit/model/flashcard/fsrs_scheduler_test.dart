import 'package:flutter_test/flutter_test.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/flashcard/fsrs_scheduler.dart';

final DateTime t0 = DateTime.utc(2026, 1, 1);
final DateTime t1 = DateTime.utc(2026, 4, 11);

int intervalDays(CardReview r) => r.dueDate.difference(r.reviewedAt).inDays;

CardReview newCard({DateTime? at}) {
  final timestamp = at ?? t0;
  return CardReview(
    cardId: 'card-001',
    reviewedAt: timestamp,
    rating: Rating.good,
    stability: 0.0,
    difficulty: 0.0,
    dueDate: timestamp,
  );
}

CardReview establishedCard({double difficulty = 5.0}) {
  return CardReview(
    cardId: 'card-001',
    reviewedAt: t0,
    rating: Rating.good,
    stability: 10.0,
    difficulty: difficulty,
    dueDate: t0.add(const Duration(days: 10)),
  );
}

CardReview reviewWith({
  required double stability,
  required double difficulty,
}) {
  return CardReview(
    cardId: 'card-001',
    reviewedAt: t0,
    rating: Rating.good,
    stability: stability,
    difficulty: difficulty,
    dueDate: t0.add(const Duration(days: 10)),
  );
}

void main() {
  late FSRSScheduler scheduler;

  setUp(() {
    scheduler = FSRSScheduler();
  });

  group('SRS-3.2.1.3-RAF-2', () {
    test(
        'SRS-3.2.1.3-RAF-2: new card rated Again sets intervalDays to 0 and dueDate equals reviewedAt',
        () {
      final card = newCard();
      final result = scheduler.schedule(card, Rating.again);
      expect(intervalDays(result), equals(0));
      expect(result.dueDate, equals(result.reviewedAt));
    });

    test('SRS-3.2.1.3-RAF-2: new card rated Hard gives intervalDays >= 1', () {
      final card = newCard();
      final result = scheduler.schedule(card, Rating.hard);
      expect(intervalDays(result), greaterThanOrEqualTo(1));
    });

    test('SRS-3.2.1.3-RAF-2: new card rated Good gives intervalDays >= 1', () {
      final card = newCard();
      final result = scheduler.schedule(card, Rating.good);
      expect(intervalDays(result), greaterThanOrEqualTo(1));
    });

    test(
        'SRS-3.2.1.3-RAF-2: new card Easy interval is strictly greater than Good interval',
        () {
      final card = newCard();
      final goodResult = scheduler.schedule(card, Rating.good);
      final easyResult = scheduler.schedule(card, Rating.easy);
      expect(intervalDays(easyResult), greaterThan(intervalDays(goodResult)));
    });

    test(
        'SRS-3.2.1.3-RAF-2: new card Hard interval is less than or equal to Good interval',
        () {
      final card = newCard();
      final hardResult = scheduler.schedule(card, Rating.hard);
      final goodResult = scheduler.schedule(card, Rating.good);
      expect(intervalDays(hardResult),
          lessThanOrEqualTo(intervalDays(goodResult)));
    });

    test(
        'SRS-3.2.1.3-RAF-2: new card stability is strictly ordered again < hard < good < easy',
        () {
      final card = newCard();
      final againResult = scheduler.schedule(card, Rating.again);
      final hardResult = scheduler.schedule(card, Rating.hard);
      final goodResult = scheduler.schedule(card, Rating.good);
      final easyResult = scheduler.schedule(card, Rating.easy);
      expect(againResult.stability, lessThan(hardResult.stability));
      expect(hardResult.stability, lessThan(goodResult.stability));
      expect(goodResult.stability, lessThan(easyResult.stability));
    });

    test('SRS-3.2.1.3-RAF-2: new card all four results have stability > 0', () {
      final card = newCard();
      final againResult = scheduler.schedule(card, Rating.again);
      final hardResult = scheduler.schedule(card, Rating.hard);
      final goodResult = scheduler.schedule(card, Rating.good);
      final easyResult = scheduler.schedule(card, Rating.easy);
      expect(againResult.stability, greaterThan(0.0));
      expect(hardResult.stability, greaterThan(0.0));
      expect(goodResult.stability, greaterThan(0.0));
      expect(easyResult.stability, greaterThan(0.0));
    });

    test(
        'SRS-3.2.1.3-RAF-2: new card difficulty is strictly ordered again > hard > good > easy',
        () {
      final card = newCard();
      final againResult = scheduler.schedule(card, Rating.again);
      final hardResult = scheduler.schedule(card, Rating.hard);
      final goodResult = scheduler.schedule(card, Rating.good);
      final easyResult = scheduler.schedule(card, Rating.easy);
      expect(againResult.difficulty, greaterThan(hardResult.difficulty));
      expect(hardResult.difficulty, greaterThan(goodResult.difficulty));
      expect(goodResult.difficulty, greaterThan(easyResult.difficulty));
    });

    test(
        'SRS-3.2.1.3-RAF-2: new card all four difficulties are between 1.0 and 10.0 inclusive',
        () {
      final card = newCard();
      final againResult = scheduler.schedule(card, Rating.again);
      final hardResult = scheduler.schedule(card, Rating.hard);
      final goodResult = scheduler.schedule(card, Rating.good);
      final easyResult = scheduler.schedule(card, Rating.easy);
      expect(againResult.difficulty, greaterThanOrEqualTo(1.0));
      expect(againResult.difficulty, lessThanOrEqualTo(10.0));
      expect(hardResult.difficulty, greaterThanOrEqualTo(1.0));
      expect(hardResult.difficulty, lessThanOrEqualTo(10.0));
      expect(goodResult.difficulty, greaterThanOrEqualTo(1.0));
      expect(goodResult.difficulty, lessThanOrEqualTo(10.0));
      expect(easyResult.difficulty, greaterThanOrEqualTo(1.0));
      expect(easyResult.difficulty, lessThanOrEqualTo(10.0));
    });

    test(
        'SRS-3.2.1.3-RAF-2: established card rated Again gives stability between 0 and 10.0 and intervalDays 0',
        () {
      final card = establishedCard();
      final result = scheduler.schedule(card, Rating.again);
      expect(result.stability, greaterThan(0.0));
      expect(result.stability, lessThan(10.0));
      expect(intervalDays(result), equals(0));
    });

    test(
        'SRS-3.2.1.3-RAF-2: established card rated Hard, Good, and Easy each give stability greater than 10.0',
        () {
      final card = establishedCard();
      final hardResult = scheduler.schedule(card, Rating.hard);
      final goodResult = scheduler.schedule(card, Rating.good);
      final easyResult = scheduler.schedule(card, Rating.easy);
      expect(hardResult.stability, greaterThan(10.0));
      expect(goodResult.stability, greaterThan(10.0));
      expect(easyResult.stability, greaterThan(10.0));
    });

    test(
        'SRS-3.2.1.3-RAF-2: established card stability is strictly ordered again < hard < good < easy',
        () {
      final card = establishedCard();
      final againResult = scheduler.schedule(card, Rating.again);
      final hardResult = scheduler.schedule(card, Rating.hard);
      final goodResult = scheduler.schedule(card, Rating.good);
      final easyResult = scheduler.schedule(card, Rating.easy);
      expect(againResult.stability, lessThan(hardResult.stability));
      expect(hardResult.stability, lessThan(goodResult.stability));
      expect(goodResult.stability, lessThan(easyResult.stability));
    });

    test(
        'SRS-3.2.1.3-RAF-2: established card intervals satisfy Hard >= 1, Hard <= Good, and Easy > Good',
        () {
      final card = establishedCard();
      final hardResult = scheduler.schedule(card, Rating.hard);
      final goodResult = scheduler.schedule(card, Rating.good);
      final easyResult = scheduler.schedule(card, Rating.easy);
      expect(intervalDays(hardResult), greaterThanOrEqualTo(1));
      expect(intervalDays(hardResult),
          lessThanOrEqualTo(intervalDays(goodResult)));
      expect(intervalDays(easyResult), greaterThan(intervalDays(goodResult)));
    });

    test(
        'SRS-3.2.1.3-RAF-2: established card Good within 0.5 of 5.0, Again > 5.0, Hard > 5.0, Good <= 5.0, Easy < 5.0',
        () {
      final card = establishedCard(difficulty: 5.0);
      final againResult = scheduler.schedule(card, Rating.again);
      final hardResult = scheduler.schedule(card, Rating.hard);
      final goodResult = scheduler.schedule(card, Rating.good);
      final easyResult = scheduler.schedule(card, Rating.easy);
      expect(againResult.difficulty, greaterThan(5.0));
      expect(hardResult.difficulty, greaterThan(5.0));
      expect(goodResult.difficulty, closeTo(5.0, 0.5));
      expect(easyResult.difficulty, lessThan(5.0));
    });

    test(
        'SRS-3.2.1.3-RAF-2: established card difficulty is strictly ordered again > hard > good > easy',
        () {
      final card = establishedCard();
      final againResult = scheduler.schedule(card, Rating.again);
      final hardResult = scheduler.schedule(card, Rating.hard);
      final goodResult = scheduler.schedule(card, Rating.good);
      final easyResult = scheduler.schedule(card, Rating.easy);
      expect(againResult.difficulty, greaterThan(hardResult.difficulty));
      expect(hardResult.difficulty, greaterThan(goodResult.difficulty));
      expect(goodResult.difficulty, greaterThan(easyResult.difficulty));
    });

    test(
        'SRS-3.2.1.3-RAF-2: established card with difficulty 10.0 rated Again has difficulty <= 10.0',
        () {
      final card = establishedCard(difficulty: 10.0);
      final result = scheduler.schedule(card, Rating.again);
      expect(result.difficulty, lessThanOrEqualTo(10.0));
    });

    test(
        'SRS-3.2.1.3-RAF-2: established card with difficulty 1.0 rated Easy has difficulty >= 1.0',
        () {
      final card = establishedCard(difficulty: 1.0);
      final result = scheduler.schedule(card, Rating.easy);
      expect(result.difficulty, greaterThanOrEqualTo(1.0));
    });

    test(
        'SRS-3.2.1.3-RAF-2: result preserves cardId, records given rating, and preserves reviewedAt',
        () {
      final card = establishedCard();
      for (final rating in [
        Rating.again,
        Rating.hard,
        Rating.good,
        Rating.easy
      ]) {
        final result = scheduler.schedule(card, rating);
        expect(result.cardId, equals('card-001'));
        expect(result.rating, equals(rating));
        expect(result.reviewedAt, equals(t0));
      }
    });

    test(
        'SRS-3.2.1.3-RAF-2: due date is a whole number of days from reviewedAt for all ratings',
        () {
      final card = establishedCard();
      for (final rating in [
        Rating.again,
        Rating.hard,
        Rating.good,
        Rating.easy
      ]) {
        final result = scheduler.schedule(card, rating);
        expect(result.dueDate.difference(result.reviewedAt).inMinutes % 1440,
            equals(0));
      }
    });

    test(
        'SRS-3.2.1.3-RAF-2: scheduling the same established card and rating twice gives equal stability, difficulty, and dueDate',
        () {
      final card = establishedCard();
      final first = scheduler.schedule(card, Rating.good);
      final second = scheduler.schedule(card, Rating.good);
      expect(first.stability, equals(second.stability));
      expect(first.difficulty, equals(second.difficulty));
      expect(first.dueDate, equals(second.dueDate));
    });

    test(
        'SRS-3.2.1.3-RAF-2: calendar shift invariance between t0 and t1 for new card rated Good',
        () {
      final card0 = newCard(at: t0);
      final card1 = newCard(at: t1);
      final result0 = scheduler.schedule(card0, Rating.good);
      final result1 = scheduler.schedule(card1, Rating.good);
      expect(result0.stability, equals(result1.stability));
      expect(result0.difficulty, equals(result1.difficulty));
      expect(intervalDays(result0), equals(intervalDays(result1)));
    });
  });

  group('CONTRACT-InvalidParams', () {
    test(
        'CONTRACT-InvalidParams: negative stability throws CardSchedulingException',
        () {
      final bad = reviewWith(stability: -1.0, difficulty: 5.0);
      expect(() => scheduler.schedule(bad, Rating.good),
          throwsA(isA<CardSchedulingException>()));
    });

    test(
        'CONTRACT-InvalidParams: negative difficulty throws CardSchedulingException',
        () {
      final bad = reviewWith(stability: 10.0, difficulty: -1.0);
      expect(() => scheduler.schedule(bad, Rating.good),
          throwsA(isA<CardSchedulingException>()));
    });

    test('CONTRACT-InvalidParams: NaN stability throws CardSchedulingException',
        () {
      final bad = reviewWith(stability: double.nan, difficulty: 5.0);
      expect(() => scheduler.schedule(bad, Rating.good),
          throwsA(isA<CardSchedulingException>()));
    });

    test(
        'CONTRACT-InvalidParams: NaN difficulty throws CardSchedulingException',
        () {
      final bad = reviewWith(stability: 10.0, difficulty: double.nan);
      expect(() => scheduler.schedule(bad, Rating.good),
          throwsA(isA<CardSchedulingException>()));
    });
  });
}
