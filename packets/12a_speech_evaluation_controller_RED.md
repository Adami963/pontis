# PACKET 12A-RED: SpeechEvaluationController Unit Tests

### CRITICAL REQUIREMENTS ###
You are an expert Dart test engineer operating on Fedora Linux in a STRICT RED SESSION.
Strictly adhere to the policies in AGENTS.md.
Create EXACTLY ONE file: `test/unit/controller/speech_evaluation_controller_test.dart`.
Do NOT create, modify or delete any other file. Do NOT touch anything under lib/, scripts/, packages/ or other test files.
Do NOT run git, `scripts/freeze_tests.sh` or `scripts/run_verify.sh`. You may run ONLY:
`flutter analyze test/unit/controller/speech_evaluation_controller_test.dart` and
`flutter test --no-pub test/unit/controller/speech_evaluation_controller_test.dart`.
The requirement IDs below are DERIVED; they do NOT appear in the SRS text. Do NOT grep the SRS for them.
Every test name MUST contain exactly one `REQ-CTRL-SPE-nn:` token (two digits, then a colon).
Never write a line containing the word "azure" followed later on the same line by "key" (any case).
Tests must compile and FAIL against the current stub controller (it throws UnimplementedError).
### CRITICAL REQUIREMENTS ###

## Step 1: Read (read-only)
- `lib/src/controller/speech_evaluation_controller.dart` (stub; `operation(String action, [dynamic parameter])`).
- `lib/src/model/pronunciation/speech_evaluation_model.dart` (C3-1 skeleton; signatures below are authoritative).
- `lib/src/contract/domain_contract.dart` (`PronunciationExercise{phrase, referenceAudioUrl}`, `PronunciationResult{score, recognizedText, feedback, passed}`).
- `packages/mvc_framework/lib/` (`AbstractController.setModel/getModel`, `AbstractModel`).

## Step 2: Controller behaviour under test (approved rulings CR1-CR7)
- CR1: if `getModel()` is not a `SpeechEvaluationModel` (including null) -> `StateError`, checked first for every action.
- CR2: `'load'` with a `PronunciationExercise` -> `model.loadExercise(sameInstance)`; with a non-empty `List<PronunciationExercise>` -> `model.loadPhraseSet(sameListInstance)`; null, empty list, String, or `List<Object>` -> `ArgumentError` and ZERO model calls.
- CR3/CR4: `'startRecording'` -> `unawaited(model.startRecording())`; `'stopRecording'` -> `unawaited(model.stopRecording())`; `operation` returns synchronously before the returned Future completes; payload ignored.
- `'next'` -> `model.nextPhrase()`; `'skip'` -> `model.skipPhrase()`; payload ignored.
- CR5: an exception thrown synchronously by a model method propagates unchanged (identical instance).
- CR6: no action ever calls `model.evaluateSpeech`. `'stopAndEvaluate'` is an unknown action.
- Unknown action -> `UnsupportedError` that is NOT an `UnimplementedError` (use `allOf(isA<UnsupportedError>(), isNot(isA<UnimplementedError>()))`), ZERO model calls.

## Step 3: Use this recording fake verbatim (it locks mutator signatures once frozen)
```dart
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
```
Fixture data: `const PronunciationExercise(phrase: 'hola', referenceAudioUrl: 'https://example.invalid/hola.mp3')` and a second one with phrase `'gracias'`. In `setUp`, create a fresh fake and `SpeechEvaluationController()..setModel(fake)`.

