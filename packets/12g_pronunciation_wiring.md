# PACKET 12G: Pronunciation Wiring (progress bridge, DEMO speech engine, shell nav, main.dart) + Tests

### CRITICAL REQUIREMENTS ###
You are an expert Flutter/Dart engineer operating on Fedora Linux.
Strictly adhere to the policies in AGENTS.md.
CREATE exactly these files:
1. `lib/src/controller/pronunciation_progress_bridge.dart`
2. `lib/src/data/demo/demo_speech_engine.dart` (DEMO ONLY)
3. `test/unit/controller/pronunciation_progress_bridge_test.dart`
4. `test/unit/data/demo_speech_engine_test.dart`
5. `test/widget/app_flow_shell_pronunciation_smoke_test.dart`
EDIT exactly these files:
6. `lib/src/view/app_flow_shell.dart`
7. `lib/main.dart`
Do NOT modify any other file (no model, other controller, other view, contract, script, package, or existing test).
You may run ONLY: `flutter analyze`; `flutter test --no-pub <each of the 3 new test files>`;
`flutter test --no-pub test/widget/` (to prove existing shell/widget tests still pass unchanged);
`bash scripts/guards/guard_mvc_boundaries.sh "$PWD"`. NEVER run scripts/run_verify.sh, freeze_tests.sh or git.
The bridge is pure Dart (no package:flutter, no dart:ui) and calls ONLY getters on the speech model.
Concrete engine names (Demo*, Vosk, Whisper) may appear ONLY in lib/src/data/demo/, lib/main.dart and the demo engine test.
Never write a line containing "azure" followed later on the same line by "key" (any case).
Requirement IDs are DERIVED; do NOT grep the SRS for them. Each test name contains exactly one `<ID>:` token.
No pumpAndSettle, no DateTime.now(, no network. In tests use Duration.zero latency (no real timers).
### CRITICAL REQUIREMENTS ###

## Step 1: Read (read-only)
- `lib/src/controller/fill_in_blank_progress_bridge.dart` and `test/unit/controller/fill_in_blank_progress_bridge_test.dart` (bridge + test pattern; reuse its progress setup).
- `lib/src/view/app_flow_shell.dart`, `test/widget/app_flow_shell_fill_in_blank_smoke_test.dart` (nav button + shell test pattern).
- `lib/main.dart` (existing DEMO wiring), `lib/src/data/demo/demo_pronunciation_set.dart`.
- `lib/src/model/pronunciation/{speech_evaluation_model,audio_capture,speech_transcriber,speech_recognizer,azure_pronunciation_assessor}.dart`,
  `lib/src/view/speech_evaluation_view.dart`, `lib/src/controller/speech_evaluation_controller.dart`.

## Step 2: PronunciationProgressBridge (rulings WR1, WR2)
`class PronunciationProgressBridge implements ModelListener` with constructor
`PronunciationProgressBridge({required SpeechEvaluationModel speechModel, required UserProgressController progressController, required UserProgressModel progressModel, required String classId})`.
- Subscribes to speechModel in the constructor; initial `_prevCount = speechModel.getCompletedCount()`, `_lastPhrase = speechModel.getExercise()?.phrase`.
- `modelChanged(event)`: if disposed return. `count = speechModel.getCompletedCount()`. If `count > _prevCount`: the completed phrase is
  `_lastPhrase` when `event.message == 'skipPhrase'`, otherwise `speechModel.getExercise()?.phrase`. If non-null and `_completedPhrases.add(phrase)` grew
  AND `progressModel.getUserProgress() != null`: `progressController.operation('recordClass', (classId: _classId, completedItems: _completedPhrases.length))`.
  (When progress is not loaded the phrase is still added: counted, dispatched with the next growth.)
  Always finish with `_prevCount = count; _lastPhrase = speechModel.getExercise()?.phrase;`.
- `_completedPhrases` is a `Set<String>` that survives reloads of the phrase set (union by phrase text; the contract has no exercise id).
- `dispose()`: idempotent, removes the listener.
- Dartdoc cites SRS-3.2.6.3-HCR-3, WR1, WR2.

## Step 3: DEMO speech engine (ruling WR3)
File header: "DEMO ONLY: scripted speech engine and microphone for the Linux demo (rulings PR7, PR7b, WR3). Not a real recognizer; never used by model or controller tests."
- `class DemoSpeechEngine implements SpeechRecognizer, SpeechTranscriber`:
  `DemoSpeechEngine({required String Function() currentPhrase, Duration latency = Duration.zero})`.
  Keeps `Map<String, int>` attempts per phrase. `transcribe(Object audio)`: n = ++attempts[phrase]; odd n -> `phrase.substring(0, phrase.length ~/ 2)`; even n -> phrase.
  `transcribeAsync(audio)`: `if (latency > Duration.zero) await Future<void>.delayed(latency);` then `return transcribe(audio);`.
- `class DemoAudioCapture implements AudioCapture`:
  `DemoAudioCapture({required String Function() currentPhrase, String? denyFirstStartForPhrase})`.
  `start()`: if `currentPhrase() == denyFirstStartForPhrase` and not yet denied -> mark denied, throw `AudioHardwareException('Microphone permission denied (DEMO)')`.
  `stop()`: returns a const private `_DemoAudio()` object.

## Step 4: Shell (ruling WR4)
Add optional `final SpeechEvaluationView? pronunciationView;` (constructor `this.pronunciationView`), documented like fillInBlankView.
When non-null, add an ElevatedButton/TextButton with `key: Key('nav_pronunciation')` and label 'Pronunciation' in the same Wrap as the existing
nav buttons, pushing `MaterialPageRoute(builder: (_) => widget.pronunciationView!)` exactly like the fill-in-the-blank button.
The shell must still return the flashcard view directly when no optional navigation/progress is wired (existing behaviour); extend that
"none wired" condition to include pronunciationView. Do not change existing keys, labels or behaviour.

## Step 5: main.dart (ruling WR5)
After the fill-in-the-blank block add a `// DEMO ONLY: pronunciation set c-es-3 (Phase 6 Component 3, WR5).` block:
```dart
late final SpeechEvaluationModel speechModel;
String currentPhrase() => speechModel.getExercise()?.phrase ?? '';
final DemoSpeechEngine demoSpeechEngine = DemoSpeechEngine(
  currentPhrase: currentPhrase,
  latency: const Duration(milliseconds: 400),
);
speechModel = SpeechEvaluationModel(
  demoSpeechEngine,
  AzurePronunciationAssessor('https://assessor.invalid'), // never called (PR1)
  capture: DemoAudioCapture(
    currentPhrase: currentPhrase,
    denyFirstStartForPhrase: demoPronunciationSet()[3].phrase,
  ),
  transcriber: demoSpeechEngine,
);
final SpeechEvaluationController speechController = SpeechEvaluationController()..setModel(speechModel);
final SpeechEvaluationView speechView = SpeechEvaluationView(
  controller: speechController,
  model: speechModel,
  exercises: demoPronunciationSet(),
);
speechController.setView(speechView);
PronunciationProgressBridge(
  speechModel: speechModel,
  progressController: progressController,
  progressModel: progressModel,
  classId: demoPronunciationClassId,
);
```
Pass `pronunciationView: speechView` to AppFlowShell. Add the needed imports. Update the main() doc comment to mention Component 3.

## Step 6: Tests (ruling WR6, 15 runtime tests)
Bridge test (`test/unit/controller/pronunciation_progress_bridge_test.dart`), reuse the fill-in-blank bridge test's progress setup (spy/real progress
controller and a loaded UserProgressModel); speech model = real SpeechEvaluationModel with test-local fake capture + fake transcriber (mutable transcript);
phrases 'hola', 'gracias', 'adios', 'si' unless stated; class id 'c-es-3':
| ID | Count | Test |
|---|---|---|
| SRS-3.2.6.3-HCR-3 | 5 | (a) pass phrase 1 -> one 'recordClass' with classId 'c-es-3', completedItems 1; (b) skip phrase 1 -> one dispatch completedItems 1; (c) a failed attempt -> no dispatch; (d) pass then skip the same phrase -> exactly one dispatch; (e) pass/skip all 4 -> last dispatch completedItems 4 and 4 dispatches total |
| CONTRACT-WR2 | 2 | (a) pass 'hola', reload the set (loadPhraseSet), pass 'hola' again -> no new dispatch; then pass 'gracias' -> dispatch completedItems 2; (b) progress NOT loaded: pass 'hola' -> no dispatch; load progress; pass 'gracias' -> dispatch completedItems 2 |
| CONTRACT-WR1 | 1 | dispose() twice does not throw; after dispose a pass produces no dispatch |
Demo engine test (`test/unit/data/demo_speech_engine_test.dart`), latency Duration.zero:
| ID | Count | Test |
|---|---|---|
| CONTRACT-PR7 | 3 | (a) phrase 'hola': transcribeAsync -> 'ho', then -> 'hola'; (b) sync transcribe shares the per-phrase counters: 'hola' twice ('ho','hola'), then 'gracias' first -> 'gra'; (c) end-to-end with a real SpeechEvaluationModel (late model + callback, DemoAudioCapture without deny) loaded with demoPronunciationSet(): first record/stop fails, second passes |
| CONTRACT-PR7b | 1 | DemoAudioCapture(deny 'por favor'): start() for 'hola' never throws; first start() for 'por favor' throws AudioHardwareException with message 'Microphone permission denied (DEMO)'; second start() succeeds |
Shell test (`test/widget/app_flow_shell_pronunciation_smoke_test.dart`), follow app_flow_shell_fill_in_blank_smoke_test.dart to reach the post-onboarding screen:
| ID | Count | Test |
|---|---|---|
| CONTRACT-PR11 | 3 | (a) without progress wiring, pronunciationView given -> 'Pronunciation' (nav_pronunciation) shown; (b) tapping it opens the pronunciation screen ('Pronunciation' app bar + spe_prompt) and back returns; (c) with progress wiring + fillInBlankView + pronunciationView -> nav_progress, nav_fill_in_blank and nav_pronunciation all shown |

## Step 7: Verification
```bash
flutter analyze
flutter test --no-pub test/unit/controller/pronunciation_progress_bridge_test.dart test/unit/data/demo_speech_engine_test.dart test/widget/app_flow_shell_pronunciation_smoke_test.dart
flutter test --no-pub test/widget/
bash scripts/guards/guard_mvc_boundaries.sh "$PWD"
```
Analyze clean; 15 new tests pass; all existing widget tests pass; guard passes.

### CRITICAL REQUIREMENTS ###
Do NOT run run_verify.sh, freeze_tests.sh or git. Do NOT modify files outside the 7 listed.
Report: "WIRING COMPLETE: PronunciationProgressBridge + DEMO speech engine + shell nav_pronunciation + main.dart; 15 new tests passing; existing widget tests passing; MVC guard passed. Awaiting human review."
### CRITICAL REQUIREMENTS ###
