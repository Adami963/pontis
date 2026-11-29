# PACKET 12M-RED: SpeechEvaluationModel Session Tests

### CRITICAL REQUIREMENTS ###
You are an expert Dart test engineer operating on Fedora Linux in a STRICT RED SESSION.
Strictly adhere to the policies in AGENTS.md.
Create EXACTLY ONE file: `test/unit/model/pronunciation/speech_evaluation_session_test.dart`.
Do NOT create, modify or delete any other file. NEVER touch `test/unit/model/pronunciation/similarity_scoring_test.dart` (frozen).
Do NOT touch lib/, scripts/ or packages/. Do NOT run git, `scripts/freeze_tests.sh` or `scripts/run_verify.sh`.
You may run ONLY:
`flutter analyze test/unit/model/pronunciation/speech_evaluation_session_test.dart` and
`flutter test --no-pub test/unit/model/pronunciation/speech_evaluation_session_test.dart`.
Requirement IDs are DERIVED; they do NOT appear in the SRS. Do NOT grep the SRS for them.
Every test name MUST contain exactly one `<ID>:` token from the table in Step 4. Group names (if any) must not contain colons.
Never write a line containing "azure" followed later on the same line by "key" (any case).
No DateTime.now(, no timers, no pumpAndSettle.
ALL 51 tests must FAIL against the current skeleton. If a test passes, STRENGTHEN it per the rulings
(e.g. load through loadPhraseSet, assert the PM1 event); NEVER weaken an assertion.
### CRITICAL REQUIREMENTS ###

## Step 1: Read (read-only)
- `lib/src/model/pronunciation/speech_evaluation_model.dart` (C3-1 skeleton: authoritative signatures).
- `lib/src/model/pronunciation/{audio_capture,speech_transcriber,speech_session_state,speech_recognizer,azure_pronunciation_assessor}.dart`.
- `lib/src/contract/domain_contract.dart`: PronunciationExercise{phrase, referenceAudioUrl}, PronunciationResult{double score, recognizedText, feedback, bool passed},
  AudioHardwareException(String cause) (message == cause), ModelInitializationException(String modelName, String message).
- `packages/mvc_framework/lib/src/`: AbstractModel.addModelListener, ModelListener.modelChanged(ModelEvent), ModelEvent{source, message}.

## Step 2: Behaviour under test (approved rulings PM1-PM11)
- PM1: one ModelEvent per successful state change, source == model. Messages: 'loadExercise', 'loadPhraseSet', 'startRecording' (entering recording),
  'stopRecording' (entering evaluating), 'evaluateSpeech' (result, either path), 'nextPhrase', 'skipPhrase', 'recordingFailed' (failure captured).
  Rejected calls change nothing and emit nothing.
- PM2: startRecording(): status -> recording synchronously + 'startRecording' event, then awaits capture.start().
  stopRecording(): status -> evaluating synchronously + 'stopRecording' event, then awaits capture.stop(), then transcriber.transcribeAsync(audio),
  scores, sets lastResult, status -> idle, 'evaluateSpeech' event. isRecording() == (status == recording).
- PM3: precondition violations throw StateError SYNCHRONOUSLY (not via the Future): startRecording before load / after set complete / when not idle /
  with no capture injected; stopRecording when not recording; nextPhrase/skipPhrase before load / when not idle / after set complete;
  nextPhrase when the current phrase has not passed; loadExercise/loadPhraseSet when not idle; evaluateSpeech before load / after set complete / when not idle.
- PM4: AudioHardwareException from capture.start or capture.stop -> failure microphone; ModelInitializationException from the transcriber -> failure recognizer;
  getLastFailureMessage() == exception.message; status -> idle; one 'recordingFailed' event; the returned Future completes normally.
  startRecording (on entering recording), nextPhrase, skipPhrase and loads clear failure and message.
- PM5: shared scorer for both paths: lowercase; remove ¡ ! ¿ ? . , ; : " ' « » ; collapse whitespace runs to one space; trim. Accented letters kept.
  score = (maxLen - levenshtein) / maxLen; passed = score >= 0.80; feedback 'Pass'/'Fail'; recognizedText = raw transcript.
- PM6: loadPhraseSet: StateError if not idle (checked first); ArgumentError if the list is empty or any phrase is empty after PM5 normalization;
  the list is copied (later mutation of the caller's list has no effect); resets index 0, completed, lastResult, failure. loadExercise(e) == set of one, emits 'loadExercise'.
- PM7: completed = distinct indexes passed (either path) or skipped. nextPhrase requires the current index passed; skipPhrase marks + advances (no double count).
  Set complete when index == phrase count; then getExercise() == null and isSetComplete() == true.
- PM8: startRecording (entering recording), nextPhrase, skipPhrase and loads set lastResult to null; a pass stays counted after a later failing retry.
- PM9: before any load: getCurrentIndex 0, getPhraseCount 0, getCompletedCount 0, isSetComplete false, getExercise null, getStatus idle,
  getLastFailure null, getLastFailureMessage null, isRecording false.
- PM10: evaluateSpeech stays synchronous; on success sets lastResult, counts a pass, emits one 'evaluateSpeech'.
- PM11: SyncRecognizerTranscriber.transcribeAsync == Future.sync(() => recognizer.transcribe(audio)) (recognizer errors -> failed Future, never a synchronous throw).

## Step 3: Use these helpers verbatim
```dart
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/pronunciation/audio_capture.dart';
import 'package:pontis/src/model/pronunciation/azure_pronunciation_assessor.dart';
import 'package:pontis/src/model/pronunciation/speech_evaluation_model.dart';
import 'package:pontis/src/model/pronunciation/speech_recognizer.dart';
import 'package:pontis/src/model/pronunciation/speech_session_state.dart';
import 'package:pontis/src/model/pronunciation/speech_transcriber.dart';

class FakeRecognizer implements SpeechRecognizer {
  FakeRecognizer(this.transcription);
  String transcription;
  Object? error;
  Object? lastAudio;
  int calls = 0;
  @override
  String transcribe(Object audio) {
    calls++;
    lastAudio = audio;
    final Object? e = error;
    if (e != null) throw e;
    return transcription;
  }
}

class FakeTranscriber implements SpeechTranscriber {
  FakeTranscriber(this.transcription);
  String transcription;
  Object? error;
  Object? lastAudio;
  int calls = 0;
  @override
  Future<String> transcribeAsync(Object audio) async {
    calls++;
    lastAudio = audio;
    final Object? e = error;
    if (e != null) throw e;
    return transcription;
  }
}

class FakeCapture implements AudioCapture {
  final Object audio = Object();
  Object? startError;
  Object? stopError;
  int startCalls = 0;
  int stopCalls = 0;
  @override
  Future<void> start() async {
    startCalls++;
    final Object? e = startError;
    if (e != null) throw e;
  }
  @override
  Future<Object> stop() async {
    stopCalls++;
    final Object? e = stopError;
    if (e != null) throw e;
    return audio;
  }
}

class CountingAssessor extends AzurePronunciationAssessor {
  CountingAssessor() : super('https://assessor.invalid');
  int calls = 0;
  @override
  PronunciationResult assess(Object audio, String referenceText) {
    calls++;
    throw StateError('remote assessor must not be called');
  }
}

class SnapshotListener implements ModelListener {
  SnapshotListener(this.model);
  final SpeechEvaluationModel model;
  final List<String> messages = <String>[];
  final List<Object> sources = <Object>[];
  final List<SpeechSessionStatus> statuses = <SpeechSessionStatus>[];
  @override
  void modelChanged(ModelEvent event) {
    messages.add(event.message);
    sources.add(event.source);
    statuses.add(model.getStatus());
  }
}

/// Returns the error thrown SYNCHRONOUSLY by [f], or null. A returned failed
/// Future does not count as a synchronous throw.
Object? syncThrow(Object? Function() f) {
  try {
    final Object? r = f();
    if (r is Future) {
      r.catchError((Object _) => null);
    }
  } catch (e) {
    return e;
  }
  return null;
}

PronunciationExercise ex(String phrase) =>
    PronunciationExercise(phrase: phrase, referenceAudioUrl: 'https://example.invalid/$phrase.mp3');
```
Build models as `SpeechEvaluationModel(recognizer, assessor, capture: capture, transcriber: transcriber)` unless a test needs a variant
(no capture, or no transcriber for the default-adapter test). Load phrases through `loadPhraseSet` in every test except tests about loadExercise,
which must assert the 'loadExercise' event. Attach a SnapshotListener AFTER loading unless the test is about load events.
Drive a recording attempt with: `final Future<void> f = model.startRecording(); await f; final Future<void> g = model.stopRecording(); await g;`.

## Step 4: Write exactly these tests (51 runtime tests)
| ID | Count | Tests |
|---|---|---|
| SRS-3.2.3.3-ODARC-1 | 2 | (a) startRecording: right after the call (before await) status recording, isRecording true, one event 'startRecording'; after await capture.startCalls == 1 and status still recording. (b) stopRecording: right after the call status evaluating with event 'stopRecording'; after await status idle, lastResult non-null; messages == ['startRecording','stopRecording','evaluateSpeech'] and statuses == [recording, evaluating, idle] |
| SRS-3.2.3.2-SR-3 | 2 | recording path with transcript equal to the phrase -> score 1.0, passed true, feedback 'Pass'; transcript 'xxxxx' for phrase 'gatos' -> passed false, feedback 'Fail' |
| SRS-3.2.3.3-LST-1 | 3 | (a) transcriber.lastAudio identical to capture.audio; (b) model built WITHOUT transcriber: the recognizer receives capture.audio (identical) and the result uses its transcript; (c) CountingAssessor.calls == 0 after a full recording attempt |
| CONTRACT-PR14 | 2 | (a) `SyncRecognizerTranscriber(FakeRecognizer('hola')).transcribeAsync(audio)` completes with 'hola' and the recognizer got the identical audio; (b) recognizer.error = ModelInitializationException('Engine','not ready'): syncThrow returns null AND awaiting the Future throws that identical error |
| SRS-3.2.3.3-SREM-1 | 1 | two models with different FakeTranscriber instances returning the same text give identical score and passed via the recording path |
| CONTRACT-PR15 | 7 | via loadPhraseSet + evaluateSpeech unless stated: (1) '¡Hola!' vs phrase 'hola' -> 1.0; (2) 'buenos   días.' vs 'buenos días' -> 1.0; (3) '¿Qué tal?' vs 'qué tal' -> 1.0; (4) 'gracias' vs phrase 'Gracias.' -> 1.0; (5) 'que tal' vs 'qué tal' -> closeTo(6/7) and passed true (accents kept); (6) recognizedText for '¡Hola!' is exactly '¡Hola!'; (7) recording path with transcriber '¡Hola!' vs 'hola' -> 1.0 |
| SRS-3.2.3.3-VFR-2 | 4 | (a) fail then retry pass on the same phrase: after the second startRecording lastResult is null; after pass completed 1, index unchanged; (b) nextPhrase after a pass: index 1, lastResult null, one 'nextPhrase' event; (c) nextPhrase after a fail -> syncThrow is StateError, index unchanged, no event; (d) pass then a failing retry: completed stays 1 |
| SRS-3.2.6.3-HCR-3 | 4 | (a) skipPhrase: completed 1, index 1, one 'skipPhrase' event; (b) 3 phrases: pass, skip, pass -> isSetComplete true, completed 3, index 3, getExercise null; (c) pass then skip the same phrase -> completed 1 (no double count); (d) a failed attempt only -> completed 0 |
| SRS-3.2.3.3-PMFF-1 | 3 | (a) capture.startError = AudioHardwareException('denied'): awaiting startRecording completes normally; status idle, failure microphone, message 'denied', messages == ['startRecording','recordingFailed']; (b) capture.stopError = AudioHardwareException('lost'): after stop, status idle, failure microphone, lastResult null; (c) transcriber.error = ModelInitializationException('Engine','not ready'): status idle, failure recognizer, message 'not ready', lastResult null, completed 0 |
| SRS-3.2.3.3-PMFF-2 | 2 | (a) after a microphone failure, clear capture.startError and startRecording again: failure null, message null, status recording; (b) after a recognizer failure, skipPhrase: completed 1, index 1, failure null |
| CONTRACT-PR9 | 14 | each: syncThrow returns the stated error, state (status, index, completed, lastResult) unchanged, NO event: (1) startRecording before load -> StateError; (2) startRecording with no capture injected -> StateError; (3) startRecording while recording -> StateError and capture.startCalls stays 1; (4) stopRecording while idle -> StateError; (5) nextPhrase while recording -> StateError; (6) skipPhrase while recording -> StateError; (7-9) after set complete (1-phrase set, skipped): startRecording, nextPhrase, skipPhrase -> StateError (loop ok); (10) evaluateSpeech before load -> StateError (NOT a TypeError: use allOf(isA<StateError>(), isNot(isA<TypeError>()))); (11) loadPhraseSet(<PronunciationExercise>[]) -> ArgumentError; (12) loadPhraseSet([ex('¡!')]) -> ArgumentError; (13) loadExercise(ex('  ')) -> ArgumentError; (14) loadPhraseSet while recording -> StateError |
| CONTRACT-PR4 | 5 | (a) loadPhraseSet([a,b,c]): index 0, count 3, completed 0, getExercise identical to a, isSetComplete false, exactly one event 'loadPhraseSet' with source identical to the model; (b) mutating the caller's list after load leaves getPhraseCount 3; (c) loadExercise(a): count 1, getExercise identical to a, one event 'loadExercise'; (d) reload after a pass and a failure: index 0, completed 0, lastResult null, failure null; (e) PM9 getters before any load |
| CONTRACT-PR2 | 2 | (a) evaluateSpeech (after loadPhraseSet) emits exactly one 'evaluateSpeech' event and a pass makes completed 1; (b) same transcript via evaluateSpeech (FakeRecognizer) and via the recording path (FakeTranscriber) gives identical score and passed |

## Step 5: Verification
```bash
flutter analyze test/unit/model/pronunciation/speech_evaluation_session_test.dart
flutter test --no-pub test/unit/model/pronunciation/speech_evaluation_session_test.dart
```
Analyze clean; 51 tests run; 0 pass.

### CRITICAL REQUIREMENTS ###
Do NOT modify lib/ or the frozen similarity_scoring_test.dart. Do NOT run git, freeze_tests.sh or run_verify.sh.
Report: "RED MODEL SUITE COMPLETE: 51 tests verified failing (PM1-PM11). Awaiting human gate."
### CRITICAL REQUIREMENTS ###