## Step 4: Write exactly these tests (19 runtime tests)
| ID | Test(s) | Runtime count |
|---|---|---|
| REQ-CTRL-SPE-01 | `'load'` with one exercise -> calls == ['loadExercise'], args[0] identical to the exercise | 1 |
| REQ-CTRL-SPE-02 | `'load'` with `<PronunciationExercise>[a, b]` -> calls == ['loadPhraseSet'], args[0] identical to the list | 1 |
| REQ-CTRL-SPE-03 | one test per invalid payload: null, `<PronunciationExercise>[]`, `'hola'`, `<Object>[a]` -> throwsA(isA<ArgumentError>()) AND calls is empty afterwards (a loop is fine) | 4 |
| REQ-CTRL-SPE-04 | `'startRecording'` -> operation returns normally; calls == ['startRecording']; `startGate.isCompleted` is false | 1 |
| REQ-CTRL-SPE-05 | `'stopRecording'` -> operation returns normally; calls == ['stopRecording']; `stopGate.isCompleted` is false | 1 |
| REQ-CTRL-SPE-06 | `'next'` -> calls == ['nextPhrase'] | 1 |
| REQ-CTRL-SPE-07 | `'skip'` -> calls == ['skipPhrase'] | 1 |
| REQ-CTRL-SPE-08 | start, stop, start, stop -> calls == ['startRecording','stopRecording','startRecording','stopRecording'] | 1 |
| REQ-CTRL-SPE-09 | dispatch load(list), startRecording, stopRecording, next, skip -> calls does not contain 'evaluateSpeech' | 1 |
| REQ-CTRL-SPE-10 | (a) `throwOnStart = StateError('busy')` -> `'startRecording'` throwsA(same(thatError)); (b) `throwOnNext = StateError('locked')` -> `'next'` throwsA(same(thatError)) | 2 |
| REQ-CTRL-SPE-11 | (a) controller with no model -> `'next'` throwsA(isA<StateError>()); (b) controller with `_OtherModel()` -> `'next'` throwsA(isA<StateError>()) | 2 |
| REQ-CTRL-SPE-12 | one test per action `'dance'`, `'stopAndEvaluate'`, `''` -> throwsA(allOf(isA<UnsupportedError>(), isNot(isA<UnimplementedError>()))) AND calls is empty | 3 |

Trace table (put it as a comment block at the top of the test file):
| REQ | Traces to |
|---|---|
| REQ-CTRL-SPE-01 | SRS-3.2.3.2-SR-1, CONTRACT-PR8 |
| REQ-CTRL-SPE-02 | SRS-3.2.3.2-SR-1, CONTRACT-PR4 |
| REQ-CTRL-SPE-03 | CONTRACT-PR8 |
| REQ-CTRL-SPE-04 | SRS-3.2.3.3-ODARC-1, SRS-3.2.3.2-SR-3 |
| REQ-CTRL-SPE-05 | SRS-3.2.3.3-ODARC-1, SRS-3.2.3.2-SR-3, CONTRACT-PR2 |
| REQ-CTRL-SPE-06 | SRS-3.2.3.3-VFR-2 |
| REQ-CTRL-SPE-07 | SRS-3.2.3.3-PMFF-2, SRS-3.2.6.3-HCR-3 |
| REQ-CTRL-SPE-08 | SRS-3.2.3.3-VFR-2, SRS-3.2.3.3-PMFF-2 |
| REQ-CTRL-SPE-09 | SRS-3.2.3.3-LST-1, CONTRACT-PR2 |
| REQ-CTRL-SPE-10 | CONTRACT-PR9 |
| REQ-CTRL-SPE-11 | CONTRACT-PR8 |
| REQ-CTRL-SPE-12 | CONTRACT-PR8, CONTRACT-PR2 |

## Step 5: Verification
Run:
```bash
flutter analyze test/unit/controller/speech_evaluation_controller_test.dart
flutter test --no-pub test/unit/controller/speech_evaluation_controller_test.dart
```
Analyze must report no issues. All 19 tests must FAIL (none may pass): expected 11 failures (REQ-03, -10, -11, -12) and 8 errors from UnimplementedError (REQ-01, -02, -04..-09).

### CRITICAL REQUIREMENTS ###
Do NOT modify lib/src/controller/speech_evaluation_controller.dart or any file other than the one test file.
Do NOT run git, freeze_tests.sh or run_verify.sh.
Report: "RED CONTROLLER SUITE COMPLETE: 19 tests verified failing (REQ-CTRL-SPE-01..12). Awaiting human gate."
### CRITICAL REQUIREMENTS ###
