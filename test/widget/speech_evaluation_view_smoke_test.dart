import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/speech_evaluation_controller.dart';
import 'package:pontis/src/model/pronunciation/audio_capture.dart';
import 'package:pontis/src/model/pronunciation/azure_pronunciation_assessor.dart';
import 'package:pontis/src/model/pronunciation/speech_evaluation_model.dart';
import 'package:pontis/src/model/pronunciation/speech_recognizer.dart';
import 'package:pontis/src/model/pronunciation/speech_transcriber.dart';
import 'package:pontis/src/view/speech_evaluation_view.dart';

class FakeCapture implements AudioCapture {
  Object? startError;

  @override
  Future<void> start() async {
    if (startError != null) {
      throw startError!;
    }
  }

  @override
  Future<Object> stop() async => Object();
}

class FakeTranscriber implements SpeechTranscriber {
  String transcription = '';
  Object? error;

  @override
  Future<String> transcribeAsync(Object audio) async {
    if (error != null) {
      throw error!;
    }
    return transcription;
  }
}

class _StubSpeechRecognizer implements SpeechRecognizer {
  @override
  String transcribe(Object audio) => '';
}

class SpySpeechController extends SpeechEvaluationController {
  final List<String> actions = <String>[];

  @override
  void operation(String action, [dynamic parameter]) {
    actions.add(action);
    super.operation(action, parameter);
  }
}

const List<PronunciationExercise> _exercises = <PronunciationExercise>[
  PronunciationExercise(phrase: 'hola', referenceAudioUrl: ''),
  PronunciationExercise(phrase: 'gracias', referenceAudioUrl: ''),
];

typedef _Harness = ({
  SpeechEvaluationModel model,
  SpySpeechController controller,
  FakeCapture capture,
  FakeTranscriber transcriber,
});

Future<_Harness> _pumpView(
  WidgetTester tester, {
  List<PronunciationExercise> exercises = _exercises,
}) async {
  final FakeCapture capture = FakeCapture();
  final FakeTranscriber transcriber = FakeTranscriber();
  final SpeechEvaluationModel model = SpeechEvaluationModel(
    _StubSpeechRecognizer(),
    AzurePronunciationAssessor('https://assessor.invalid'),
    capture: capture,
    transcriber: transcriber,
  );
  final SpySpeechController spy = SpySpeechController()..setModel(model);

  await tester.pumpWidget(
    MaterialApp(
      home: SpeechEvaluationView(
        controller: spy,
        model: model,
        exercises: exercises,
      ),
    ),
  );
  await tester.pump();

  return (
    model: model,
    controller: spy,
    capture: capture,
    transcriber: transcriber,
  );
}

