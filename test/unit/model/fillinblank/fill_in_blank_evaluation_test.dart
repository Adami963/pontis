import 'package:flutter_test/flutter_test.dart';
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

const tCome = WordTile(id: 't-come', text: 'come');
const tBebe = WordTile(id: 't-bebe', text: 'bebe');
const tDevora = WordTile(id: 't-devora', text: 'devora');
const tCanta = WordTile(id: 't-canta', text: 'canta', isDistractor: true);
const tComePadded = WordTile(id: 't-come-pad', text: '  COME ');
const tBebeMixed = WordTile(id: 't-bebe-mix', text: 'Bebe');

void main() {
  group('SRS-3.2.2.3-TBS-1', () {
    late AnswerChecker checker;
    late FillInBlankModel model;

    setUp(() {
      checker = AnswerChecker();
      model = FillInBlankModel(checker);
      model.loadExercise(exercise);
    });

    test(
        'SRS-3.2.2.3-TBS-1: placing tCome in slot 0 stores that same tile at index 0',
        () {
      model.placeTile(tCome, 0);
      expect(model.getPlacedTiles()[0], same(tCome));
    });

    test(
        'SRS-3.2.2.3-TBS-1: placing tCome in slot 0 and tBebe in slot 1 stores both at their indices',
        () {
      model.placeTile(tCome, 0);
      model.placeTile(tBebe, 1);
      final placed = model.getPlacedTiles();
      expect(placed[0], same(tCome));
      expect(placed[1], same(tBebe));
    });
  });

  group('SRS-3.2.2.3-TDR-1', () {
    late AnswerChecker checker;
    late FillInBlankModel model;

    setUp(() {
      checker = AnswerChecker();
      model = FillInBlankModel(checker);
      model.loadExercise(exercise);
    });

    test(
        'SRS-3.2.2.3-TDR-1: after placing tCome in slot 0 and removing slot 0, the slot is no longer in the placed tiles',
        () {
      model.placeTile(tCome, 0);
      model.removeTile(0);
      expect(model.getPlacedTiles().containsKey(0), isFalse);
    });

    test(
        'SRS-3.2.2.3-TDR-1: after removal, slot 0 can be filled again with tDevora and holds that tile',
        () {
      model.placeTile(tCome, 0);
      model.removeTile(0);
      model.placeTile(tDevora, 0);
      expect(model.getPlacedTiles()[0], same(tDevora));
    });

    test(
        'SRS-3.2.2.3-TDR-1: removing slot 0 leaves the tile in slot 1 unchanged',
        () {
      model.placeTile(tCome, 0);
      model.placeTile(tBebe, 1);
      model.removeTile(0);
      final placed = model.getPlacedTiles();
      expect(placed.containsKey(0), isFalse);
      expect(placed[1], same(tBebe));
    });
  });

  group('SRS-3.2.2.3-RE-1 (model)', () {
    late AnswerChecker checker;
    late FillInBlankModel model;

    setUp(() {
      checker = AnswerChecker();
      model = FillInBlankModel(checker);
      model.loadExercise(exercise);
    });

    test(
        'SRS-3.2.2.3-RE-1: submit returns true when slot 0 has tCome and slot 1 has tBebe',
        () {
      model.placeTile(tCome, 0);
      model.placeTile(tBebe, 1);
      expect(model.submit(), isTrue);
    });

    test(
        'SRS-3.2.2.3-RE-1: submit returns false when tiles are swapped with tBebe in slot 0 and tCome in slot 1',
        () {
      model.placeTile(tBebe, 0);
      model.placeTile(tCome, 1);
      expect(model.submit(), isFalse);
    });

    test(
        'SRS-3.2.2.3-RE-1: submit returns false when distractor tCanta in slot 0 and tBebe in slot 1',
        () {
      model.placeTile(tCanta, 0);
      model.placeTile(tBebe, 1);
      expect(model.submit(), isFalse);
    });

    test(
        'SRS-3.2.2.3-RE-1: submit returns true with accepted alternative tDevora in slot 0 and tBebe in slot 1',
        () {
      model.placeTile(tDevora, 0);
      model.placeTile(tBebe, 1);
      expect(model.submit(), isTrue);
    });

    test(
        'SRS-3.2.2.3-RE-1: submit returns true when case and padding differ with tComePadded and tBebeMixed',
        () {
      model.placeTile(tComePadded, 0);
      model.placeTile(tBebeMixed, 1);
      expect(model.submit(), isTrue);
    });

    test(
        'SRS-3.2.2.3-RE-1: isEvaluated is false after loading and before submit',
        () {
      expect(model.isEvaluated(), isFalse);
    });

    test('SRS-3.2.2.3-RE-1: isEvaluated is true after a submit', () {
      model.placeTile(tCome, 0);
      model.placeTile(tBebe, 1);
      model.submit();
      expect(model.isEvaluated(), isTrue);
    });

    test(
        'SRS-3.2.2.3-RE-1: isCorrect is true after submitting the correct tiles',
        () {
      model.placeTile(tCome, 0);
      model.placeTile(tBebe, 1);
      model.submit();
      expect(model.isCorrect(), isTrue);
    });

    test(
        'SRS-3.2.2.3-RE-1: isCorrect is false and isEvaluated true after submitting a wrong tile',
        () {
      model.placeTile(tCanta, 0);
      model.placeTile(tBebe, 1);
      model.submit();
      expect(model.isCorrect(), isFalse);
      expect(model.isEvaluated(), isTrue);
    });
  });

  group('SRS-3.2.2.3-RE-1 (AnswerChecker)', () {
    late AnswerChecker checker;

    setUp(() {
      checker = AnswerChecker();
    });

    test('SRS-3.2.2.3-RE-1: compare come with blankA is true', () {
      expect(checker.compare('come', blankA), isTrue);
    });

    test('SRS-3.2.2.3-RE-1: compare padded uppercase COME with blankA is true',
        () {
      expect(checker.compare('  COME ', blankA), isTrue);
    });

    test(
        'SRS-3.2.2.3-RE-1: compare devora with blankA is true for accepted alternative',
        () {
      expect(checker.compare('devora', blankA), isTrue);
    });

    test('SRS-3.2.2.3-RE-1: compare canta with blankA is false', () {
      expect(checker.compare('canta', blankA), isFalse);
    });
  });

  group('CONTRACT-NormalizeTrimLower', () {
    late AnswerChecker checker;

    setUp(() {
      checker = AnswerChecker();
    });

    test('CONTRACT-NormalizeTrimLower: normalize hola with padding equals hola',
        () {
      expect(checker.normalize('  hola  '), equals('hola'));
    });

    test('CONTRACT-NormalizeTrimLower: normalize HOLA equals hola', () {
      expect(checker.normalize('HOLA'), equals('hola'));
    });
  });

  group('CONTRACT-SlotOccupied', () {
    late AnswerChecker checker;
    late FillInBlankModel model;

    setUp(() {
      checker = AnswerChecker();
      model = FillInBlankModel(checker);
      model.loadExercise(exercise);
    });

    test(
        'CONTRACT-SlotOccupied: placing tCome in slot 0 and then tBebe in slot 0 throws SlotOccupiedException',
        () {
      model.placeTile(tCome, 0);
      expect(
        () => model.placeTile(tBebe, 0),
        throwsA(isA<SlotOccupiedException>()),
      );
    });
  });

  group('CONTRACT-IncompleteSentence', () {
    late AnswerChecker checker;
    late FillInBlankModel model;

    setUp(() {
      checker = AnswerChecker();
      model = FillInBlankModel(checker);
      model.loadExercise(exercise);
    });

    test(
        'CONTRACT-IncompleteSentence: submit with no tiles placed throws IncompleteSentenceException',
        () {
      expect(
        () => model.submit(),
        throwsA(isA<IncompleteSentenceException>()),
      );
    });

    test(
        'CONTRACT-IncompleteSentence: submit with only slot 0 filled throws IncompleteSentenceException',
        () {
      model.placeTile(tCome, 0);
      expect(
        () => model.submit(),
        throwsA(isA<IncompleteSentenceException>()),
      );
    });
  });

  group('CONTRACT-Reset', () {
    late AnswerChecker checker;
    late FillInBlankModel model;

    setUp(() {
      checker = AnswerChecker();
      model = FillInBlankModel(checker);
      model.loadExercise(exercise);
    });

    test(
        'CONTRACT-Reset: after placing two tiles, reset leaves the placed tiles empty',
        () {
      model.placeTile(tCome, 0);
      model.placeTile(tBebe, 1);
      model.reset();
      expect(model.getPlacedTiles(), isEmpty);
    });

    test(
        'CONTRACT-Reset: after a correct submit, reset makes both isEvaluated and isCorrect false',
        () {
      model.placeTile(tCome, 0);
      model.placeTile(tBebe, 1);
      model.submit();
      model.reset();
      expect(model.isEvaluated(), isFalse);
      expect(model.isCorrect(), isFalse);
    });
  });
}
