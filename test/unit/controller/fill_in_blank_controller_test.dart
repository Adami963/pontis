// Trace table:
// | Test ID | Traces to |
// |---|---|
// | REQ-CTRL-FIB-01 | SRS-3.2.2.2-SR-1, CONTRACT-FB8 |
// | REQ-CTRL-FIB-02 | SRS-3.2.2.2-SR-1, SRS-3.2.2.3-WBG-1, CONTRACT-FB2 |
// | REQ-CTRL-FIB-03 | CONTRACT-FB8 |
// | REQ-CTRL-FIB-04 | SRS-3.2.2.2-SR-2, SRS-3.2.2.3-TBS-1, CONTRACT-FB3p |
// | REQ-CTRL-FIB-05 | CONTRACT-FB8 |
// | REQ-CTRL-FIB-06 | SRS-3.2.2.2-SR-3, SRS-3.2.2.3-TDR-1 |
// | REQ-CTRL-FIB-07 | CONTRACT-FB8 |
// | REQ-CTRL-FIB-08 | SRS-3.2.2.2-SR-4, SRS-3.2.2.3-RE-1 |
// | REQ-CTRL-FIB-09 | CONTRACT-FB4 |
// | REQ-CTRL-FIB-10 | CONTRACT-FB8 |
// | REQ-CTRL-FIB-11 | CONTRACT-FB8 |
// | REQ-CTRL-FIB-12 | CONTRACT-FB8 |

import 'package:flutter_test/flutter_test.dart';
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/fill_in_blank_controller.dart';
import 'package:pontis/src/model/fillinblank/answer_checker.dart';
import 'package:pontis/src/model/fillinblank/fill_in_blank_model.dart';

const Sentence _sentence = Sentence(
  text: 'La niña ___ pan',
  translation: 'The girl eats bread',
  languageCode: 'es',
  blanks: <Blank>[Blank(position: 2, correctAnswer: 'come')],
);

const FillInBlankExercise _exercise = FillInBlankExercise(
  id: 'fib-ctrl-1',
  prompt: 'Complete the sentence',
  hint: 'comer, 3rd person',
  sentence: _sentence,
);

const WordTile _tCome = WordTile(id: 't-come', text: 'come');
const WordTile _tCanta = WordTile(
  id: 't-canta',
  text: 'canta',
  isDistractor: true,
);

class RecordingFillInBlankModel extends FillInBlankModel {
  RecordingFillInBlankModel() : super(AnswerChecker());

  final List<(String, Object?)> calls = <(String, Object?)>[];
  Object? throwOnSubmit;

  @override
  void loadExercise(
    FillInBlankExercise exercise, {
    List<WordTile> wordBank = const <WordTile>[],
  }) {
    calls.add(('loadExercise', (exercise, wordBank)));
  }

  @override
  int placeInFirstEmptySlot(WordTile tile) {
    calls.add(('placeInFirstEmptySlot', tile));
    return 0;
  }

  @override
  void placeTile(WordTile tile, int slotIndex) {
    calls.add(('placeTile', (tile, slotIndex)));
  }

  @override
  void removeTile(int slotIndex) {
    calls.add(('removeTile', slotIndex));
  }

  @override
  bool submit() {
    calls.add(('submit', null));
    final Object? error = throwOnSubmit;
    if (error != null) {
      throw error;
    }
    return false;
  }

  @override
  void reset() {
    calls.add(('reset', null));
  }
}

class _ModelBoom implements Exception {}

class _OtherModel extends AbstractModel {}

