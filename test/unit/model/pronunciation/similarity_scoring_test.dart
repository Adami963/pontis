import 'package:flutter_test/flutter_test.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/pronunciation/azure_pronunciation_assessor.dart';
import 'package:pontis/src/model/pronunciation/speech_evaluation_model.dart';
import 'package:pontis/src/model/pronunciation/speech_recognizer.dart';

const exercise = PronunciationExercise(
  phrase: 'gatos',
  referenceAudioUrl: 'https://example.com/gatos.mp3',
);

final audio = Object();

class _FakeRecognizer implements SpeechRecognizer {
  String transcription;
  Object? lastAudio;

  _FakeRecognizer(this.transcription);

  @override
  String transcribe(Object audio) {
    lastAudio = audio;
    return transcription;
  }
}

class _UppercaseRecognizer implements SpeechRecognizer {
  @override
  String transcribe(Object audio) {
    return 'GATOS';
  }
}

class _ThrowingRecognizer implements SpeechRecognizer {
  @override
  String transcribe(Object audio) {
    throw const ModelInitializationException('Vosk', 'Recognizer not ready');
  }
}

class _CountingAssessor extends AzurePronunciationAssessor {
  int calls = 0;

  _CountingAssessor() : super('https://assessor.invalid');

  @override
  PronunciationResult assess(Object audio, String referenceText) {
    calls++;
    throw StateError('Azure assessor must not be called');
  }
}

void main() {
  late _FakeRecognizer recognizer;
  late _CountingAssessor assessor;
  late SpeechEvaluationModel model;

  setUp(() {
    recognizer = _FakeRecognizer('gatos');
    assessor = _CountingAssessor();
    model = SpeechEvaluationModel(recognizer, assessor);
    model.loadExercise(exercise);
  });

  group('SRS-3.2.3.3-SLE-1', () {
    test(
      'SRS-3.2.3.3-SLE-1: identical transcription scores 1.0, passes, and retains recognizedText',
      () {
        final result = model.evaluateSpeech(audio);
        expect(result.score, closeTo(1.0, 0.000001));
        expect(result.passed, isTrue);
        expect(result.recognizedText, equals('gatos'));
      },
    );

    test(
      'SRS-3.2.3.3-SLE-1: one substitution scores 0.80 and passes exactly at threshold',
      () {
        recognizer.transcription = 'gatas';
        final result = model.evaluateSpeech(audio);
        expect(result.score, closeTo(0.8, 0.000001));
        expect(result.passed, isTrue);
      },
    );

    test(
      'SRS-3.2.3.3-SLE-1: two substitutions score 0.60 and fail below threshold',
      () {
        recognizer.transcription = 'gatxx';
        final result = model.evaluateSpeech(audio);
        expect(result.score, closeTo(0.6, 0.000001));
        expect(result.passed, isFalse);
      },
    );

    test(
      'SRS-3.2.3.3-SLE-1: completely dissimilar transcription scores 0.0 and fails',
      () {
        recognizer.transcription = 'xxxxx';
        final result = model.evaluateSpeech(audio);
        expect(result.score, closeTo(0.0, 0.000001));
        expect(result.passed, isFalse);
      },
    );

    test(
      'SRS-3.2.3.3-SLE-1: uppercase and padding whitespace normalize to score 1.0 and pass',
      () {
        recognizer.transcription = '  GATOS ';
        final result = model.evaluateSpeech(audio);
        expect(result.score, closeTo(1.0, 0.000001));
        expect(result.passed, isTrue);
      },
    );

    test(
      'SRS-3.2.3.3-SLE-1: one character deletion scores 0.80 and passes with longer length denominator',
      () {
        recognizer.transcription = 'gato';
        final result = model.evaluateSpeech(audio);
        expect(result.score, closeTo(0.8, 0.000001));
        expect(result.passed, isTrue);
      },
    );

    test(
      'SRS-3.2.3.3-SLE-1: two characters insertion scores 5/7 and fails below threshold',
      () {
        recognizer.transcription = 'gatosss';
        final result = model.evaluateSpeech(audio);
        expect(result.score, closeTo(5 / 7, 0.000001));
        expect(result.passed, isFalse);
      },
    );
  });

  group('SRS-3.2.3.3-LST-1', () {
    test(
      'SRS-3.2.3.3-LST-1: audio object is handed unchanged to the speech recognizer',
      () {
        model.evaluateSpeech(audio);
        expect(recognizer.lastAudio, same(audio));
      },
    );

    test(
      'SRS-3.2.3.3-LST-1: evaluation never calls Azure pronunciation assessor',
      () {
        model.evaluateSpeech(audio);
        expect(assessor.calls, equals(0));
      },
    );
  });

  group('SRS-3.2.3.3-SREM-1', () {
    test(
      'SRS-3.2.3.3-SREM-1: interchangeable speech recognizer produces identical score and pass result',
      () {
        final baselineResult = model.evaluateSpeech(audio);
        final secondRecognizer = _UppercaseRecognizer();
        final secondAssessor = _CountingAssessor();
        final secondModel = SpeechEvaluationModel(
          secondRecognizer,
          secondAssessor,
        );
        secondModel.loadExercise(exercise);
        final secondResult = secondModel.evaluateSpeech(audio);

        expect(baselineResult.score, closeTo(1.0, 0.000001));
        expect(baselineResult.passed, isTrue);
        expect(secondResult.score, closeTo(1.0, 0.000001));
        expect(secondResult.passed, isTrue);
      },
    );
  });

  group('SRS-3.2.3.3-VFR-1', () {
    test(
      'SRS-3.2.3.3-VFR-1: allows consecutive evaluation retries on the same model',
      () {
        recognizer.transcription = 'gatxx';
        final firstResult = model.evaluateSpeech(audio);
        expect(firstResult.score, closeTo(0.6, 0.000001));
        expect(firstResult.passed, isFalse);

        recognizer.transcription = 'gatos';
        final secondResult = model.evaluateSpeech(audio);
        expect(secondResult.score, closeTo(1.0, 0.000001));
        expect(secondResult.passed, isTrue);
      },
    );

    test(
      'SRS-3.2.3.3-VFR-1: getLastResult returns the second result after two evaluations',
      () {
        recognizer.transcription = 'gatxx';
        model.evaluateSpeech(audio);

        recognizer.transcription = 'gatos';
        final secondResult = model.evaluateSpeech(audio);

        expect(model.getLastResult(), same(secondResult));
      },
    );
  });

  group('CONTRACT-LastResult', () {
    test(
      'CONTRACT-LastResult: returns null after loadExercise and before any evaluation',
      () {
        expect(model.getLastResult(), isNull);
      },
    );

    test(
      'CONTRACT-LastResult: returns the identical PronunciationResult instance from evaluateSpeech',
      () {
        final result = model.evaluateSpeech(audio);
        expect(model.getLastResult(), same(result));
      },
    );
  });

  group('CONTRACT-ModelInit', () {
    test(
      'CONTRACT-ModelInit: evaluateSpeech throws ModelInitializationException when recognizer is not ready',
      () {
        final throwingRecognizer = _ThrowingRecognizer();
        final freshAssessor = _CountingAssessor();
        final throwingModel = SpeechEvaluationModel(
          throwingRecognizer,
          freshAssessor,
        );
        throwingModel.loadExercise(exercise);

        expect(
          () => throwingModel.evaluateSpeech(audio),
          throwsA(isA<ModelInitializationException>()),
        );
      },
    );
  });
}
