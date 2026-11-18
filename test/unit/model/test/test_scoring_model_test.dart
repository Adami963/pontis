import 'package:flutter_test/flutter_test.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/test/test_scoring_model.dart';

class _TestQuestion extends Question {
  const _TestQuestion({
    required super.id,
    required super.prompt,
    required super.options,
  });
}

final List<AnswerOption> right = List.generate(
  4,
  (i) => AnswerOption(text: 'right-$i', isCorrect: true),
);

final List<AnswerOption> wrong = List.generate(
  4,
  (i) => AnswerOption(text: 'wrong-$i', isCorrect: false),
);

final List<Question> questions = List.generate(
  4,
  (i) => _TestQuestion(
    id: 'q$i',
    prompt: 'Question $i',
    options: [right[i], wrong[i]],
  ),
);

final moduleTest = Test(
  id: 'test-001',
  title: 'Module 1 Test',
  passingScore: 75,
  questions: questions,
);

final threeQuestionTest = Test(
  id: 'test-003',
  title: 'Short Test',
  passingScore: 50,
  questions: questions.sublist(0, 3),
);

final strictTest = Test(
  id: 'test-004',
  title: 'Strict Test',
  passingScore: 76,
  questions: questions,
);

const userId = 'user-001';

void answerWith(TestScoringModel m, List<AnswerOption> picks) {
  for (var i = 0; i < picks.length; i++) {
    m.selectOption(picks[i]);
    m.submitCurrentAnswer();
    if (i != picks.length - 1) {
      m.nextQuestion();
    }
  }
}

