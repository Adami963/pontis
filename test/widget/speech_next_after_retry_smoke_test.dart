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

class _FakeCapture implements AudioCapture {
  @override
  Future<void> start() async {}

  @override
  Future<Object> stop() async => Object();
}

class _FakeTranscriber implements SpeechTranscriber {
  String transcription = '';

  @override
  Future<String> transcribeAsync(Object audio) async => transcription;
}

class _StubSpeechRecognizer implements SpeechRecognizer {
  @override
  String transcribe(Object audio) => '';
}

const List<PronunciationExercise> _exercises = <PronunciationExercise>[
  PronunciationExercise(phrase: 'hola', referenceAudioUrl: ''),
  PronunciationExercise(phrase: 'gracias', referenceAudioUrl: ''),
];

typedef _Harness = ({
  SpeechEvaluationModel model,
  _FakeTranscriber transcriber,
});

Future<_Harness> _pumpView(WidgetTester tester) async {
  final _FakeCapture capture = _FakeCapture();
  final _FakeTranscriber transcriber = _FakeTranscriber();
  final SpeechEvaluationModel model = SpeechEvaluationModel(
    _StubSpeechRecognizer(),
    AzurePronunciationAssessor('https://assessor.invalid'),
    capture: capture,
    transcriber: transcriber,
  );
  final SpeechEvaluationController controller = SpeechEvaluationController()
    ..setModel(model);

  await tester.pumpWidget(
    MaterialApp(
      home: SpeechEvaluationView(
        controller: controller,
        model: model,
        exercises: _exercises,
      ),
    ),
  );
  await tester.pump();

  return (model: model, transcriber: transcriber);
}

Future<void> _tapKey(WidgetTester tester, String keyName) async {
  final Finder finder = find.byKey(Key(keyName));
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pump();
}

Future<void> _pumpUntilIdleWithResult(
  WidgetTester tester,
  String resultKey,
) async {
  final Finder resultFinder = find.byKey(Key(resultKey));
  final Finder recordLabelFinder = find.descendant(
    of: find.byKey(const Key('btn_mic')),
    matching: find.text('Record'),
  );
  for (int i = 0; i < 10; i++) {
    if (resultFinder.evaluate().isNotEmpty &&
        recordLabelFinder.evaluate().isNotEmpty) {
      return;
    }
    await tester.pump();
  }
}

Future<void> _performAttempt(
  WidgetTester tester,
  _FakeTranscriber transcriber, {
  required String transcription,
  required String expectedResultKey,
}) async {
  transcriber.transcription = transcription;
  await _tapKey(tester, 'btn_mic');
  await _tapKey(tester, 'btn_mic');
  await _pumpUntilIdleWithResult(tester, expectedResultKey);
}

bool _isNextEnabled(WidgetTester tester) {
  final ElevatedButton nextButton = tester.widget<ElevatedButton>(
    find.byKey(const Key('btn_next')),
  );
  return nextButton.onPressed != null;
}

void main() {
  group('Speech Next after retry', () {
    testWidgets(
      'CONTRACT-P7-J1: Next stays enabled after a pass followed by a failed retry',
      (WidgetTester tester) async {
        final _Harness harness = await _pumpView(tester);

        await _performAttempt(
          tester,
          harness.transcriber,
          transcription: 'hola',
          expectedResultKey: 'spe_result_pass',
        );
        expect(find.byKey(const Key('spe_result_pass')), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const Key('btn_mic')),
            matching: find.text('Record'),
          ),
          findsOneWidget,
        );
        expect(_isNextEnabled(tester), isTrue);

        await _performAttempt(
          tester,
          harness.transcriber,
          transcription: 'xxxx',
          expectedResultKey: 'spe_result_fail',
        );
        expect(find.byKey(const Key('spe_result_fail')), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const Key('btn_mic')),
            matching: find.text('Record'),
          ),
          findsOneWidget,
        );
        expect(harness.model.getCompletedCount(), 1);
        expect(harness.model.getCurrentIndex(), 0);
        expect(_isNextEnabled(tester), isTrue);

        await _tapKey(tester, 'btn_next');
        await tester.pump();
        expect(harness.model.getCurrentIndex(), 1);
      },
    );

    testWidgets(
      'CONTRACT-P7-J2: Next stays disabled after a failed first attempt',
      (WidgetTester tester) async {
        final _Harness harness = await _pumpView(tester);

        await _performAttempt(
          tester,
          harness.transcriber,
          transcription: 'xxxx',
          expectedResultKey: 'spe_result_fail',
        );
        expect(find.byKey(const Key('spe_result_fail')), findsOneWidget);
        expect(_isNextEnabled(tester), isFalse);
        expect(harness.model.getCompletedCount(), 0);
      },
    );
  });
}
