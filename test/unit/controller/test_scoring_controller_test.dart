import 'package:flutter_test/flutter_test.dart';
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/test_scoring_controller.dart';
import 'package:pontis/src/model/test/test_scoring_model.dart';

const AnswerOption optRight = AnswerOption(text: 'hola', isCorrect: true);
const AnswerOption optWrong = AnswerOption(text: 'adios', isCorrect: false);

const Test sampleTest = Test(
  id: 't-x',
  title: 'Sample Test',
  passingScore: 70,
  questions: <Question>[
    SimulationQuestion(
      id: 'q1',
      prompt: 'Greet your friend',
      options: <AnswerOption>[optRight, optWrong],
      scenarioText: 'You meet a friend in the street.',
    ),
  ],
);

/// Returns the object thrown synchronously by [f], or null if nothing was thrown.
Object? syncThrow(void Function() f) {
  try {
    f();
  } catch (e) {
    return e;
  }
  return null;
}

/// Recording fake (ruling CT3): overrides the 5 mutators WITHOUT calling super.
class RecordingTestScoringModel extends TestScoringModel {
  final List<String> names = <String>[];
  final List<Object?> args = <Object?>[];
  final Map<String, Object> throwOn = <String, Object>{};
  bool submitResult = true;
  final TestAttempt attempt = TestAttempt(
    id: 'a-1',
    testId: 't-x',
    userId: 'u-1',
    startedAt: DateTime.utc(2026, 1, 1),
    score: 100,
    passed: true,
  );

  void _record(String name, [Object? arg]) {
    names.add(name);
    args.add(arg);
    final Object? error = throwOn[name];
    if (error != null) throw error;
  }

  @override
  void startTest(Test test, String userId) => _record('startTest', (test, userId));

  @override
  void selectOption(AnswerOption option) => _record('selectOption', option);

  @override
  bool submitCurrentAnswer() {
    _record('submitCurrentAnswer');
    return submitResult;
  }

  @override
  void nextQuestion() => _record('nextQuestion');

  @override
  TestAttempt finishTest() {
    _record('finishTest');
    return attempt;
  }
}

/// A model of the wrong type for REQ-CTRL-MT-09.
class _OtherModel extends AbstractModel {}

