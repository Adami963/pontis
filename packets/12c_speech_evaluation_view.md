# PACKET 12C: SpeechEvaluationView + DEMO phrase set + Widget Smoke Tests

### CRITICAL REQUIREMENTS ###
You are an expert Flutter engineer operating on Fedora Linux.
Strictly adhere to the policies in AGENTS.md.
Create or rewrite EXACTLY these three files and nothing else:
1. `lib/src/view/speech_evaluation_view.dart` (rewrite the old stub in place)
2. `lib/src/data/demo/demo_pronunciation_set.dart` (new, DEMO ONLY)
3. `test/widget/speech_evaluation_view_smoke_test.dart` (new)
Do NOT modify any model, controller, contract, script, package, or other test file. Do NOT touch lib/main.dart or app_flow_shell.dart (wiring is a later packet).
You may run ONLY: `flutter analyze`, `flutter test --no-pub test/widget/speech_evaluation_view_smoke_test.dart`,
and `bash scripts/guards/guard_mvc_boundaries.sh "$PWD"`. NEVER run scripts/run_verify.sh, freeze_tests.sh or git.
The view MUST NOT call model mutators. In lib/src/view/ never write `.loadExercise(`, `.loadPhraseSet(`, `.startRecording(`, `.stopRecording(`,
`.evaluateSpeech(`, `.nextPhrase(`, `.skipPhrase(`, `.submit(`, `.reset(` on ANY receiver (no Form/FormState). All input goes through ONE private
`_dispatch(String action, [dynamic payload])` that calls `widget.getController().operation(action, payload)`.
No concrete engine names (Vosk, Whisper, Demo) in the view file. Never write a line containing "azure" followed later by "key" (any case).
Requirement IDs are DERIVED; do NOT grep the SRS for them. Each smoke test name contains exactly one `<ID>:` token.
No pumpAndSettle, no DateTime.now(, no network, no Radio widgets, no withOpacity.
### CRITICAL REQUIREMENTS ###

## Step 1: Read (read-only)
- `lib/src/view/fill_in_blank_view.dart` and `test/widget/fill_in_blank_view_smoke_test.dart` (reference pattern: `hide View`, typed injection,
  setters throw UnsupportedError, State implements ModelListener, initState dispatch before subscribe, didUpdateWidget, dispose, `if (mounted) setState`).
- `lib/src/controller/speech_evaluation_controller.dart` (actions 'load', 'startRecording', 'stopRecording', 'next', 'skip').
- `lib/src/model/pronunciation/speech_evaluation_model.dart` (getters: getStatus, isRecording, getLastResult, getLastFailure,
  getLastFailureMessage, getExercise, getCurrentIndex, getPhraseCount, getCompletedCount, isSetComplete) and `speech_session_state.dart`.
- `lib/src/data/demo/demo_fill_in_blank_set.dart` (DEMO file header style).

## Step 2: View (approved rulings SV0-SV8)
- SV0: `class SpeechEvaluationView extends StatefulWidget implements View` with
  `const SpeechEvaluationView({super.key, required SpeechEvaluationController controller, required SpeechEvaluationModel model, required List<PronunciationExercise> exercises})`;
  `SpeechEvaluationController getController()`, `SpeechEvaluationModel getModel()`, `List<PronunciationExercise> getExercises()`;
  `setController`/`setModel` throw UnsupportedError. The State implements ModelListener (subscribe in initState, re-subscribe in
  didUpdateWidget if the model changed, unsubscribe in dispose; `modelChanged` -> `if (mounted) setState(() {})`).
- SV1: in initState, if exercises is non-empty AND model.getStatus() == SpeechSessionStatus.idle, `_dispatch('load', widget.getExercises())`
  BEFORE subscribing. If exercises is empty: render only Text('No phrases available.', key: Key('spe_empty')) and dispatch nothing.
- SV2: Scaffold(appBar title 'Pronunciation'), body scrollable (ListView or SingleChildScrollView) with padding.
  Keys: 'spe_counter' Text 'Phrase ${index + 1} of ${count}'; 'spe_prompt' Text(phrase); 'btn_reference_audio'; 'btn_mic'; 'spe_status';
  result card; 'btn_next'; 'btn_skip'; failure banner; 'spe_set_complete'.
- SV3: btn_mic (ElevatedButton.icon): idle -> icon Icons.mic, label 'Record', onPressed `_dispatch('startRecording')`;
  recording -> icon Icons.stop, label 'Stop', onPressed `_dispatch('stopRecording')`, plus Text('Recording…', key: Key('spe_status'));
  evaluating -> onPressed null, label 'Checking…', plus Text('Checking…', key: Key('spe_status')).
- SV4: when getLastResult() != null: Icon(Icons.check_circle, color: Colors.green, key: Key('spe_result_pass')) if passed else
  Icon(Icons.cancel, color: Colors.red, key: Key('spe_result_fail')); Text key 'spe_feedback' = 'Great pronunciation!' if passed else
  'Not quite — try again'; Text key 'spe_score' = 'Score: ${(score * 100).round()}%'; Text key 'spe_heard' = 'We heard: ${recognizedText}'.
- SV5: btn_next ('Next phrase') onPressed `_dispatch('next')` enabled only if status idle AND getLastResult()?.passed == true (else null).
  btn_skip ('Skip') onPressed `_dispatch('skip')` enabled only if status idle AND !isSetComplete().
- SV6: when getLastFailure() != null: a banner Container/Card key 'spe_failure' with Text 'Microphone unavailable or permission denied.'
  (microphone) or 'Speech engine failed to load.' (recognizer), a second Text with getLastFailureMessage(), and
  TextButton key 'btn_failure_retry' ('Retry') -> `_dispatch('startRecording')` (enabled when status idle).
- SV7: btn_reference_audio: IconButton(icon: Icon(Icons.volume_up), onPressed: null, tooltip: 'Audio not available yet').
- SV8: when isSetComplete(): Text('Set complete!', key: Key('spe_set_complete')) and a Text '${completed} of ${count} phrases done';
  hide spe_counter, spe_prompt, btn_mic, btn_skip, btn_next.
- Disabled buttons instead of try/catch. No other `operation(` call anywhere in the file.

## Step 3: DEMO set (SV9)
`lib/src/data/demo/demo_pronunciation_set.dart`: header comment "DEMO ONLY: pronunciation phrase set for class c-es-3 (ruling SV9) ...
phrases contain no punctuation; reference audio deferred (PR6). Never used by model or controller tests.";
`const String demoPronunciationClassId = 'c-es-3';`
`List<PronunciationExercise> demoPronunciationSet() => _demoSet;` with a const list of exactly 4:
'hola', 'buenos días', 'gracias', 'por favor' (each `referenceAudioUrl: ''`).

## Step 4: Smoke tests (SV10, 11 runtime tests)
Test-local helpers (do not import other tests): FakeCapture implements AudioCapture (async start/stop, `Object? startError`, returns an Object
from stop); FakeTranscriber implements SpeechTranscriber (mutable `String transcription`, `Object? error`); a recognizer stub implementing
SpeechRecognizer; `SpySpeechController extends SpeechEvaluationController` recording action names then calling super.
Model: `SpeechEvaluationModel(recognizer, AzurePronunciationAssessor('https://assessor.invalid'), capture: capture, transcriber: transcriber)`.
Exercises: two phrases 'hola' and 'gracias' (referenceAudioUrl ''). Pump `MaterialApp(home: SpeechEvaluationView(...))`.
After every tap use `await tester.pump();` repeated up to 3 times (never pumpAndSettle).
| ID | Count | Test |
|---|---|---|
| SRS-3.2.3.2-SR-1 | 1 | first render: spy.actions == ['load']; 'Phrase 1 of 2', 'hola', 'Record' shown |
| SRS-3.2.3.3-TPRA-1 | 1 | btn_reference_audio IconButton has onPressed null and tooltip 'Audio not available yet' |
| SRS-3.2.3.3-ODARC-1 | 1 | tap btn_mic -> actions end with 'startRecording', 'Stop' and spe_status 'Recording…' shown; tap btn_mic -> 'stopRecording', a result card appears |
| SRS-3.2.3.3-VFR-1 | 2 | (a) transcription 'hola': spe_result_pass, 'Great pronunciation!', 'Score: 100%', 'We heard: hola', btn_next enabled; (b) transcription 'xxxx': spe_result_fail, 'Not quite — try again', btn_next disabled, btn_mic enabled with 'Record' |
| SRS-3.2.3.3-VFR-2 | 1 | fail, then retry with 'hola' passes, tap btn_next -> 'Phrase 2 of 2', 'gracias' shown, no result card |
| SRS-3.2.6.3-HCR-3 | 1 | tap btn_skip twice -> spe_set_complete shown, '2 of 2 phrases done', btn_mic absent |
| SRS-3.2.3.3-PMFF-1 | 2 | (a) capture.startError = AudioHardwareException('denied') -> spe_failure with 'Microphone unavailable or permission denied.' and 'denied'; (b) transcriber.error = ModelInitializationException('Engine','not ready') after record/stop -> 'Speech engine failed to load.' and 'not ready' |
| SRS-3.2.3.3-PMFF-2 | 1 | after (a)-style failure, set startError = null, tap btn_failure_retry -> last action 'startRecording', spe_failure gone, 'Stop' shown |
| CONTRACT-SV1 | 1 | empty exercises -> spe_empty shown, spy.actions empty |

## Step 5: Verification
```bash
flutter analyze
flutter test --no-pub test/widget/speech_evaluation_view_smoke_test.dart
bash scripts/guards/guard_mvc_boundaries.sh "$PWD"
```
Analyze clean; 11 tests pass; guard passes.

### CRITICAL REQUIREMENTS ###
Do NOT run run_verify.sh, freeze_tests.sh or git. Do NOT modify model, controller, contract, main.dart, app_flow_shell.dart, scripts or other tests.
Report: "VIEW COMPLETE: SpeechEvaluationView + DEMO c-es-3 set + 11 smoke tests passing, MVC guard passed. Awaiting human review."
### CRITICAL REQUIREMENTS ###
