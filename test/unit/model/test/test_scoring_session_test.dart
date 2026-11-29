import 'package:flutter_test/flutter_test.dart';
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/test/test_scoring_model.dart';

const AnswerOption q1Right = AnswerOption(text: 'perro', isCorrect: true);
const AnswerOption q1WrongA = AnswerOption(text: 'gato', isCorrect: false);
const AnswerOption q1WrongB = AnswerOption(text: 'caballo', isCorrect: false);
const AnswerOption q2Right = AnswerOption(text: 'Thank you', isCorrect: true);
const AnswerOption q2WrongA = AnswerOption(text: 'Goodbye', isCorrect: false);
const AnswerOption q2WrongB = AnswerOption(text: 'Please', isCorrect: false);

const ImageQuestion q1 = ImageQuestion(
  id: 'q1',
  prompt: 'Which word matches the picture?',
  options: <AnswerOption>[q1Right, q1WrongA, q1WrongB],
  imageUrl: 'https://upload.wikimedia.org/example/dog.jpg',
);
const AudioQuestion q2 = AudioQuestion(
  id: 'q2',
  prompt: 'What does the speaker say?',
  options: <AnswerOption>[q2Right, q2WrongA, q2WrongB],
  audioUrl: 'https://example.invalid/gracias.mp3',
);
const Test twoQ = Test(
  id: 't-1',
  title: 'Two Question Test',
  passingScore: 70,
  questions: <Question>[q1, q2],
);
const PrerequisiteNotMetException lockEx = PrerequisiteNotMetException('m-1', 'c-2');
final DateTime t0 = DateTime.utc(2026, 3, 1, 9);

/// Returns the object thrown synchronously by [f], or null if nothing was thrown.
Object? syncThrow(void Function() f) {
  try {
    f();
  } catch (e) {
    return e;
  }
  return null;
}

/// Records every ModelEvent's message and source.
class SnapshotListener implements ModelListener {
  final List<String> messages = <String>[];
  final List<Object> sources = <Object>[];

  @override
  void modelChanged(ModelEvent event) {
    messages.add(event.message);
    sources.add(event.source);
  }
}