void main() {
  late TestScoringController controller;
  late RecordingTestScoringModel model;

  setUp(() {
    controller = TestScoringController();
    model = RecordingTestScoringModel();
    controller.setModel(model);
  });

  group('REQ-CTRL-MT-01', () {
    test(
        'REQ-CTRL-MT-01: start dispatches startTest(test, userId) once with same instances',
        () {
      controller.operation('start', (test: sampleTest, userId: 'u-1'));
      expect(model.names, <String>['startTest']);
      expect(model.args.single, isA<(Test, String)>());
      final (Test recordedTest, String recordedUserId) =
          model.args.single! as (Test, String);
      expect(recordedTest, same(sampleTest));
      expect(recordedUserId, 'u-1');
    });
  });

  group('REQ-CTRL-MT-02', () {
    test('REQ-CTRL-MT-02: start with null payload throws ArgumentError with zero calls', () {
      final Object? e = syncThrow(() => controller.operation('start', null));
      expect(e, isA<ArgumentError>());
      expect(model.names, isEmpty);
    });

    test('REQ-CTRL-MT-02: start with bare Test payload throws ArgumentError with zero calls', () {
      final Object? e = syncThrow(() => controller.operation('start', sampleTest));
      expect(e, isA<ArgumentError>());
      expect(model.names, isEmpty);
    });

    test('REQ-CTRL-MT-02: start with String payload throws ArgumentError with zero calls', () {
      final Object? e = syncThrow(() => controller.operation('start', 'u-1'));
      expect(e, isA<ArgumentError>());
      expect(model.names, isEmpty);
    });

    test('REQ-CTRL-MT-02: start with positional record throws ArgumentError with zero calls', () {
      final Object? e = syncThrow(() => controller.operation('start', (sampleTest, 'u-1')));
      expect(e, isA<ArgumentError>());
      expect(model.names, isEmpty);
    });

    test('REQ-CTRL-MT-02: start with wrong field name throws ArgumentError with zero calls', () {
      final Object? e = syncThrow(
        () => controller.operation('start', (test: sampleTest, user: 'u-1')),
      );
      expect(e, isA<ArgumentError>());
      expect(model.names, isEmpty);
    });

    test('REQ-CTRL-MT-02: start with empty userId throws ArgumentError with zero calls', () {
      final Object? e = syncThrow(
        () => controller.operation('start', (test: sampleTest, userId: '')),
      );
      expect(e, isA<ArgumentError>());
      expect(model.names, isEmpty);
    });

    test('REQ-CTRL-MT-02: start with whitespace-only userId throws ArgumentError with zero calls', () {
      final Object? e = syncThrow(
        () => controller.operation('start', (test: sampleTest, userId: '   ')),
      );
      expect(e, isA<ArgumentError>());
      expect(model.names, isEmpty);
    });
  });

  group('REQ-CTRL-MT-03', () {
    test('REQ-CTRL-MT-03: start propagates PrerequisiteNotMetException unchanged', () {
      const PrerequisiteNotMetException expected =
          PrerequisiteNotMetException('m-x', 'c-x');
      model.throwOn['startTest'] = expected;
      final Object? e = syncThrow(
        () => controller.operation('start', (test: sampleTest, userId: 'u-1')),
      );
      expect(e, same(expected));
      expect(model.names, <String>['startTest']);
    });
  });

  group('REQ-CTRL-MT-04', () {
    test('REQ-CTRL-MT-04: select dispatches selectOption(option) once', () {
      controller.operation('select', optRight);
      expect(model.names, <String>['selectOption']);
      expect(model.args.single, same(optRight));
    });
  });

  group('REQ-CTRL-MT-05', () {
    test('REQ-CTRL-MT-05: select with null payload throws ArgumentError with zero calls', () {
      final Object? e = syncThrow(() => controller.operation('select', null));
      expect(e, isA<ArgumentError>());
      expect(model.names, isEmpty);
    });

    test('REQ-CTRL-MT-05: select with String payload throws ArgumentError with zero calls', () {
      final Object? e = syncThrow(() => controller.operation('select', 'hola'));
      expect(e, isA<ArgumentError>());
      expect(model.names, isEmpty);
    });

    test('REQ-CTRL-MT-05: select with int payload throws ArgumentError with zero calls', () {
      final Object? e = syncThrow(() => controller.operation('select', 0));
      expect(e, isA<ArgumentError>());
      expect(model.names, isEmpty);
    });
  });

  group('REQ-CTRL-MT-06', () {
    test('REQ-CTRL-MT-06: submit with no payload dispatches submitCurrentAnswer() once', () {
      controller.operation('submit');
      expect(model.names, <String>['submitCurrentAnswer']);
    });

    test('REQ-CTRL-MT-06: submit ignores payload and dispatches submitCurrentAnswer() once', () {
      controller.operation('submit', 42);
      expect(model.names, <String>['submitCurrentAnswer']);
    });
  });

  group('REQ-CTRL-MT-07', () {
    test('REQ-CTRL-MT-07: next dispatches nextQuestion() once', () {
      controller.operation('next');
      expect(model.names, <String>['nextQuestion']);
    });
  });

  group('REQ-CTRL-MT-08', () {
    test('REQ-CTRL-MT-08: finish dispatches finishTest() once', () {
      controller.operation('finish');
      expect(model.names, <String>['finishTest']);
    });
  });

  group('REQ-CTRL-MT-09', () {
    test('REQ-CTRL-MT-09: no model with valid start payload throws StateError', () {
      final TestScoringController uninjected = TestScoringController();
      final Object? e = syncThrow(
        () => uninjected.operation('start', (test: sampleTest, userId: 'u-1')),
      );
      expect(e, isA<StateError>());
      expect(model.names, isEmpty);
    });

    test('REQ-CTRL-MT-09: no model with null start payload throws StateError before payload check', () {
      final TestScoringController uninjected = TestScoringController();
      final Object? e = syncThrow(() => uninjected.operation('start', null));
      expect(e, isA<StateError>());
    });

    test('REQ-CTRL-MT-09: wrong model type throws StateError', () {
      final TestScoringController wrongModelController = TestScoringController();
      wrongModelController.setModel(_OtherModel());
      final Object? e = syncThrow(() => wrongModelController.operation('next'));
      expect(e, isA<StateError>());
      expect(model.names, isEmpty);
    });
  });

  group('REQ-CTRL-MT-10', () {
    test('REQ-CTRL-MT-10: unknown action finalize throws UnsupportedError with zero calls', () {
      final Object? e = syncThrow(() => controller.operation('finalize'));
      expect(e, allOf(isA<UnsupportedError>(), isNot(isA<UnimplementedError>())));
      expect(model.names, isEmpty);
    });

    test('REQ-CTRL-MT-10: unknown action selectAnswer throws UnsupportedError with zero calls', () {
      final Object? e = syncThrow(() => controller.operation('selectAnswer'));
      expect(e, allOf(isA<UnsupportedError>(), isNot(isA<UnimplementedError>())));
      expect(model.names, isEmpty);
    });

    test('REQ-CTRL-MT-10: empty action throws UnsupportedError with zero calls', () {
      final Object? e = syncThrow(() => controller.operation(''));
      expect(e, allOf(isA<UnsupportedError>(), isNot(isA<UnimplementedError>())));
      expect(model.names, isEmpty);
    });

    test('REQ-CTRL-MT-10: mismatched case action Start throws UnsupportedError with zero calls', () {
      final Object? e = syncThrow(() => controller.operation('Start'));
      expect(e, allOf(isA<UnsupportedError>(), isNot(isA<UnimplementedError>())));
      expect(model.names, isEmpty);
    });
  });

  group('REQ-CTRL-MT-11', () {
    test('REQ-CTRL-MT-11: select propagates StateError from model unchanged', () {
      final StateError err = StateError('model rejected');
      model.throwOn['selectOption'] = err;
      final Object? e = syncThrow(() => controller.operation('select', optRight));
      expect(e, same(err));
      expect(model.names, <String>['selectOption']);
    });

    test('REQ-CTRL-MT-11: submit propagates StateError from model unchanged', () {
      final StateError err = StateError('model rejected');
      model.throwOn['submitCurrentAnswer'] = err;
      final Object? e = syncThrow(() => controller.operation('submit'));
      expect(e, same(err));
      expect(model.names, <String>['submitCurrentAnswer']);
    });

    test('REQ-CTRL-MT-11: next propagates StateError from model unchanged', () {
      final StateError err = StateError('model rejected');
      model.throwOn['nextQuestion'] = err;
      final Object? e = syncThrow(() => controller.operation('next'));
      expect(e, same(err));
      expect(model.names, <String>['nextQuestion']);
    });

    test('REQ-CTRL-MT-11: finish propagates StateError from model unchanged', () {
      final StateError err = StateError('model rejected');
      model.throwOn['finishTest'] = err;
      final Object? e = syncThrow(() => controller.operation('finish'));
      expect(e, same(err));
      expect(model.names, <String>['finishTest']);
    });
  });

  group('REQ-CTRL-MT-12', () {
    test('REQ-CTRL-MT-12: full flow yields exact ordered model calls', () {
      controller.operation('start', (test: sampleTest, userId: 'u-1'));
      controller.operation('select', optWrong);
      controller.operation('submit');
      controller.operation('next');
      controller.operation('finish');
      expect(
        model.names,
        <String>[
          'startTest',
          'selectOption',
          'submitCurrentAnswer',
          'nextQuestion',
          'finishTest',
        ],
      );
    });
  });
}