void main() {
  late TestScoringModel model;

  setUp(() {
    model = TestScoringModel();
    model.startTest(moduleTest, userId);
  });

  group('SRS-3.2.4.3-SMC-1', () {
    test(
        'SRS-3.2.4.3-SMC-1: later selection replaces earlier selection returning true',
        () {
      model.selectOption(wrong[0]);
      model.selectOption(right[0]);
      expect(model.submitCurrentAnswer(), isTrue);
    });

    test('SRS-3.2.4.3-SMC-1: latest selection is evaluated returning false', () {
      model.selectOption(right[0]);
      model.selectOption(wrong[0]);
      expect(model.submitCurrentAnswer(), isFalse);
    });
  });

  group('SRS-3.2.4.3-ICS-1', () {
    test('SRS-3.2.4.3-ICS-1: selecting right option and submitting returns true',
        () {
      model.selectOption(right[0]);
      expect(model.submitCurrentAnswer(), isTrue);
    });

    test('SRS-3.2.4.3-ICS-1: selecting wrong option and submitting returns false',
        () {
      model.selectOption(wrong[0]);
      expect(model.submitCurrentAnswer(), isFalse);
    });

    test(
        'SRS-3.2.4.3-ICS-1: feedback is evaluated per question across transitions',
        () {
      model.selectOption(right[0]);
      expect(model.submitCurrentAnswer(), isTrue);
      model.nextQuestion();
      model.selectOption(wrong[1]);
      expect(model.submitCurrentAnswer(), isFalse);
    });
  });

  group('SRS-3.2.4.3-ICS-2', () {
    test('SRS-3.2.4.3-ICS-2: four of four correct produces score of 100', () {
      answerWith(model, [right[0], right[1], right[2], right[3]]);
      expect(model.finishTest().score, equals(100));
    });

    test('SRS-3.2.4.3-ICS-2: none correct produces score of 0', () {
      answerWith(model, [wrong[0], wrong[1], wrong[2], wrong[3]]);
      expect(model.finishTest().score, equals(0));
    });

    test('SRS-3.2.4.3-ICS-2: two of four correct produces score of 50', () {
      answerWith(model, [right[0], right[1], wrong[2], wrong[3]]);
      expect(model.finishTest().score, equals(50));
    });

    test('SRS-3.2.4.3-ICS-2: three of four correct produces score of 75', () {
      answerWith(model, [right[0], right[1], right[2], wrong[3]]);
      expect(model.finishTest().score, equals(75));
    });

    test(
        'SRS-3.2.4.3-ICS-2: three-question test with one correct produces rounded score of 33',
        () {
      final customModel = TestScoringModel();
      customModel.startTest(threeQuestionTest, userId);
      answerWith(customModel, [right[0], wrong[1], wrong[2]]);
      expect(customModel.finishTest().score, equals(33));
    });

    test(
        'SRS-3.2.4.3-ICS-2: three-question test with two correct produces rounded score of 67',
        () {
      final customModel = TestScoringModel();
      customModel.startTest(threeQuestionTest, userId);
      answerWith(customModel, [right[0], right[1], wrong[2]]);
      expect(customModel.finishTest().score, equals(67));
    });

    test(
        'SRS-3.2.4.3-ICS-2: getScore before finishTest equals final score of 75',
        () {
      answerWith(model, [right[0], right[1], right[2], wrong[3]]);
      expect(model.getScore(), equals(75));
      expect(model.finishTest().score, equals(75));
    });

    test(
        'SRS-3.2.4.3-ICS-2: running score over the whole test reflects progress',
        () {
      model.selectOption(right[0]);
      model.submitCurrentAnswer();
      expect(model.getScore(), equals(25));
      model.nextQuestion();
      model.selectOption(wrong[1]);
      model.submitCurrentAnswer();
      expect(model.getScore(), equals(25));
    });
  });

  group('SRS-3.2.6.3-HCR-5', () {
    test('SRS-3.2.6.3-HCR-5: score exactly at passingScore passes', () {
      answerWith(model, [right[0], right[1], right[2], wrong[3]]);
      expect(model.finishTest().passed, isTrue);
    });

    test('SRS-3.2.6.3-HCR-5: score below passingScore fails', () {
      answerWith(model, [right[0], right[1], wrong[2], wrong[3]]);
      expect(model.finishTest().passed, isFalse);
    });

    test('SRS-3.2.6.3-HCR-5: score one point below passingScore fails', () {
      final customModel = TestScoringModel();
      customModel.startTest(strictTest, userId);
      answerWith(customModel, [right[0], right[1], right[2], wrong[3]]);
      expect(customModel.finishTest().passed, isFalse);
    });
  });

  group('CONTRACT-FinishTest', () {
    test('CONTRACT-FinishTest: attempt records testId and userId', () {
      answerWith(model, [right[0], right[1], right[2], right[3]]);
      final attempt = model.finishTest();
      expect(attempt.testId, equals('test-001'));
      expect(attempt.userId, equals('user-001'));
    });

    test('CONTRACT-FinishTest: attempt start time falls in clock window', () {
      final customModel = TestScoringModel();
      final before = DateTime.now();
      customModel.startTest(moduleTest, userId);
      answerWith(customModel, [right[0], right[1], right[2], right[3]]);
      final attempt = customModel.finishTest();
      final after = DateTime.now();
      expect(attempt.startedAt.isBefore(before), isFalse);
      expect(attempt.startedAt.isAfter(after), isFalse);
    });
  });

  group('CONTRACT-StartTest', () {
    test(
        'CONTRACT-StartTest: index is 0 and current question is first question',
        () {
      expect(model.getCurrentQuestionIndex(), equals(0));
      expect(model.getCurrentQuestion(), same(questions[0]));
    });

    test(
        'CONTRACT-StartTest: nextQuestion advances question index and current question',
        () {
      model.nextQuestion();
      expect(model.getCurrentQuestionIndex(), equals(1));
      expect(model.getCurrentQuestion(), same(questions[1]));
    });

    test('CONTRACT-StartTest: starting test again resets index to 0', () {
      model.nextQuestion();
      model.nextQuestion();
      model.startTest(moduleTest, userId);
      expect(model.getCurrentQuestionIndex(), equals(0));
    });
  });
}
