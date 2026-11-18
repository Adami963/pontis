import 'package:flutter_test/flutter_test.dart';
import 'package:pontis/src/model/progress/completion_rules_engine.dart';

void main() {
  late CompletionRulesEngine engine;

  setUp(() {
    engine = CompletionRulesEngine();
  });

  group('SRS-3.2.6.3-HCR-1', () {
    test('SRS-3.2.6.3-HCR-1: 3 of 3 cards rated is complete', () {
      expect(engine.isFlashcardClassComplete(3, 3), isTrue);
    });

    test('SRS-3.2.6.3-HCR-1: 1 of 1 cards rated is complete', () {
      expect(engine.isFlashcardClassComplete(1, 1), isTrue);
    });

    test('SRS-3.2.6.3-HCR-1: 0 of 3 cards rated is incomplete', () {
      expect(engine.isFlashcardClassComplete(0, 3), isFalse);
    });

    test('SRS-3.2.6.3-HCR-1: 2 of 3 cards rated is incomplete', () {
      expect(engine.isFlashcardClassComplete(2, 3), isFalse);
    });
  });

  group('SRS-3.2.6.3-HCR-2', () {
    test('SRS-3.2.6.3-HCR-2: 5 of 5 exercises submitted is complete', () {
      expect(engine.isFillInBlankClassComplete(5, 5), isTrue);
    });

    test('SRS-3.2.6.3-HCR-2: 1 of 1 exercises submitted is complete', () {
      expect(engine.isFillInBlankClassComplete(1, 1), isTrue);
    });

    test('SRS-3.2.6.3-HCR-2: 0 of 5 exercises submitted is incomplete', () {
      expect(engine.isFillInBlankClassComplete(0, 5), isFalse);
    });

    test('SRS-3.2.6.3-HCR-2: 4 of 5 exercises submitted is incomplete', () {
      expect(engine.isFillInBlankClassComplete(4, 5), isFalse);
    });
  });

  group('SRS-3.2.6.3-HCR-3', () {
    test(
        'SRS-3.2.6.3-HCR-3: 6 of 6 phrases evaluated (passed or skipped) is complete',
        () {
      expect(engine.isPronunciationClassComplete(6, 6), isTrue);
    });

    test(
        'SRS-3.2.6.3-HCR-3: 2 of 2 phrases evaluated (passed or skipped) is complete',
        () {
      expect(engine.isPronunciationClassComplete(2, 2), isTrue);
    });

    test(
        'SRS-3.2.6.3-HCR-3: 0 of 6 phrases evaluated (passed or skipped) is incomplete',
        () {
      expect(engine.isPronunciationClassComplete(0, 6), isFalse);
    });

    test(
        'SRS-3.2.6.3-HCR-3: 5 of 6 phrases evaluated (passed or skipped) is incomplete',
        () {
      expect(engine.isPronunciationClassComplete(5, 6), isFalse);
    });
  });

  group('SRS-3.2.6.3-HCR-4', () {
    test('SRS-3.2.6.3-HCR-4: all contained classes complete is complete', () {
      expect(engine.isLessonComplete(true), isTrue);
    });

    test('SRS-3.2.6.3-HCR-4: not all contained classes complete is incomplete',
        () {
      expect(engine.isLessonComplete(false), isFalse);
    });
  });

  group('SRS-3.2.6.3-HCR-5', () {
    test('SRS-3.2.6.3-HCR-5: module test passed is complete', () {
      expect(engine.isModuleComplete(true), isTrue);
    });

    test('SRS-3.2.6.3-HCR-5: module test not passed is incomplete', () {
      expect(engine.isModuleComplete(false), isFalse);
    });
  });
}
