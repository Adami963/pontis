// Trace table:
// | ID | Rulings |
// |---|---|
// | SRS-3.2.2.3-WBG-1 | FB2, FB2r |
// | SRS-3.2.2.2-SR-2 | FB3p, FB3 |
// | SRS-3.2.2.2-SR-3 | FB3, K1 |
// | CONTRACT-FB4 | FB4 |
// | CONTRACT-FB5 | FB5, K3 |
// | SRS-3.2.2.3-TDR-1 | FB6, K2 ("prior to final submission") |
// | CONTRACT-FB1 | FB1, K5, K6 |
// | CONTRACT-FB7 | FB7 |
// | SRS-3.2.2.3-RE-2 | FB13 |
// | SRS-3.2.2.3-RSD-1 | FB14 |

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/fillinblank/answer_checker.dart';
import 'package:pontis/src/model/fillinblank/fill_in_blank_model.dart';

const blankA = Blank(
  position: 2,
  correctAnswer: 'come',
  acceptedAlternatives: <String>['devora'],
);

const blankB = Blank(
  position: 5,
  correctAnswer: 'bebe',
);

const sentence = Sentence(
  text: 'La niña ___ pan y ___ leche',
  translation: 'The girl eats bread and drinks milk',
  languageCode: 'es',
  blanks: <Blank>[blankA, blankB],
);

const exercise = FillInBlankExercise(
  id: 'fib-001',
  prompt: 'Complete the sentence',
  hint: 'Think of eating and drinking verbs',
  sentence: sentence,
);

const exercise2 = FillInBlankExercise(
  id: 'fib-002',
  prompt: 'Complete the sentence',
  hint: 'Think of eating and drinking verbs',
  sentence: sentence,
);

const tCome = WordTile(id: 't-come', text: 'come');
const tBebe = WordTile(id: 't-bebe', text: 'bebe');
const tDevora = WordTile(id: 't-devora', text: 'devora');
const tCanta = WordTile(id: 't-canta', text: 'canta', isDistractor: true);
const tExtra = WordTile(id: 't-extra', text: 'come');

const bank = <WordTile>[tCome, tBebe, tCanta, tDevora];

FillInBlankModel newModel() => FillInBlankModel(AnswerChecker(), random: Random(7));

class _EventLog implements ModelListener {
  final List<ModelEvent> events = <ModelEvent>[];

  @override
  void modelChanged(ModelEvent event) {
    events.add(event);
  }

  List<String> get messages =>
      events.map((e) => e.message).toList(growable: false);
}

List<String> ids(List<WordTile> t) => t.map((w) => w.id).toList();

