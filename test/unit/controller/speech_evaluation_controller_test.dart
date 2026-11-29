// Traceability Matrix:
// | REQ             | Traces to                                           |
// |-----------------|-----------------------------------------------------|
// | REQ-CTRL-SPE-01 | SRS-3.2.3.2-SR-1, CONTRACT-PR8                      |
// | REQ-CTRL-SPE-02 | SRS-3.2.3.2-SR-1, CONTRACT-PR4                      |
// | REQ-CTRL-SPE-03 | CONTRACT-PR8                                        |
// | REQ-CTRL-SPE-04 | SRS-3.2.3.3-ODARC-1, SRS-3.2.3.2-SR-3               |
// | REQ-CTRL-SPE-05 | SRS-3.2.3.3-ODARC-1, SRS-3.2.3.2-SR-3, CONTRACT-PR2 |
// | REQ-CTRL-SPE-06 | SRS-3.2.3.3-VFR-2                                   |
// | REQ-CTRL-SPE-07 | SRS-3.2.3.3-PMFF-2, SRS-3.2.6.3-HCR-3               |
// | REQ-CTRL-SPE-08 | SRS-3.2.3.3-VFR-2, SRS-3.2.3.3-PMFF-2               |
// | REQ-CTRL-SPE-09 | SRS-3.2.3.3-LST-1, CONTRACT-PR2                     |
// | REQ-CTRL-SPE-10 | CONTRACT-PR9                                        |
// | REQ-CTRL-SPE-11 | CONTRACT-PR8                                        |
// | REQ-CTRL-SPE-12 | CONTRACT-PR8, CONTRACT-PR2                          |

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/speech_evaluation_controller.dart';
import 'package:pontis/src/model/pronunciation/azure_pronunciation_assessor.dart';
import 'package:pontis/src/model/pronunciation/speech_evaluation_model.dart';
import 'package:pontis/src/model/pronunciation/speech_recognizer.dart';

class _SilentRecognizer implements SpeechRecognizer {
  @override
  String transcribe(Object audio) => '';
}

class RecordingSpeechEvaluationModel extends SpeechEvaluationModel {
  RecordingSpeechEvaluationModel()
      : super(
          _SilentRecognizer(),
          AzurePronunciationAssessor('https://assessor.invalid'),
        );

  final List<String> calls = <String>[];
  final List<Object?> args = <Object?>[];
  Object? throwOnStart;
  Object? throwOnNext;
  final Completer<void> startGate = Completer<void>();
  final Completer<void> stopGate = Completer<void>();

  @override
  void loadExercise(PronunciationExercise exercise) {
    calls.add('loadExercise');
    args.add(exercise);
  }

  @override
  void loadPhraseSet(List<PronunciationExercise> phrases) {
    calls.add('loadPhraseSet');
    args.add(phrases);
  }

  @override
  Future<void> startRecording() {
    calls.add('startRecording');
    args.add(null);
    final Object? error = throwOnStart;
    if (error != null) throw error;
    return startGate.future;
  }

  @override
  Future<void> stopRecording() {
    calls.add('stopRecording');
    args.add(null);
    return stopGate.future;
  }

  @override
  void nextPhrase() {
    calls.add('nextPhrase');
    args.add(null);
    final Object? error = throwOnNext;
    if (error != null) throw error;
  }

  @override
  void skipPhrase() {
    calls.add('skipPhrase');
    args.add(null);
  }

  @override
  PronunciationResult evaluateSpeech(Object audio) {
    calls.add('evaluateSpeech');
    args.add(audio);
    return const PronunciationResult(
      score: 0.0,
      recognizedText: '',
      feedback: '',
      passed: false,
    );
  }
}

class _OtherModel extends AbstractModel {}

