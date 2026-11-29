# PACKET 12M-GREEN: SpeechEvaluationModel Implementation

### CRITICAL REQUIREMENTS ###
You are an expert Dart software engineer operating on Fedora Linux in a STRICT GREEN SESSION.
Strictly adhere to the policies in AGENTS.md.
Edit ONLY these two files:
- `lib/src/model/pronunciation/speech_evaluation_model.dart`
- `lib/src/model/pronunciation/speech_transcriber.dart`
You are STRICTLY FORBIDDEN from creating, editing or deleting anything under test/, scripts/, packages/ or any other lib/ file.
Do NOT change any public signature in either file (constructor, method names, parameter lists, return types, enum/interface declarations).
Private fields/helpers may be added, changed or removed.
Pure Dart only: no package:flutter, no dart:ui, no dart:io. No concrete engine names (Vosk, Whisper, Demo) in either file.
Never write a line containing "azure" followed later on the same line by "key" (any case).
Requirement IDs are DERIVED and not in the SRS; do NOT grep the SRS for them.
Do NOT run git or scripts/freeze_tests.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: Read (read-only)
- Frozen suites (must all pass, never edit):
  `test/unit/model/pronunciation/speech_evaluation_session_test.dart` (51, PM1-PM11),
  `test/unit/model/pronunciation/similarity_scoring_test.dart` (15),
  `test/unit/controller/speech_evaluation_controller_test.dart` (19; its fake EXTENDS the model and overrides 7 mutators).
- `packages/mvc_framework/lib/src/abstract_model.dart` (`notifyChanged(ModelEvent)` is synchronous), `model_event.dart`.

## Step 2: Implement speech_transcriber.dart (PM11)
`SyncRecognizerTranscriber.transcribeAsync(audio)` returns `Future<String>.sync(() => _recognizer.transcribe(audio))`.

## Step 3: Implement speech_evaluation_model.dart (approved rulings PM1-PM10)
Suggested private state: `List<PronunciationExercise> _phrases` (copy), `int _index`, `Set<int> _completed`,
`SpeechSessionStatus _status = idle`, `SpeechFailure? _failure`, `String? _failureMessage`, `PronunciationResult? _lastResult`.
One private `_notify(String message)` that calls `notifyChanged(ModelEvent(source: this, message: message))`.

1. PM5 shared scorer (private, used by BOTH evaluateSpeech and the recording path):
   normalize = lowercase; remove the characters ¡ ! ¿ ? . , ; : " ' « » ; replace runs of whitespace with one space; trim. Accented letters kept.
   score = (maxLen - levenshtein(normActual, normTarget)) / maxLen; passed = score >= 0.80;
   PronunciationResult(score, recognizedText: RAW transcript, feedback: passed ? 'Pass' : 'Fail', passed).
   Keep the existing `_levenshteinDistance`.
2. PM6/PM9 loading: `loadPhraseSet(phrases)`: StateError if status != idle (check first); ArgumentError if empty or any phrase empty after
   normalization; store an unmodifiable COPY; index 0; clear completed, lastResult, failure, message; `_notify('loadPhraseSet')`.
   `loadExercise(e)`: identical rules for a one-element set but `_notify('loadExercise')`. Nothing loaded => getters return PM9 defaults.
3. PM3 synchronous preconditions: `startRecording()` and `stopRecording()` are NOT `async`. They check preconditions and throw StateError
   synchronously, then return a private `async` helper's Future.
   - startRecording: StateError if nothing loaded, set complete, status != idle, or no capture injected.
     Then synchronously: status = recording, lastResult = null, failure = message = null, `_notify('startRecording')`; return helper that
     awaits `capture.start()`. On AudioHardwareException: status = idle, failure = microphone, message = e.message, `_notify('recordingFailed')`,
     complete normally.
   - stopRecording: StateError if status != recording. Then synchronously: status = evaluating, `_notify('stopRecording')`; helper awaits
     `capture.stop()` (AudioHardwareException -> microphone failure as above), then `_transcriber.transcribeAsync(audio)`
     (ModelInitializationException -> status idle, failure recognizer, message e.message, `_notify('recordingFailed')`), then scores against the
     phrase at the index captured when stop was called, sets lastResult, adds that index to completed if passed, status = idle,
     `_notify('evaluateSpeech')`.
   - Any OTHER exception inside a helper: status = idle, no event, rethrow.
4. PM7/PM8 navigation:
   - nextPhrase: StateError if nothing loaded, status != idle, set complete, or current index not in completed (not passed).
     index++; lastResult = null; failure = message = null; `_notify('nextPhrase')`.
   - skipPhrase: StateError if nothing loaded, status != idle, or set complete. Add index to completed (Set: no double count); index++;
     lastResult = null; failure = message = null; `_notify('skipPhrase')`.
   - getExercise: null if nothing loaded or index == phrase count; else phrases[index]. isSetComplete: loaded && index == phrase count.
     getCompletedCount: completed.length. getCurrentIndex / getPhraseCount: 0 when nothing loaded.
5. PM10 evaluateSpeech(audio) stays synchronous: StateError if nothing loaded, set complete, or status != idle; call
   `_speechRecognizer.transcribe(audio)` BEFORE changing any state (a ModelInitializationException must propagate with no state change and no
   event); score; set lastResult; add index to completed if passed; `_notify('evaluateSpeech')`; return the result (same instance as getLastResult).
6. `isRecording()` == (status == recording). `getStatus`, `getLastFailure`, `getLastFailureMessage` return the fields.
7. The remote assessor field stays injected and is NEVER called (keep its `// ignore: unused_field`).
8. Update dartdoc to cite PM1-PM11; remove "C3-1 stub" wording.

## Step 4: Verification
```bash
flutter analyze
flutter test --no-pub test/unit/model/pronunciation/
flutter test --no-pub test/unit/controller/speech_evaluation_controller_test.dart
./scripts/run_verify.sh
```
Confirm: analyze clean; 66 pronunciation tests pass (51 + 15); 19 controller tests pass; run_verify 6/6 with 570 tests.

### CRITICAL REQUIREMENTS ###
Do NOT touch test files, scripts or packages. Do NOT change public signatures. Do NOT run git commit or freeze_tests.sh.
Pause and report: "GREEN MODEL COMPLETE: PM1-PM11 passing (51/51), frozen 15/15, controller 19/19, run_verify 6/6 with 570 tests. Awaiting human review."
### CRITICAL REQUIREMENTS ###
