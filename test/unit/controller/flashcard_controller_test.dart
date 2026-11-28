import 'package:flutter_test/flutter_test.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/flashcard_controller.dart';
import 'package:pontis/src/model/flashcard/flashcard_model.dart';
import 'package:pontis/src/model/flashcard/fsrs_scheduler.dart';

class RecordingFlashcardModel extends FlashcardModel {
  RecordingFlashcardModel() : super(FSRSScheduler());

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

void main() {
  late RecordingFlashcardModel model;
  late FlashcardController controller;

  setUp(() {
    model = RecordingFlashcardModel();
    controller = FlashcardController()..setModel(model);
  });

  group('REQ-CTRL-FLSH-01', () {
    test("REQ-CTRL-FLSH-01: action 'flip' calls model.flipCard() exactly once",
        () {
      controller.operation('flip');

      expect(model.calls, equals(<(String, Object?)>[('flipCard', null)]));
    });
  });

  group('REQ-CTRL-FLSH-02', () {
    for (final Rating rating in Rating.values) {
      test(
          "REQ-CTRL-FLSH-02: action 'rate' with ${rating.name} calls model.rateCurrentCard once with $rating",
          () {
        controller.operation('rate', rating);

        expect(
          model.calls,
          equals(<(String, Object?)>[('rateCurrentCard', rating)]),
        );
      });
    }
  });

  group('REQ-CTRL-FLSH-03', () {
    test(
        "REQ-CTRL-FLSH-03: action 'rate' with null payload throws ArgumentError and makes zero model calls",
        () {
      expect(
        () => controller.operation('rate', null),
        throwsA(isA<ArgumentError>()),
      );
      expect(model.calls, isEmpty);
    });

    test(
        "REQ-CTRL-FLSH-03: action 'rate' with String 'good' throws ArgumentError and makes zero model calls",
        () {
      expect(
        () => controller.operation('rate', 'good'),
        throwsA(isA<ArgumentError>()),
      );
      expect(model.calls, isEmpty);
    });

    test(
        "REQ-CTRL-FLSH-03: action 'rate' with int 2 throws ArgumentError and makes zero model calls",
        () {
      expect(
        () => controller.operation('rate', 2),
        throwsA(isA<ArgumentError>()),
      );
      expect(model.calls, isEmpty);
    });
  });

  group('REQ-CTRL-FLSH-04', () {
    test(
        "REQ-CTRL-FLSH-04: action 'shuffle' calls model.shuffleCards() exactly once",
        () {
      controller.operation('shuffle');

      expect(
        model.calls,
        equals(<(String, Object?)>[('shuffleCards', null)]),
      );
    });
  });

  group('REQ-CTRL-FLSH-05', () {
    test(
        "REQ-CTRL-FLSH-05: action 'load' with List<Flashcard> calls model.loadCards once with identical list instance",
        () {
      final List<Flashcard> cards = <Flashcard>[
        const Flashcard(
          id: 'card-1',
          frontText: 'Hola',
          backText: 'Hello',
          audioUrl: 'assets/audio/hola.mp3',
        ),
        const Flashcard(
          id: 'card-2',
          frontText: 'Gracias',
          backText: 'Thank you',
          audioUrl: 'assets/audio/gracias.mp3',
        ),
      ];

      controller.operation('load', cards);

      expect(model.calls, hasLength(1));
      expect(model.calls.single.$1, equals('loadCards'));
      expect(model.calls.single.$2, same(cards));
    });

    test(
        "REQ-CTRL-FLSH-05: action 'load' with null payload throws ArgumentError and makes zero model calls",
        () {
      expect(
        () => controller.operation('load', null),
        throwsA(isA<ArgumentError>()),
      );
      expect(model.calls, isEmpty);
    });

    test(
        "REQ-CTRL-FLSH-05: action 'load' with String 'cards' throws ArgumentError and makes zero model calls",
        () {
      expect(
        () => controller.operation('load', 'cards'),
        throwsA(isA<ArgumentError>()),
      );
      expect(model.calls, isEmpty);
    });

    test(
        "REQ-CTRL-FLSH-05: action 'load' with List<String> ['a'] throws ArgumentError and makes zero model calls",
        () {
      expect(
        () => controller.operation('load', <String>['a']),
        throwsA(isA<ArgumentError>()),
      );
      expect(model.calls, isEmpty);
    });
  });

  group('REQ-CTRL-FLSH-06', () {
    test(
        "REQ-CTRL-FLSH-06: unknown action 'jump' throws UnsupportedError (not UnimplementedError) with zero model calls",
        () {
      expect(
        () => controller.operation('jump'),
        throwsA(
          allOf(
            isA<UnsupportedError>(),
            isNot(isA<UnimplementedError>()),
          ),
        ),
      );
      expect(model.calls, isEmpty);
    });

    test(
        "REQ-CTRL-FLSH-06: unknown action '' throws UnsupportedError (not UnimplementedError) with zero model calls",
        () {
      expect(
        () => controller.operation(''),
        throwsA(
          allOf(
            isA<UnsupportedError>(),
            isNot(isA<UnimplementedError>()),
          ),
        ),
      );
      expect(model.calls, isEmpty);
    });
  });

  group('REQ-CTRL-FLSH-07', () {
    test(
        "REQ-CTRL-FLSH-07: calling operation('flip') with no model injected throws StateError",
        () {
      final FlashcardController unattached = FlashcardController();

      expect(
        () => unattached.operation('flip'),
        throwsA(isA<StateError>()),
      );
    });
  });
}