void main() {
  const PronunciationExercise exerciseHola = PronunciationExercise(
    phrase: 'hola',
    referenceAudioUrl: 'https://example.invalid/hola.mp3',
  );
  const PronunciationExercise exerciseGracias = PronunciationExercise(
    phrase: 'gracias',
    referenceAudioUrl: 'https://example.invalid/gracias.mp3',
  );

  late RecordingSpeechEvaluationModel fake;
  late SpeechEvaluationController controller;

  setUp(() {
    fake = RecordingSpeechEvaluationModel();
    controller = SpeechEvaluationController()..setModel(fake);
  });

  group('SpeechEvaluationController', () {
    test(
      'REQ-CTRL-SPE-01: load with PronunciationExercise delegates to loadExercise with same instance',
      () {
        controller.operation('load', exerciseHola);

        expect(fake.calls, <String>['loadExercise']);
        expect(fake.args, hasLength(1));
        expect(fake.args[0], same(exerciseHola));
      },
    );

    test(
      'REQ-CTRL-SPE-02: load with non-empty List<PronunciationExercise> delegates to loadPhraseSet with same list',
      () {
        final List<PronunciationExercise> phrases = <PronunciationExercise>[
          exerciseHola,
          exerciseGracias,
        ];

        controller.operation('load', phrases);

        expect(fake.calls, <String>['loadPhraseSet']);
        expect(fake.args, hasLength(1));
        expect(fake.args[0], same(phrases));
      },
    );

    final List<(String, dynamic)> invalidPayloads = <(String, dynamic)>[
      ('null', null),
      ('empty PronunciationExercise list', <PronunciationExercise>[]),
      ('String', 'hola'),
      ('List<Object>', <Object>[exerciseHola]),
    ];

    for (final (String label, dynamic payload) in invalidPayloads) {
      test(
        'REQ-CTRL-SPE-03: load with invalid payload ($label) throws ArgumentError without calling model',
        () {
          expect(
            () => controller.operation('load', payload),
            throwsA(isA<ArgumentError>()),
          );
          expect(fake.calls, isEmpty);
        },
      );
    }

    test(
      'REQ-CTRL-SPE-04: startRecording invokes model.startRecording synchronously without awaiting completion',
      () {
        controller.operation('startRecording');

        expect(fake.calls, <String>['startRecording']);
        expect(fake.startGate.isCompleted, isFalse);
      },
    );

    test(
      'REQ-CTRL-SPE-05: stopRecording invokes model.stopRecording synchronously without awaiting completion',
      () {
        controller.operation('stopRecording');

        expect(fake.calls, <String>['stopRecording']);
        expect(fake.stopGate.isCompleted, isFalse);
      },
    );

    test(
      'REQ-CTRL-SPE-06: next invokes model.nextPhrase',
      () {
        controller.operation('next');

        expect(fake.calls, <String>['nextPhrase']);
      },
    );

    test(
      'REQ-CTRL-SPE-07: skip invokes model.skipPhrase',
      () {
        controller.operation('skip');

        expect(fake.calls, <String>['skipPhrase']);
      },
    );

    test(
      'REQ-CTRL-SPE-08: start, stop, start, stop delegates in exact sequence',
      () {
        controller.operation('startRecording');
        controller.operation('stopRecording');
        controller.operation('startRecording');
        controller.operation('stopRecording');

        expect(
          fake.calls,
          <String>[
            'startRecording',
            'stopRecording',
            'startRecording',
            'stopRecording',
          ],
        );
      },
    );

    test(
      'REQ-CTRL-SPE-09: controller actions never invoke evaluateSpeech',
      () {
        controller.operation(
          'load',
          <PronunciationExercise>[exerciseHola, exerciseGracias],
        );
        controller.operation('startRecording');
        controller.operation('stopRecording');
        controller.operation('next');
        controller.operation('skip');

        expect(fake.calls, isNot(contains('evaluateSpeech')));
      },
    );

    test(
      'REQ-CTRL-SPE-10: synchronous error from startRecording propagates unchanged',
      () {
        final StateError error = StateError('busy');
        fake.throwOnStart = error;

        expect(
          () => controller.operation('startRecording'),
          throwsA(same(error)),
        );
      },
    );

    test(
      'REQ-CTRL-SPE-10: synchronous error from nextPhrase propagates unchanged',
      () {
        final StateError error = StateError('locked');
        fake.throwOnNext = error;

        expect(
          () => controller.operation('next'),
          throwsA(same(error)),
        );
      },
    );

    test(
      'REQ-CTRL-SPE-11: operation with no bound model throws StateError',
      () {
        final SpeechEvaluationController unbound = SpeechEvaluationController();

        expect(
          () => unbound.operation('next'),
          throwsA(isA<StateError>()),
        );
      },
    );

    test(
      'REQ-CTRL-SPE-11: operation with non-SpeechEvaluationModel throws StateError',
      () {
        final SpeechEvaluationController wrongModelController =
            SpeechEvaluationController()..setModel(_OtherModel());

        expect(
          () => wrongModelController.operation('next'),
          throwsA(isA<StateError>()),
        );
      },
    );

    for (final String action in <String>['dance', 'stopAndEvaluate', '']) {
      test(
        'REQ-CTRL-SPE-12: unknown action "$action" throws UnsupportedError without calling model',
        () {
          expect(
            () => controller.operation(action),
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
    }
  });
}
