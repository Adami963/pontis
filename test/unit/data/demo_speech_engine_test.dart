import 'package:flutter_test/flutter_test.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/data/demo/demo_pronunciation_set.dart';
import 'package:pontis/src/data/demo/demo_speech_engine.dart';
import 'package:pontis/src/model/pronunciation/azure_pronunciation_assessor.dart';
import 'package:pontis/src/model/pronunciation/speech_evaluation_model.dart';

void main() {
  group('CONTRACT-PR7', () {
    test(
      'CONTRACT-PR7: transcribeAsync returns half phrase first then full phrase on second call',
      () async {
        final DemoSpeechEngine engine = DemoSpeechEngine(
          currentPhrase: () => 'hola',
          latency: Duration.zero,
        );

        expect(await engine.transcribeAsync(Object()), 'ho');
        expect(await engine.transcribeAsync(Object()), 'hola');
      },
    );

    test(
      'CONTRACT-PR7: synchronous transcribe shares per-phrase attempt counters independently per phrase',
      () {
        String activePhrase = 'hola';
        final DemoSpeechEngine engine = DemoSpeechEngine(
          currentPhrase: () => activePhrase,
          latency: Duration.zero,
        );

        expect(engine.transcribe(Object()), 'ho');
        expect(engine.transcribe(Object()), 'hola');

        activePhrase = 'gracias';
        expect(engine.transcribe(Object()), 'gra');
      },
    );

    test(
      'CONTRACT-PR7: end-to-end with SpeechEvaluationModel fails first attempt and passes second',
      () async {
        late final SpeechEvaluationModel speechModel;
        String currentPhrase() => speechModel.getExercise()?.phrase ?? '';
        final DemoSpeechEngine engine = DemoSpeechEngine(
          currentPhrase: currentPhrase,
          latency: Duration.zero,
        );
        speechModel = SpeechEvaluationModel(
          engine,
          AzurePronunciationAssessor('https://assessor.invalid'),
          capture: DemoAudioCapture(currentPhrase: currentPhrase),
          transcriber: engine,
        );
        speechModel.loadPhraseSet(demoPronunciationSet());

        await speechModel.startRecording();
        await speechModel.stopRecording();
        expect(speechModel.getLastResult()?.passed, isFalse);

        await speechModel.startRecording();
        await speechModel.stopRecording();
        expect(speechModel.getLastResult()?.passed, isTrue);
      },
    );
  });

  group('CONTRACT-PR7b', () {
    test(
      'CONTRACT-PR7b: DemoAudioCapture denies only the first start for the configured phrase',
      () async {
        String activePhrase = 'hola';
        final DemoAudioCapture capture = DemoAudioCapture(
          currentPhrase: () => activePhrase,
          denyFirstStartForPhrase: 'por favor',
        );

        await expectLater(capture.start(), completes);

        activePhrase = 'por favor';
        await expectLater(
          capture.start(),
          throwsA(
            isA<AudioHardwareException>().having(
              (AudioHardwareException e) => e.message,
              'message',
              'Microphone permission denied (DEMO)',
            ),
          ),
        );

        await expectLater(capture.start(), completes);
      },
    );
  });
}