Future<void> _tapKey(WidgetTester tester, String keyName) async {
  final Finder finder = find.byKey(Key(keyName));
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pump();
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets(
    'SRS-3.2.3.2-SR-1: first render dispatches load and shows counter, prompt and Record button',
    (WidgetTester tester) async {
      final _Harness harness = await _pumpView(tester);

      expect(harness.controller.actions, <String>['load']);
      expect(find.text('Phrase 1 of 2'), findsOneWidget);
      expect(find.text('hola'), findsOneWidget);
      expect(find.text('Record'), findsOneWidget);
    },
  );

  testWidgets(
    'SRS-3.2.3.3-TPRA-1: reference audio button is disabled with Audio not available yet tooltip',
    (WidgetTester tester) async {
      await _pumpView(tester);

      final IconButton audioButton = tester.widget<IconButton>(
        find.byKey(const Key('btn_reference_audio')),
      );
      expect(audioButton.onPressed, isNull);
      expect(audioButton.tooltip, 'Audio not available yet');
    },
  );

  testWidgets(
    'SRS-3.2.3.3-ODARC-1: tapping mic starts recording then stopping evaluates and shows a result card',
    (WidgetTester tester) async {
      final _Harness harness = await _pumpView(tester);
      harness.transcriber.transcription = 'hola';

      await _tapKey(tester, 'btn_mic');
      expect(harness.controller.actions.last, 'startRecording');
      expect(find.text('Stop'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('spe_status'))).data,
        'Recording…',
      );

      await _tapKey(tester, 'btn_mic');
      expect(harness.controller.actions.last, 'stopRecording');
      expect(find.byKey(const Key('spe_feedback')), findsOneWidget);
    },
  );

  testWidgets(
    'SRS-3.2.3.3-VFR-1: passing transcription shows pass icon, feedback, score, heard text and enables next',
    (WidgetTester tester) async {
      final _Harness harness = await _pumpView(tester);
      harness.transcriber.transcription = 'hola';

      await _tapKey(tester, 'btn_mic');
      await _tapKey(tester, 'btn_mic');

      expect(find.byKey(const Key('spe_result_pass')), findsOneWidget);
      expect(find.text('Great pronunciation!'), findsOneWidget);
      expect(find.text('Score: 100%'), findsOneWidget);
      expect(find.text('We heard: hola'), findsOneWidget);
      expect(
        tester
            .widget<ElevatedButton>(find.byKey(const Key('btn_next')))
            .onPressed,
        isNotNull,
      );
    },
  );

  testWidgets(
    'SRS-3.2.3.3-VFR-1: failing transcription shows fail icon, retry message, keeps next disabled and mic enabled',
    (WidgetTester tester) async {
      final _Harness harness = await _pumpView(tester);
      harness.transcriber.transcription = 'xxxx';

      await _tapKey(tester, 'btn_mic');
      await _tapKey(tester, 'btn_mic');

      expect(find.byKey(const Key('spe_result_fail')), findsOneWidget);
      expect(find.text('Not quite — try again'), findsOneWidget);
      expect(
        tester
            .widget<ElevatedButton>(find.byKey(const Key('btn_next')))
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<ElevatedButton>(find.byKey(const Key('btn_mic')))
            .onPressed,
        isNotNull,
      );
      expect(find.text('Record'), findsOneWidget);
    },
  );

  testWidgets(
    'SRS-3.2.3.3-VFR-2: retry after failure passes and Next phrase advances to phrase 2 with no result card',
    (WidgetTester tester) async {
      final _Harness harness = await _pumpView(tester);
      harness.transcriber.transcription = 'xxxx';

      await _tapKey(tester, 'btn_mic');
      await _tapKey(tester, 'btn_mic');
      expect(find.byKey(const Key('spe_result_fail')), findsOneWidget);

      harness.transcriber.transcription = 'hola';
      await _tapKey(tester, 'btn_mic');
      await _tapKey(tester, 'btn_mic');
      expect(find.byKey(const Key('spe_result_pass')), findsOneWidget);

      await _tapKey(tester, 'btn_next');
      expect(find.text('Phrase 2 of 2'), findsOneWidget);
      expect(find.text('gracias'), findsOneWidget);
      expect(find.byKey(const Key('spe_feedback')), findsNothing);
    },
  );

  testWidgets(
    'SRS-3.2.6.3-HCR-3: skipping both phrases shows set complete summary and hides mic button',
    (WidgetTester tester) async {
      await _pumpView(tester);

      await _tapKey(tester, 'btn_skip');
      await _tapKey(tester, 'btn_skip');

      expect(find.byKey(const Key('spe_set_complete')), findsOneWidget);
      expect(find.text('2 of 2 phrases done'), findsOneWidget);
      expect(find.byKey(const Key('btn_mic')), findsNothing);
    },
  );

  testWidgets(
    'SRS-3.2.3.3-PMFF-1: microphone hardware failure shows microphone banner and error message',
    (WidgetTester tester) async {
      final _Harness harness = await _pumpView(tester);
      harness.capture.startError = const AudioHardwareException('denied');

      await _tapKey(tester, 'btn_mic');

      expect(find.byKey(const Key('spe_failure')), findsOneWidget);
      expect(
        find.text('Microphone unavailable or permission denied.'),
        findsOneWidget,
      );
      expect(find.text('denied'), findsOneWidget);
    },
  );

  testWidgets(
    'SRS-3.2.3.3-PMFF-1: recognizer initialization failure shows engine failure banner and error message',
    (WidgetTester tester) async {
      final _Harness harness = await _pumpView(tester);
      harness.transcriber.error =
          const ModelInitializationException('Engine', 'not ready');

      await _tapKey(tester, 'btn_mic');
      await _tapKey(tester, 'btn_mic');

      expect(find.byKey(const Key('spe_failure')), findsOneWidget);
      expect(find.text('Speech engine failed to load.'), findsOneWidget);
      expect(find.text('not ready'), findsOneWidget);
    },
  );

  testWidgets(
    'SRS-3.2.3.3-PMFF-2: tapping Retry after microphone failure restarts recording and clears failure banner',
    (WidgetTester tester) async {
      final _Harness harness = await _pumpView(tester);
      harness.capture.startError = const AudioHardwareException('denied');

      await _tapKey(tester, 'btn_mic');
      expect(find.byKey(const Key('spe_failure')), findsOneWidget);

      harness.capture.startError = null;
      await _tapKey(tester, 'btn_failure_retry');

      expect(harness.controller.actions.last, 'startRecording');
      expect(find.byKey(const Key('spe_failure')), findsNothing);
      expect(find.text('Stop'), findsOneWidget);
    },
  );

  testWidgets(
    'CONTRACT-SV1: empty exercise list shows empty message and dispatches nothing',
    (WidgetTester tester) async {
      final _Harness harness = await _pumpView(
        tester,
        exercises: const <PronunciationExercise>[],
      );

      expect(find.byKey(const Key('spe_empty')), findsOneWidget);
      expect(find.text('No phrases available.'), findsOneWidget);
      expect(harness.controller.actions, isEmpty);
    },
  );
}