void main() {
  group('FillInBlankModel session (Phase 6)', () {
    test(
        'SRS-3.2.2.3-WBG-1: load with a 4-tile bank makes available a permutation of the bank (same 4 ids) and unmodifiable',
        () {
      final model = newModel();
      model.loadExercise(exercise, wordBank: bank);

      final available = model.getAvailableTiles();
      expect(available, hasLength(4));
      expect(ids(available), unorderedEquals(ids(bank)));
      expect(() => available.add(tExtra), throwsUnsupportedError);
    });

    test(
        'SRS-3.2.2.3-WBG-1: two models seeded Random(7) with the same bank produce the same available order',
        () {
      final model1 = newModel();
      final model2 = newModel();
      model1.loadExercise(exercise, wordBank: bank);
      model2.loadExercise(exercise, wordBank: bank);

      final avail1 = model1.getAvailableTiles();
      final avail2 = model2.getAvailableTiles();
      expect(avail1, hasLength(4));
      expect(ids(avail1), equals(ids(avail2)));
    });

    test(
        'SRS-3.2.2.3-WBG-1: load copies the bank so clearing the passed list leaves all 4 tiles available',
        () {
      final model = newModel();
      final passed = List<WordTile>.of(bank);
      model.loadExercise(exercise, wordBank: passed);
      passed.clear();

      final available = model.getAvailableTiles();
      expect(available, hasLength(4));
      expect(ids(available), unorderedEquals(ids(bank)));
    });

    test(
        'SRS-3.2.2.2-SR-2: placeInFirstEmptySlot on a fresh exercise returns 0 and stores the tile at slot 0',
        () {
      final model = newModel();
      model.loadExercise(exercise, wordBank: bank);

      final slot = model.placeInFirstEmptySlot(tCome);
      expect(slot, equals(0));
      expect(model.getPlacedTiles()[0], same(tCome));
    });

    test('SRS-3.2.2.2-SR-2: a second placeInFirstEmptySlot returns 1', () {
      final model = newModel();
      model.loadExercise(exercise, wordBank: bank);

      model.placeInFirstEmptySlot(tCome);
      final slot = model.placeInFirstEmptySlot(tBebe);
      expect(slot, equals(1));
      expect(model.getPlacedTiles()[1], same(tBebe));
    });

    test(
        'SRS-3.2.2.2-SR-2: after slots 0 and 1 are filled and slot 0 removed, placeInFirstEmptySlot returns 0',
        () {
      final model = newModel();
      model.loadExercise(exercise, wordBank: bank);
      model.placeTile(tCome, 0);
      model.placeTile(tBebe, 1);
      model.removeTile(0);

      final slot = model.placeInFirstEmptySlot(tDevora);
      expect(slot, equals(0));
      expect(model.getPlacedTiles()[0], same(tDevora));
    });

    test(
        'SRS-3.2.2.2-SR-2: placeInFirstEmptySlot with every slot filled throws StateError and changes nothing',
        () {
      final model = newModel();
      model.loadExercise(exercise, wordBank: bank);
      model.placeTile(tCome, 0);
      model.placeTile(tBebe, 1);

      final log = _EventLog();
      model.addModelListener(log);

      expect(() => model.placeInFirstEmptySlot(tCanta), throwsStateError);
      final placed = model.getPlacedTiles();
      expect(placed.length, equals(2));
      expect(placed[0], same(tCome));
      expect(placed[1], same(tBebe));
      expect(log.events, isEmpty);
    });

    test(
        'SRS-3.2.2.2-SR-2: placing a bank tile removes it from available and the other tiles keep their order',
        () {
      final model = newModel();
      model.loadExercise(exercise, wordBank: bank);

      final availableBefore = model.getAvailableTiles();
      expect(availableBefore, hasLength(4));
      final initialIds = ids(availableBefore);
      final picked = availableBefore[1];

      model.placeTile(picked, 0);

      expect(
        ids(model.getAvailableTiles()),
        equals(<String>[initialIds[0], initialIds[2], initialIds[3]]),
      );
    });

    test(
        'SRS-3.2.2.2-SR-2: placing a tile that is not in the bank is accepted and all 4 bank tiles stay available',
        () {
      final model = newModel();
      model.loadExercise(exercise, wordBank: bank);
      final initialIds = ids(model.getAvailableTiles());

      model.placeTile(tExtra, 0);

      expect(model.getPlacedTiles()[0], same(tExtra));
      expect(model.getAvailableTiles(), hasLength(4));
      expect(ids(model.getAvailableTiles()), equals(initialIds));
    });

    test(
        'SRS-3.2.2.2-SR-3: removing a placed bank tile returns it to its original position in available',
        () {
      final model = newModel();
      model.loadExercise(exercise, wordBank: bank);

      final availableBefore = model.getAvailableTiles();
      expect(availableBefore, hasLength(4));
      final initialIds = ids(availableBefore);

      model.placeInFirstEmptySlot(availableBefore[2]);
      model.removeTile(0);

      expect(ids(model.getAvailableTiles()), equals(initialIds));
    });

    test(
        'SRS-3.2.2.2-SR-3: removing an empty in-range slot is a no-op that emits no event',
        () {
      final model = newModel();
      final log = _EventLog();
      model.addModelListener(log);
      model.loadExercise(exercise, wordBank: bank);

      model.removeTile(0);

      expect(log.messages, equals(<String>['loadExercise']));
      expect(model.getPlacedTiles(), isEmpty);
    });

    test(
        'CONTRACT-FB4: reset restores the full bank in its loaded order and clears placements',
        () {
      final model = newModel();
      model.loadExercise(exercise, wordBank: bank);
      final loadedOrder = ids(model.getAvailableTiles());
      expect(loadedOrder, hasLength(4));

      model.placeTile(tCome, 0);
      model.placeTile(tBebe, 1);
      model.reset();

      expect(model.getPlacedTiles(), isEmpty);
      expect(ids(model.getAvailableTiles()), equals(loadedOrder));
    });

    test(
        'CONTRACT-FB4: reset after an incorrect submit clears slot results and the correct sentence',
        () {
      final model = newModel();
      model.loadExercise(exercise, wordBank: bank);
      model.placeTile(tCanta, 0);
      model.placeTile(tBebe, 1);
      model.submit();

      model.reset();

      expect(model.getSlotResults(), isEmpty);
      expect(model.getCorrectSentence(), isNull);
      expect(model.isEvaluated(), isFalse);
      expect(model.isCorrect(), isFalse);
    });

    test('CONTRACT-FB5: placeTile before loadExercise throws StateError', () {
      final model = newModel();
      expect(() => model.placeTile(tCome, 0), throwsStateError);
    });

    test(
        'CONTRACT-FB5: placeInFirstEmptySlot before loadExercise throws StateError',
        () {
      final model = newModel();
      expect(() => model.placeInFirstEmptySlot(tCome), throwsStateError);
    });

    test('CONTRACT-FB5: removeTile before loadExercise throws StateError', () {
      final model = newModel();
      expect(() => model.removeTile(0), throwsStateError);
    });

    test('CONTRACT-FB5: submit before loadExercise throws StateError', () {
      final model = newModel();
      expect(() => model.submit(), throwsStateError);
    });

    test('CONTRACT-FB5: reset before loadExercise throws StateError', () {
      final model = newModel();
      expect(() => model.reset(), throwsStateError);
    });

    test('CONTRACT-FB5: placeTile into slot -1 throws RangeError', () {
      final model = newModel();
      model.loadExercise(exercise, wordBank: bank);
      expect(() => model.placeTile(tCome, -1), throwsRangeError);
    });

    test(
        'CONTRACT-FB5: placeTile into slot 2 (equal to blanks.length) throws RangeError',
        () {
      final model = newModel();
      model.loadExercise(exercise, wordBank: bank);
      expect(() => model.placeTile(tCome, 2), throwsRangeError);
    });

    test('CONTRACT-FB5: removeTile of slot 2 throws RangeError', () {
      final model = newModel();
      model.loadExercise(exercise, wordBank: bank);
      expect(() => model.removeTile(2), throwsRangeError);
    });

    test(
        'CONTRACT-FB5: placeTile of an already placed tile id into another slot throws ArgumentError (not RangeError) and changes nothing',
        () {
      final model = newModel();
      final log = _EventLog();
      model.loadExercise(exercise, wordBank: bank);
      model.placeTile(tCome, 0);
      model.addModelListener(log);

      final duplicateIdTile = WordTile(id: tCome.id, text: 'come');
      expect(
        () => model.placeTile(duplicateIdTile, 1),
        throwsA(allOf(isA<ArgumentError>(), isNot(isA<RangeError>()))),
      );
      final placed = model.getPlacedTiles();
      expect(placed.length, equals(1));
      expect(placed[0], same(tCome));
      expect(log.events, isEmpty);
    });

    test(
        'CONTRACT-FB5: placeInFirstEmptySlot with an already placed tile id throws ArgumentError (not RangeError)',
        () {
      final model = newModel();
      model.loadExercise(exercise, wordBank: bank);
      model.placeTile(tCome, 0);

      final duplicateIdTile = WordTile(id: tCome.id, text: 'come');
      expect(
        () => model.placeInFirstEmptySlot(duplicateIdTile),
        throwsA(allOf(isA<ArgumentError>(), isNot(isA<RangeError>()))),
      );
    });

    test('SRS-3.2.2.3-TDR-1: after submit, placeTile throws StateError', () {
      final model = newModel();
      model.loadExercise(exercise, wordBank: bank);
      model.placeTile(tCome, 0);
      model.placeTile(tBebe, 1);
      model.submit();

      expect(() => model.placeTile(tCanta, 0), throwsStateError);
    });

    test(
        'SRS-3.2.2.3-TDR-1: after submit, placeInFirstEmptySlot throws StateError',
        () {
      final model = newModel();
      model.loadExercise(exercise, wordBank: bank);
      model.placeTile(tCome, 0);
      model.placeTile(tBebe, 1);
      model.submit();

      expect(() => model.placeInFirstEmptySlot(tCanta), throwsStateError);
    });

    test('SRS-3.2.2.3-TDR-1: after submit, removeTile throws StateError', () {
      final model = newModel();
      model.loadExercise(exercise, wordBank: bank);
      model.placeTile(tCome, 0);
      model.placeTile(tBebe, 1);
      model.submit();

      expect(() => model.removeTile(0), throwsStateError);
    });

    test('SRS-3.2.2.3-TDR-1: after submit, a second submit throws StateError',
        () {
      final model = newModel();
      model.loadExercise(exercise, wordBank: bank);
      model.placeTile(tCome, 0);
      model.placeTile(tBebe, 1);
      model.submit();

      expect(() => model.submit(), throwsStateError);
    });

    test(
        'SRS-3.2.2.3-TDR-1: after submit and reset, placeInFirstEmptySlot works again and returns 0',
        () {
      final model = newModel();
      model.loadExercise(exercise, wordBank: bank);
      model.placeTile(tCome, 0);
      model.placeTile(tBebe, 1);
      model.submit();
      model.reset();

      final slot = model.placeInFirstEmptySlot(tCome);
      expect(slot, equals(0));
      expect(model.getPlacedTiles()[0], same(tCome));
    });

    test(
        'SRS-3.2.2.3-TDR-1: after submit, loadExercise of exercise2 unlocks: slot results empty and placeInFirstEmptySlot returns 0',
        () {
      final model = newModel();
      model.loadExercise(exercise, wordBank: bank);
      model.placeTile(tCome, 0);
      model.placeTile(tBebe, 1);
      model.submit();

      model.loadExercise(exercise2, wordBank: bank);

      expect(model.getSlotResults(), isEmpty);
      expect(model.placeInFirstEmptySlot(tCome), equals(0));
    });

    test(
        'CONTRACT-FB1: loadExercise emits exactly one event with message loadExercise and the model as source',
        () {
      final model = newModel();
      final log = _EventLog();
      model.addModelListener(log);

      model.loadExercise(exercise, wordBank: bank);

      expect(log.messages, equals(<String>['loadExercise']));
      expect(log.events.single.source, same(model));
    });

    test('CONTRACT-FB1: placeTile emits exactly one placeTile event', () {
      final model = newModel();
      final log = _EventLog();
      model.addModelListener(log);
      model.loadExercise(exercise, wordBank: bank);

      model.placeTile(tCome, 0);

      expect(log.messages, equals(<String>['loadExercise', 'placeTile']));
      expect(log.events.last.source, same(model));
    });

    test(
        'CONTRACT-FB1: placeInFirstEmptySlot emits exactly one placeInFirstEmptySlot event and no placeTile event',
        () {
      final model = newModel();
      final log = _EventLog();
      model.addModelListener(log);
      model.loadExercise(exercise, wordBank: bank);

      model.placeInFirstEmptySlot(tCome);

      expect(
        log.messages,
        equals(<String>['loadExercise', 'placeInFirstEmptySlot']),
      );
      expect(log.events.last.source, same(model));
    });

    test(
        'CONTRACT-FB1: removeTile of an occupied slot emits exactly one removeTile event',
        () {
      final model = newModel();
      final log = _EventLog();
      model.addModelListener(log);
      model.loadExercise(exercise, wordBank: bank);
      model.placeTile(tCome, 0);

      model.removeTile(0);

      expect(
        log.messages,
        equals(<String>['loadExercise', 'placeTile', 'removeTile']),
      );
      expect(log.events.last.source, same(model));
    });

    test('CONTRACT-FB1: submit emits exactly one submit event', () {
      final model = newModel();
      final log = _EventLog();
      model.addModelListener(log);
      model.loadExercise(exercise, wordBank: bank);
      model.placeTile(tCome, 0);
      model.placeTile(tBebe, 1);

      model.submit();

      expect(
        log.messages,
        equals(<String>['loadExercise', 'placeTile', 'placeTile', 'submit']),
      );
      expect(log.events.last.source, same(model));
    });

    test('CONTRACT-FB1: reset emits exactly one reset event', () {
      final model = newModel();
      final log = _EventLog();
      model.addModelListener(log);
      model.loadExercise(exercise, wordBank: bank);

      model.reset();

      expect(log.messages, equals(<String>['loadExercise', 'reset']));
      expect(log.events.last.source, same(model));
    });

    test(
        'CONTRACT-FB1: SlotOccupied and IncompleteSentence rejections emit nothing and change nothing',
        () {
      final model = newModel();
      final log = _EventLog();
      model.addModelListener(log);
      model.loadExercise(exercise, wordBank: bank);
      model.placeTile(tCome, 0);

      expect(
        () => model.placeTile(tBebe, 0),
        throwsA(isA<SlotOccupiedException>()),
      );
      expect(
        () => model.submit(),
        throwsA(isA<IncompleteSentenceException>()),
      );

      expect(log.messages, equals(<String>['loadExercise', 'placeTile']));
      final placed = model.getPlacedTiles();
      expect(placed.length, equals(1));
      expect(placed[0], same(tCome));
    });

    test(
        'CONTRACT-FB1: RangeError, ArgumentError and locked-after-submit rejections emit nothing',
        () {
      final model = newModel();
      final log = _EventLog();
      model.addModelListener(log);
      model.loadExercise(exercise, wordBank: bank);
      model.placeTile(tCome, 0);

      expect(() => model.placeTile(tBebe, -1), throwsRangeError);
      expect(
        () => model.placeTile(tCome, 1),
        throwsA(allOf(isA<ArgumentError>(), isNot(isA<RangeError>()))),
      );

      model.placeTile(tBebe, 1);
      model.submit();

      expect(() => model.removeTile(0), throwsStateError);
      expect(
        log.messages,
        equals(<String>['loadExercise', 'placeTile', 'placeTile', 'submit']),
      );
    });

    test('CONTRACT-FB7: getExercise returns null before loadExercise', () {
      final model = newModel();
      expect(model.getExercise(), isNull);
    });

    test(
        'CONTRACT-FB7: getExercise returns the same exercise instance after loadExercise',
        () {
      final model = newModel();
      model.loadExercise(exercise, wordBank: bank);
      expect(model.getExercise(), same(exercise));
    });

    test('SRS-3.2.2.3-RE-2: getSlotResults is empty before submit', () {
      final model = newModel();
      model.loadExercise(exercise, wordBank: bank);
      expect(model.getSlotResults(), isEmpty);
    });

    test(
        'SRS-3.2.2.3-RE-2: after a correct submit getSlotResults is {0: true, 1: true}',
        () {
      final model = newModel();
      model.loadExercise(exercise, wordBank: bank);
      model.placeTile(tCome, 0);
      model.placeTile(tBebe, 1);
      model.submit();

      expect(model.getSlotResults(), equals(<int, bool>{0: true, 1: true}));
    });

    test(
        'SRS-3.2.2.3-RE-2: after submitting tCanta and tBebe getSlotResults is {0: false, 1: true}',
        () {
      final model = newModel();
      model.loadExercise(exercise, wordBank: bank);
      model.placeTile(tCanta, 0);
      model.placeTile(tBebe, 1);
      model.submit();

      expect(model.getSlotResults(), equals(<int, bool>{0: false, 1: true}));
    });

    test('SRS-3.2.2.3-RE-2: getSlotResults is unmodifiable', () {
      final model = newModel();
      model.loadExercise(exercise, wordBank: bank);
      model.placeTile(tCome, 0);
      model.placeTile(tBebe, 1);
      model.submit();

      final results = model.getSlotResults();
      expect(() => results[0] = false, throwsUnsupportedError);
    });

    test('SRS-3.2.2.3-RSD-1: getCorrectSentence is null before submit', () {
      final model = newModel();
      model.loadExercise(exercise, wordBank: bank);
      expect(model.getCorrectSentence(), isNull);
    });

    test(
        'SRS-3.2.2.3-RSD-1: getCorrectSentence is null after a correct submit',
        () {
      final model = newModel();
      model.loadExercise(exercise, wordBank: bank);
      model.placeTile(tCome, 0);
      model.placeTile(tBebe, 1);
      model.submit();

      expect(model.getCorrectSentence(), isNull);
    });

    test(
        'SRS-3.2.2.3-RSD-1: after an incorrect submit getCorrectSentence is \'La niña come pan y bebe leche\'',
        () {
      final model = newModel();
      model.loadExercise(exercise, wordBank: bank);
      model.placeTile(tCanta, 0);
      model.placeTile(tBebe, 1);
      model.submit();

      expect(
        model.getCorrectSentence(),
        equals('La niña come pan y bebe leche'),
      );
    });

    test('SRS-3.2.2.3-RSD-1: getCorrectSentence is null again after reset', () {
      final model = newModel();
      model.loadExercise(exercise, wordBank: bank);
      model.placeTile(tCanta, 0);
      model.placeTile(tBebe, 1);
      model.submit();
      model.reset();

      expect(model.getCorrectSentence(), isNull);
    });
  });
}