void main() {
  late TestScoringModel model;
  late SnapshotListener listener;
  late List<String> checked;
  PrerequisiteNotMetException? lock;

  setUp(() {
    checked = <String>[];
    lock = null;
    model = TestScoringModel(
      prerequisiteCheck: (String id) {
        checked.add(id);
        return lock;
      },
      clock: () => t0,
    );
    listener = SnapshotListener();
    model.addModelListener(listener);
  });

  group('CONTRACT-MT1', () {
    test(
        'CONTRACT-MT1: startTest throws prerequisite exception without changing state or emitting events',
        () {
      lock = lockEx;
      final Object? e = syncThrow(() => model.startTest(twoQ, 'u-1'));
      expect(e, same(lockEx));
      expect(listener.messages, isEmpty);
      expect(model.getTest(), isNull);
    });

    test(
        'CONTRACT-MT1: startTest checks test id and succeeds when unlocked',
        () {
      model.startTest(twoQ, 'u-1');
      expect(checked, equals(<String>['t-1']));
      expect(listener.messages, equals(<String>['startTest']));
    });

    test(
        'CONTRACT-MT1: rejected restart preserves active session state and event history',
        () {
      model.startTest(twoQ, 'u-1');
      model.nextQuestion();
      lock = lockEx;
      final Object? e = syncThrow(() => model.startTest(twoQ, 'u-1'));
      expect(e, same(lockEx));
      expect(model.getCurrentQuestionIndex(), equals(1));
      expect(model.getTest(), same(twoQ));
      expect(listener.messages, equals(<String>['startTest', 'nextQuestion']));
    });

    test(
        'CONTRACT-MT1: getPrerequisiteLock delegates to injected prerequisite check',
        () {
      expect(model.getPrerequisiteLock('t-1'), isNull);
      lock = lockEx;
      expect(model.getPrerequisiteLock('t-1'), same(lockEx));
      expect(checked, contains('t-1'));
    });

    test(
        'CONTRACT-MT1: model without prerequisiteCheck treats every test as unlocked',
        () {
      final TestScoringModel unlockedModel = TestScoringModel(clock: () => t0);
      expect(unlockedModel.getPrerequisiteLock('t-1'), isNull);
      unlockedModel.startTest(twoQ, 'u-1');
      expect(unlockedModel.getTest(), same(twoQ));
    });
  });

  group('CONTRACT-MT4', () {
    test(
        'CONTRACT-MT4: each successful mutator emits its exact method name in order',
        () {
      model.startTest(twoQ, 'u-1');
      model.selectOption(q1Right);
      model.submitCurrentAnswer();
      model.nextQuestion();
      model.selectOption(q2WrongA);
      model.submitCurrentAnswer();
      model.finishTest();
      expect(
        listener.messages,
        equals(<String>[
          'startTest',
          'selectOption',
          'submitCurrentAnswer',
          'nextQuestion',
          'selectOption',
          'submitCurrentAnswer',
          'finishTest',
        ]),
      );
    });

    test('CONTRACT-MT4: emitted events reference the model instance as source',
        () {
      model.startTest(twoQ, 'u-1');
      model.selectOption(q1Right);
      expect(listener.sources, hasLength(2));
      expect(listener.sources, everyElement(same(model)));
    });
  });

  group('CONTRACT-MT5', () {
    test(
        'CONTRACT-MT5: startTest rejects test with zero questions with ArgumentError',
        () {
      const Test emptyTest = Test(
        id: 't-0',
        title: 'Empty Test',
        passingScore: 70,
        questions: <Question>[],
      );
      final Object? e = syncThrow(() => model.startTest(emptyTest, 'u-1'));
      expect(e, isA<ArgumentError>());
      expect(listener.messages, isEmpty);
      expect(model.getTest(), isNull);
    });

    test('CONTRACT-MT5: startTest rejects empty userId with ArgumentError', () {
      final Object? e = syncThrow(() => model.startTest(twoQ, ''));
      expect(e, isA<ArgumentError>());
      expect(listener.messages, isEmpty);
      expect(model.getTest(), isNull);
    });

    test(
        'CONTRACT-MT5: startTest rejects whitespace-only userId with ArgumentError',
        () {
      final Object? e = syncThrow(() => model.startTest(twoQ, '   '));
      expect(e, isA<ArgumentError>());
      expect(listener.messages, isEmpty);
      expect(model.getTest(), isNull);
    });

    test(
        'CONTRACT-MT5: startTest rejects question with zero correct options with ArgumentError',
        () {
      const SimulationQuestion noCorrectQuestion = SimulationQuestion(
        id: 'q-zero',
        prompt: 'Pick one',
        options: <AnswerOption>[
          AnswerOption(text: 'A', isCorrect: false),
          AnswerOption(text: 'B', isCorrect: false),
          AnswerOption(text: 'C', isCorrect: false),
        ],
        scenarioText: 'At the ticket counter',
      );
      const Test zeroCorrectTest = Test(
        id: 't-z',
        title: 'Zero Correct Test',
        passingScore: 70,
        questions: <Question>[noCorrectQuestion],
      );
      final Object? e =
          syncThrow(() => model.startTest(zeroCorrectTest, 'u-1'));
      expect(e, isA<ArgumentError>());
      expect(listener.messages, isEmpty);
      expect(model.getTest(), isNull);
    });

    test(
        'CONTRACT-MT5: startTest rejects question with multiple correct options with ArgumentError',
        () {
      const SimulationQuestion twoCorrectQuestion = SimulationQuestion(
        id: 'q-two',
        prompt: 'Pick one',
        options: <AnswerOption>[
          AnswerOption(text: 'A', isCorrect: true),
          AnswerOption(text: 'B', isCorrect: true),
          AnswerOption(text: 'C', isCorrect: false),
        ],
        scenarioText: 'At the hotel desk',
      );
      const Test twoCorrectTest = Test(
        id: 't-2c',
        title: 'Two Correct Test',
        passingScore: 70,
        questions: <Question>[twoCorrectQuestion],
      );
      final Object? e = syncThrow(() => model.startTest(twoCorrectTest, 'u-1'));
      expect(e, isA<ArgumentError>());
      expect(listener.messages, isEmpty);
      expect(model.getTest(), isNull);
    });

    test(
        'CONTRACT-MT5: startTest during an active session resets all session state',
        () {
      model.startTest(twoQ, 'u-1');
      model.selectOption(q1Right);
      model.submitCurrentAnswer();
      model.nextQuestion();
      model.startTest(twoQ, 'u-1');
      expect(model.getCurrentQuestionIndex(), equals(0));
      expect(model.getSelectedOption(), isNull);
      expect(model.getAnsweredCount(), equals(0));
      expect(model.getScore(), equals(0));
      expect(model.isFinished(), isFalse);
      expect(model.getLastAttempt(), isNull);
      expect(listener.messages, isNotEmpty);
      expect(listener.messages.last, equals('startTest'));
    });
  });

  group('CONTRACT-MT6', () {
    test('CONTRACT-MT6: selectOption before startTest throws StateError', () {
      final int beforeCount = listener.messages.length;
      final Object? e = syncThrow(() => model.selectOption(q1Right));
      expect(e, isA<StateError>());
      expect(listener.messages.length, equals(beforeCount));
    });

    test(
        'CONTRACT-MT6: selectOption after submitCurrentAnswer throws StateError and keeps selection',
        () {
      model.startTest(twoQ, 'u-1');
      model.selectOption(q1Right);
      model.submitCurrentAnswer();
      final int beforeCount = listener.messages.length;
      final Object? e = syncThrow(() => model.selectOption(q1WrongA));
      expect(e, isA<StateError>());
      expect(listener.messages.length, equals(beforeCount));
      expect(model.getSelectedOption(), same(q1Right));
    });

    test('CONTRACT-MT6: selectOption in end state throws StateError', () {
      model.startTest(twoQ, 'u-1');
      model.nextQuestion();
      model.nextQuestion();
      final int beforeCount = listener.messages.length;
      final Object? e = syncThrow(() => model.selectOption(q2Right));
      expect(e, isA<StateError>());
      expect(listener.messages.length, equals(beforeCount));
    });

    test(
        'CONTRACT-MT6: re-selecting an option before submit emits selectOption and updates selection',
        () {
      model.startTest(twoQ, 'u-1');
      model.selectOption(q1WrongA);
      model.selectOption(q1Right);
      expect(
        listener.messages,
        equals(<String>['startTest', 'selectOption', 'selectOption']),
      );
      expect(model.getSelectedOption(), same(q1Right));
    });

    test(
        'CONTRACT-MT6: submitCurrentAnswer without a selection throws StateError',
        () {
      model.startTest(twoQ, 'u-1');
      final int beforeCount = listener.messages.length;
      final Object? e = syncThrow(() => model.submitCurrentAnswer());
      expect(e, isA<StateError>());
      expect(listener.messages.length, equals(beforeCount));
      expect(model.getAnsweredCount(), equals(0));
    });

    test(
        'CONTRACT-MT6: submitCurrentAnswer twice on same question throws StateError',
        () {
      model.startTest(twoQ, 'u-1');
      model.selectOption(q1Right);
      model.submitCurrentAnswer();
      final int beforeCount = listener.messages.length;
      final Object? e = syncThrow(() => model.submitCurrentAnswer());
      expect(e, isA<StateError>());
      expect(listener.messages.length, equals(beforeCount));
      expect(model.getAnsweredCount(), equals(1));
    });

    test(
        'CONTRACT-MT6: submitCurrentAnswer before startTest throws StateError',
        () {
      final int beforeCount = listener.messages.length;
      final Object? e = syncThrow(() => model.submitCurrentAnswer());
      expect(e, isA<StateError>());
      expect(listener.messages.length, equals(beforeCount));
    });
  });

  group('CONTRACT-MT7', () {
    test(
        'CONTRACT-MT7: nextQuestion advances without answering and emits nextQuestion',
        () {
      model.startTest(twoQ, 'u-1');
      model.nextQuestion();
      expect(model.getCurrentQuestionIndex(), equals(1));
      expect(model.getCurrentQuestion(), same(q2));
      expect(listener.messages, isNotEmpty);
      expect(listener.messages.last, equals('nextQuestion'));
    });

    test('CONTRACT-MT7: nextQuestion may advance to end state', () {
      model.startTest(twoQ, 'u-1');
      model.nextQuestion();
      model.nextQuestion();
      expect(model.getCurrentQuestionIndex(), equals(2));
      expect(model.getCurrentQuestion(), isNull);
      expect(model.isAtEnd(), isTrue);
    });

    test('CONTRACT-MT7: nextQuestion beyond end state throws StateError', () {
      model.startTest(twoQ, 'u-1');
      model.nextQuestion();
      model.nextQuestion();
      final int beforeCount = listener.messages.length;
      final Object? e = syncThrow(() => model.nextQuestion());
      expect(e, isA<StateError>());
      expect(model.getCurrentQuestionIndex(), equals(2));
      expect(listener.messages.length, equals(beforeCount));
    });

    test('CONTRACT-MT7: nextQuestion before startTest throws StateError', () {
      final int beforeCount = listener.messages.length;
      final Object? e = syncThrow(() => model.nextQuestion());
      expect(e, isA<StateError>());
      expect(model.getCurrentQuestionIndex(), equals(0));
      expect(listener.messages.length, equals(beforeCount));
    });
  });

  group('CONTRACT-MT8', () {
    test(
        'CONTRACT-MT8: finishTest before all questions answered scores unanswered as incorrect',
        () {
      model.startTest(twoQ, 'u-1');
      model.selectOption(q1Right);
      model.submitCurrentAnswer();
      final TestAttempt a = model.finishTest();
      expect(a.score, equals(50));
      expect(a.passed, isFalse);
      expect(model.isFinished(), isTrue);
    });

    test(
        'CONTRACT-MT8: finishTest with no answered questions yields score 0 and stores attempt',
        () {
      model.startTest(twoQ, 'u-1');
      final TestAttempt a = model.finishTest();
      expect(a.score, equals(0));
      expect(a.passed, isFalse);
      expect(model.getLastAttempt(), same(a));
    });
  });

  group('CONTRACT-MT9', () {
    test('CONTRACT-MT9: second finishTest throws StateError and keeps attempt',
        () {
      model.startTest(twoQ, 'u-1');
      final TestAttempt a = model.finishTest();
      final Object? e = syncThrow(() => model.finishTest());
      expect(e, isA<StateError>());
      expect(model.getLastAttempt(), same(a));
      expect(listener.messages, isNotEmpty);
      expect(listener.messages.last, equals('finishTest'));
      expect(
        listener.messages.where((String m) => m == 'finishTest').length,
        equals(1),
      );
    });

    test('CONTRACT-MT9: selectOption after finishTest throws StateError', () {
      model.startTest(twoQ, 'u-1');
      model.finishTest();
      final int beforeCount = listener.messages.length;
      final Object? e = syncThrow(() => model.selectOption(q1Right));
      expect(e, isA<StateError>());
      expect(listener.messages.length, equals(beforeCount));
    });

    test('CONTRACT-MT9: submitCurrentAnswer after finishTest throws StateError',
        () {
      model.startTest(twoQ, 'u-1');
      model.selectOption(q1Right);
      model.finishTest();
      final int beforeCount = listener.messages.length;
      final Object? e = syncThrow(() => model.submitCurrentAnswer());
      expect(e, isA<StateError>());
      expect(listener.messages.length, equals(beforeCount));
      expect(model.getAnsweredCount(), equals(0));
    });

    test('CONTRACT-MT9: nextQuestion after finishTest throws StateError', () {
      model.startTest(twoQ, 'u-1');
      model.finishTest();
      final int beforeCount = listener.messages.length;
      final Object? e = syncThrow(() => model.nextQuestion());
      expect(e, isA<StateError>());
      expect(listener.messages.length, equals(beforeCount));
      expect(model.getCurrentQuestionIndex(), equals(0));
    });

    test(
        'CONTRACT-MT9: startTest after finishTest clears finished state and last attempt',
        () {
      model.startTest(twoQ, 'u-1');
      model.finishTest();
      model.startTest(twoQ, 'u-1');
      expect(model.isFinished(), isFalse);
      expect(model.getLastAttempt(), isNull);
      expect(model.getCurrentQuestionIndex(), equals(0));
      expect(listener.messages, isNotEmpty);
      expect(listener.messages.last, equals('startTest'));
    });
  });

  group('CONTRACT-MT10', () {
    test(
        'CONTRACT-MT10: finishTest uses injected clock startedAt for attempt and id',
        () {
      model.startTest(twoQ, 'u-1');
      final TestAttempt a = model.finishTest();
      expect(a.startedAt, equals(t0));
      expect(a.id, equals('u-1_t-1_${t0.microsecondsSinceEpoch}'));
    });

    test('CONTRACT-MT10: subsequent startTest reads updated clock value once',
        () {
      final DateTime t1 = DateTime.utc(2026, 3, 2, 10);
      int calls = 0;
      final TestScoringModel advancingModel = TestScoringModel(
        clock: () {
          calls++;
          return calls == 1 ? t0 : t1;
        },
      );
      advancingModel.startTest(twoQ, 'u-1');
      advancingModel.finishTest();
      advancingModel.startTest(twoQ, 'u-1');
      final TestAttempt a = advancingModel.finishTest();
      expect(a.startedAt, equals(t1));
      expect(a.id, equals('u-1_t-1_${t1.microsecondsSinceEpoch}'));
    });
  });

  group('CONTRACT-MT11', () {
    test('CONTRACT-MT11: getters return initial defaults before startTest', () {
      expect(model.getTest(), isNull);
      expect(model.getQuestionCount(), equals(0));
      expect(model.getSelectedOption(), isNull);
      expect(model.getCurrentResult(), isNull);
      expect(model.getAnsweredCount(), equals(0));
      expect(model.isAtEnd(), isFalse);
      expect(model.isFinished(), isFalse);
      expect(model.getLastAttempt(), isNull);
    });

    test('CONTRACT-MT11: getTest and getQuestionCount reflect active test', () {
      model.startTest(twoQ, 'u-1');
      expect(model.getTest(), same(twoQ));
      expect(model.getQuestionCount(), equals(2));
    });

    test(
        'CONTRACT-MT11: getSelectedOption tracks selection and clears on nextQuestion',
        () {
      model.startTest(twoQ, 'u-1');
      model.selectOption(q1WrongA);
      expect(model.getSelectedOption(), same(q1WrongA));
      model.nextQuestion();
      expect(model.getSelectedOption(), isNull);
    });

    test(
        'CONTRACT-MT11: getCurrentResult is null until submit and resets on nextQuestion',
        () {
      model.startTest(twoQ, 'u-1');
      expect(model.getCurrentResult(), isNull);
      model.selectOption(q1Right);
      model.submitCurrentAnswer();
      expect(model.getCurrentResult(), isTrue);
      expect(model.getSelectedOption(), same(q1Right));
      model.nextQuestion();
      expect(model.getCurrentResult(), isNull);
    });

    test(
        'CONTRACT-MT11: getCurrentResult returns false after submitting wrong option',
        () {
      model.startTest(twoQ, 'u-1');
      model.selectOption(q1WrongB);
      model.submitCurrentAnswer();
      expect(model.getCurrentResult(), isFalse);
    });

    test('CONTRACT-MT11: getAnsweredCount increments once per submission', () {
      model.startTest(twoQ, 'u-1');
      expect(model.getAnsweredCount(), equals(0));
      model.selectOption(q1Right);
      model.submitCurrentAnswer();
      expect(model.getAnsweredCount(), equals(1));
      model.nextQuestion();
      model.selectOption(q2Right);
      model.submitCurrentAnswer();
      expect(model.getAnsweredCount(), equals(2));
    });

    test(
        'CONTRACT-MT11: isAtEnd is false on last question and true past last question',
        () {
      model.startTest(twoQ, 'u-1');
      model.nextQuestion();
      expect(model.isAtEnd(), isFalse);
      model.nextQuestion();
      expect(model.isAtEnd(), isTrue);
    });

    test(
        'CONTRACT-MT11: finishTest updates getLastAttempt, isFinished, score and passed',
        () {
      model.startTest(twoQ, 'u-1');
      model.selectOption(q1Right);
      model.submitCurrentAnswer();
      model.nextQuestion();
      model.selectOption(q2Right);
      model.submitCurrentAnswer();
      final TestAttempt a = model.finishTest();
      expect(model.getLastAttempt(), same(a));
      expect(model.isFinished(), isTrue);
      expect(a.score, equals(100));
      expect(a.passed, isTrue);
    });
  });
}