void main() {
  late RecordingFillInBlankModel fake;
  late FillInBlankController controller;

  setUp(() {
    fake = RecordingFillInBlankModel();
    controller = FillInBlankController()..setModel(fake);
  });

  group('FillInBlankController', () {
    test(
      'REQ-CTRL-FIB-01: load with a FillInBlankExercise calls loadExercise once with that exercise and an empty word bank',
      () {
        controller.operation('load', _exercise);

        expect(fake.calls, hasLength(1));
        expect(fake.calls.single.$1, equals('loadExercise'));
        final (
          FillInBlankExercise loadedExercise,
          List<WordTile> loadedBank,
        ) = fake.calls.single.$2! as (FillInBlankExercise, List<WordTile>);
        expect(loadedExercise, same(_exercise));
        expect(loadedBank, isEmpty);
      },
    );

    test(
      'REQ-CTRL-FIB-02: load with (exercise, wordBank) record passes the same exercise and the same wordBank list',
      () {
        final List<WordTile> wordBank = <WordTile>[_tCome, _tCanta];

        controller.operation(
          'load',
          (exercise: _exercise, wordBank: wordBank),
        );

        expect(fake.calls, hasLength(1));
        expect(fake.calls.single.$1, equals('loadExercise'));
        final (
          FillInBlankExercise loadedExercise,
          List<WordTile> loadedBank,
        ) = fake.calls.single.$2! as (FillInBlankExercise, List<WordTile>);
        expect(loadedExercise, same(_exercise));
        expect(loadedBank, same(wordBank));
      },
    );

    test(
      'REQ-CTRL-FIB-03: load with null throws ArgumentError and calls nothing',
      () {
        expect(
          () => controller.operation('load', null),
          throwsA(isA<ArgumentError>()),
        );
        expect(fake.calls, isEmpty);
      },
    );

    test(
      'REQ-CTRL-FIB-03: load with a String throws ArgumentError and calls nothing',
      () {
        expect(
          () => controller.operation('load', 'invalid'),
          throwsA(isA<ArgumentError>()),
        );
        expect(fake.calls, isEmpty);
      },
    );

    test(
      'REQ-CTRL-FIB-03: load with a record missing wordBank throws ArgumentError and calls nothing',
      () {
        expect(
          () => controller.operation('load', (exercise: _exercise)),
          throwsA(isA<ArgumentError>()),
        );
        expect(fake.calls, isEmpty);
      },
    );

    test(
      'REQ-CTRL-FIB-04: place with a WordTile calls placeInFirstEmptySlot once with that tile and never placeTile',
      () {
        controller.operation('place', _tCome);

        expect(fake.calls, hasLength(1));
        expect(fake.calls.single.$1, equals('placeInFirstEmptySlot'));
        expect(fake.calls.single.$2, same(_tCome));
        expect(
          fake.calls.where(((String, Object?) call) => call.$1 == 'placeTile'),
          isEmpty,
        );
      },
    );

    test(
      'REQ-CTRL-FIB-05: place with null throws ArgumentError and calls nothing',
      () {
        expect(
          () => controller.operation('place', null),
          throwsA(isA<ArgumentError>()),
        );
        expect(fake.calls, isEmpty);
      },
    );

    test(
      'REQ-CTRL-FIB-05: place with an int throws ArgumentError and calls nothing',
      () {
        expect(
          () => controller.operation('place', 0),
          throwsA(isA<ArgumentError>()),
        );
        expect(fake.calls, isEmpty);
      },
    );

    test(
      'REQ-CTRL-FIB-06: remove with 0 calls removeTile(0) once',
      () {
        controller.operation('remove', 0);

        expect(
          fake.calls,
          equals(<(String, Object?)>[('removeTile', 0)]),
        );
      },
    );

    test(
      'REQ-CTRL-FIB-07: remove with -1 throws ArgumentError and calls nothing',
      () {
        expect(
          () => controller.operation('remove', -1),
          throwsA(isA<ArgumentError>()),
        );
        expect(fake.calls, isEmpty);
      },
    );

    test(
      'REQ-CTRL-FIB-07: remove with null throws ArgumentError and calls nothing',
      () {
        expect(
          () => controller.operation('remove', null),
          throwsA(isA<ArgumentError>()),
        );
        expect(fake.calls, isEmpty);
      },
    );

    test(
      'REQ-CTRL-FIB-07: remove with a String throws ArgumentError and calls nothing',
      () {
        expect(
          () => controller.operation('remove', '0'),
          throwsA(isA<ArgumentError>()),
        );
        expect(fake.calls, isEmpty);
      },
    );

    test(
      'REQ-CTRL-FIB-08: submit calls model.submit once',
      () {
        controller.operation('submit');

        expect(
          fake.calls,
          equals(<(String, Object?)>[('submit', null)]),
        );
      },
    );

    test(
      'REQ-CTRL-FIB-09: reset calls model.reset once',
      () {
        controller.operation('reset');

        expect(
          fake.calls,
          equals(<(String, Object?)>[('reset', null)]),
        );
      },
    );

    test(
      'REQ-CTRL-FIB-10: unknown action throws UnsupportedError (not UnimplementedError) and calls nothing',
      () {
        expect(
          () => controller.operation('unknown'),
          throwsA(
            allOf(
              isA<UnsupportedError>(),
              isNot(isA<UnimplementedError>()),
            ),
          ),
        );
        expect(fake.calls, isEmpty);
      },
    );

    test(
      'REQ-CTRL-FIB-11: operation without a model throws StateError',
      () {
        final FillInBlankController unattached = FillInBlankController();

        expect(
          () => unattached.operation('submit'),
          throwsA(isA<StateError>()),
        );
      },
    );

    test(
      'REQ-CTRL-FIB-11: operation with a non-FillInBlankModel model throws StateError',
      () {
        final FillInBlankController mismatched = FillInBlankController()
          ..setModel(_OtherModel());

        expect(
          () => mismatched.operation('submit'),
          throwsA(isA<StateError>()),
        );
      },
    );

    test(
      'REQ-CTRL-FIB-12: an exception thrown by the model propagates unchanged',
      () {
        final _ModelBoom boom = _ModelBoom();
        fake.throwOnSubmit = boom;

        expect(
          () => controller.operation('submit'),
          throwsA(allOf(isA<_ModelBoom>(), same(boom))),
        );
        expect(
          fake.calls,
          equals(<(String, Object?)>[('submit', null)]),
        );
      },
    );
  });
}
