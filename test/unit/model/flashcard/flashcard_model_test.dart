import 'package:flutter_test/flutter_test.dart';
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/flashcard/flashcard_model.dart';
import 'package:pontis/src/model/flashcard/fsrs_scheduler.dart';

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

void main() {
  late RecordingScheduler scheduler;
  late RecordingListener listener;
  late DateTime now;
  late Flashcard c1;
  late Flashcard c2;
  late Flashcard c3;
  late FlashcardModel model;

  setUp(() {
    scheduler = RecordingScheduler();
    listener = RecordingListener();
    now = DateTime.utc(2026, 1, 1, 9);
    c1 = const Flashcard(
      id: 'c1',
      frontText: 'Hola',
      backText: 'Hello',
      audioUrl: '',
    );
    c2 = const Flashcard(
      id: 'c2',
      frontText: 'Gracias',
      backText: 'Thank you',
      audioUrl: '',
    );
    c3 = const Flashcard(
      id: 'c3',
      frontText: 'Adiós',
      backText: 'Goodbye',
      audioUrl: '',
    );
    model = FlashcardModel(scheduler, clock: () => now);
    model.addModelListener(listener);
  });

  test(
    'SRS-3.2.1.2-SR-1: after loading [c1, c2, c3], getCurrentCard() is c1 and isFlipped() is false',
    () {
      model.loadCards(<Flashcard>[c1, c2, c3]);

      expect(model.getCurrentCard(), same(c1));
      expect(model.isFlipped(), isFalse);
    },
  );

  test(
    'SRS-3.2.1.3-PI-1: after loading 3 cards, getRemainingCount() is 3',
    () {
      model.loadCards(<Flashcard>[c1, c2, c3]);

      expect(model.getRemainingCount(), equals(3));
    },
  );

  test(
    'SRS-3.2.1.2-SR-1: loading an empty list gives getCurrentCard() null and getRemainingCount() 0',
    () {
      model.loadCards(<Flashcard>[]);

      expect(model.getCurrentCard(), isNull);
      expect(model.getRemainingCount(), equals(0));
    },
  );

  test(
    'SRS-3.2.1.2-SR-1: before any load, getCurrentCard() is null and getRemainingCount() is 0',
    () {
      expect(model.getCurrentCard(), isNull);
      expect(model.getRemainingCount(), equals(0));
    },
  );

  test(
    'SRS-3.2.1.2-SR-1: re-loading [c3] after flipping and rating resets to c3, remaining 1, not flipped',
    () {
      model.loadCards(<Flashcard>[c1, c2]);
      model.flipCard();
      model.rateCurrentCard(Rating.good);
      model.flipCard();

      model.loadCards(<Flashcard>[c3]);

      expect(model.getCurrentCard(), same(c3));
      expect(model.getRemainingCount(), equals(1));
      expect(model.isFlipped(), isFalse);
    },
  );

  test(
    'CONTRACT-LoadCopies: clearing the caller list after loadCards leaves current c1 and remaining 3',
    () {
      final List<Flashcard> callerCards = <Flashcard>[c1, c2, c3];
      model.loadCards(callerCards);
      callerCards.clear();

      expect(model.getCurrentCard(), same(c1));
      expect(model.getRemainingCount(), equals(3));
    },
  );

  test(
    'SRS-3.2.1.3-FGI-1: flipCard sets isFlipped() true and a second flipCard sets it false',
    () {
      model.loadCards(<Flashcard>[c1, c2, c3]);

      model.flipCard();
      expect(model.isFlipped(), isTrue);

      model.flipCard();
      expect(model.isFlipped(), isFalse);
    },
  );

  test(
    'SRS-3.2.1.3-FGI-1: flipCard does not change getCurrentCard() or getRemainingCount()',
    () {
      model.loadCards(<Flashcard>[c1, c2, c3]);

      model.flipCard();

      expect(model.getCurrentCard(), same(c1));
      expect(model.getRemainingCount(), equals(3));
    },
  );

  test(
    'SRS-3.2.1.3-RAF-2: rating c1 Good calls schedule once with expected initial CardReview and rating good',
    () {
      model.loadCards(<Flashcard>[c1, c2, c3]);

      model.rateCurrentCard(Rating.good);

      expect(scheduler.inputs, hasLength(1));
      final (CardReview input, Rating rating) = scheduler.inputs.single;
      expect(input.cardId, equals('c1'));
      expect(input.reviewedAt, equals(now));
      expect(input.stability, equals(0.0));
      expect(input.difficulty, equals(0.0));
      expect(rating, equals(Rating.good));
    },
  );

  test(
    'SRS-3.2.1.2-SR-3: after rating c1, current is c2, not flipped, remaining 2',
    () {
      model.loadCards(<Flashcard>[c1, c2, c3]);
      model.flipCard();

      model.rateCurrentCard(Rating.good);

      expect(model.getCurrentCard(), same(c2));
      expect(model.isFlipped(), isFalse);
      expect(model.getRemainingCount(), equals(2));
    },
  );

  for (final Rating rating in Rating.values) {
    test(
      'SRS-3.2.1.3-RAF-1: rateCurrentCard passes ${rating.name} to scheduler.schedule',
      () {
        model.loadCards(<Flashcard>[c1]);

        model.rateCurrentCard(rating);

        expect(scheduler.inputs, hasLength(1));
        expect(scheduler.inputs.single.$2, equals(rating));
      },
    );
  }

  test(
    'SRS-3.2.1.3-RAF-2: advancing the clock before rating c2 stamps input.reviewedAt with that later time',
    () {
      model.loadCards(<Flashcard>[c1, c2, c3]);
      model.rateCurrentCard(Rating.good);

      final DateTime later = now.add(const Duration(minutes: 15));
      now = later;
      model.rateCurrentCard(Rating.hard);

      expect(scheduler.inputs, hasLength(2));
      expect(scheduler.inputs[1].$1.cardId, equals('c2'));
      expect(scheduler.inputs[1].$1.reviewedAt, equals(later));
    },
  );

  test(
    'SRS-3.2.1.3-RAF-2: re-loading and re-rating c1 passes prior output stability and difficulty and new reviewedAt',
    () {
      model.loadCards(<Flashcard>[c1]);
      model.rateCurrentCard(Rating.good);
      final CardReview firstOutput = scheduler.outputs.single;

      model.loadCards(<Flashcard>[c1]);
      final DateTime later = now.add(const Duration(days: 1));
      now = later;
      model.rateCurrentCard(Rating.easy);

      expect(scheduler.inputs, hasLength(2));
      final CardReview secondInput = scheduler.inputs[1].$1;
      expect(secondInput.cardId, equals('c1'));
      expect(secondInput.stability, equals(firstOutput.stability));
      expect(secondInput.difficulty, equals(firstOutput.difficulty));
      expect(secondInput.reviewedAt, equals(later));
    },
  );

  test(
    'SRS-3.2.1.2-SR-3: after rating all three cards, getCurrentCard() is null and getRemainingCount() is 0',
    () {
      model.loadCards(<Flashcard>[c1, c2, c3]);

      model.rateCurrentCard(Rating.good);
      model.rateCurrentCard(Rating.good);
      model.rateCurrentCard(Rating.good);

      expect(model.getCurrentCard(), isNull);
      expect(model.getRemainingCount(), equals(0));
    },
  );

  test(
    'CONTRACT-NoActiveCard: rateCurrentCard with nothing loaded throws CardSchedulingException and never calls schedule',
    () {
      expect(
        () => model.rateCurrentCard(Rating.good),
        throwsA(isA<CardSchedulingException>()),
      );
      expect(scheduler.inputs, isEmpty);
    },
  );

  test(
    'CONTRACT-NoActiveCard: rateCurrentCard after the deck is finished throws CardSchedulingException',
    () {
      model.loadCards(<Flashcard>[c1]);
      model.rateCurrentCard(Rating.good);

      expect(
        () => model.rateCurrentCard(Rating.good),
        throwsA(isA<CardSchedulingException>()),
      );
    },
  );

  test(
    'CONTRACT-NoActiveCard: flipCard with no active card does not throw, isFlipped() stays false, zero events',
    () {
      model.flipCard();

      expect(model.isFlipped(), isFalse);
      expect(listener.events, isEmpty);
    },
  );

  test(
    'SRS-3.2.1.3-OR-1: shuffling a fresh deck keeps remaining 3 and presents all {c1, c2, c3}',
    () {
      model.loadCards(<Flashcard>[c1, c2, c3]);

      model.shuffleCards();

      expect(model.getRemainingCount(), equals(3));
      final List<String> presentedIds = <String>[];
      while (model.getCurrentCard() != null) {
        presentedIds.add(model.getCurrentCard()!.id);
        model.rateCurrentCard(Rating.good);
      }
      expect(presentedIds, hasLength(3));
      expect(presentedIds.toSet(), equals(<String>{'c1', 'c2', 'c3'}));
    },
  );

  test(
    'SRS-3.2.1.3-OR-1: after rating c1 then shuffling, presented cards afterwards are exactly {c2, c3}',
    () {
      model.loadCards(<Flashcard>[c1, c2, c3]);
      model.rateCurrentCard(Rating.good);

      model.shuffleCards();

      final List<String> presentedIds = <String>[];
      while (model.getCurrentCard() != null) {
        presentedIds.add(model.getCurrentCard()!.id);
        model.rateCurrentCard(Rating.good);
      }
      expect(presentedIds, hasLength(2));
      expect(presentedIds.toSet(), equals(<String>{'c2', 'c3'}));
    },
  );

  test(
    'SRS-3.2.1.3-OR-1: shuffling after a flip leaves isFlipped() false',
    () {
      model.loadCards(<Flashcard>[c1, c2, c3]);
      model.flipCard();

      model.shuffleCards();

      expect(model.isFlipped(), isFalse);
    },
  );

  test(
    'CONTRACT-ModelNotify: loadCards sends exactly one event whose source is the model',
    () {
      listener.events.clear();

      model.loadCards(<Flashcard>[c1, c2, c3]);

      expect(listener.events, hasLength(1));
      expect(listener.events.single.source, same(model));
    },
  );

  test(
    'CONTRACT-ModelNotify: flipCard with an active card sends exactly one event',
    () {
      model.loadCards(<Flashcard>[c1, c2, c3]);
      listener.events.clear();

      model.flipCard();

      expect(listener.events, hasLength(1));
      expect(listener.events.single.source, same(model));
    },
  );

  test(
    'CONTRACT-ModelNotify: rateCurrentCard sends exactly one event',
    () {
      model.loadCards(<Flashcard>[c1, c2, c3]);
      listener.events.clear();

      model.rateCurrentCard(Rating.good);

      expect(listener.events, hasLength(1));
      expect(listener.events.single.source, same(model));
    },
  );

  test(
    'CONTRACT-ModelNotify: shuffleCards sends exactly one event',
    () {
      model.loadCards(<Flashcard>[c1, c2, c3]);
      listener.events.clear();

      model.shuffleCards();

      expect(listener.events, hasLength(1));
      expect(listener.events.single.source, same(model));
    },
  );

  test(
    'CONTRACT-ModelNotify: a rejected rateCurrentCard (nothing loaded) sends zero events',
    () {
      listener.events.clear();

      expect(
        () => model.rateCurrentCard(Rating.good),
        throwsA(isA<CardSchedulingException>()),
      );
      expect(listener.events, isEmpty);
    },
  );
}
