# PACKET 08E-RED: Similarity Threshold Scoring Unit Tests (via SpeechEvaluationModel)

### CRITICAL REQUIREMENTS ###
You are an expert test engineer operating on Fedora Linux in a STRICT RED SESSION.
Strictly adhere to the policies in AGENTS.md.
You are given ONLY: the SRS requirements, contract rules, interpretations, and API signatures quoted below, and lib/src/contract/domain_contract.dart.
Do NOT open, read, or modify ANY file under lib/src/model/. Do NOT modify ANY file under lib/, scripts/, or packets/.
Write exactly ONE file: test/unit/model/pronunciation/similarity_scoring_test.dart (create its directories). Do not create or modify any other file.
Every test name MUST begin with one ID from the tables below followed by a colon and a space, formatted exactly like "SRS-3.2.3.3-SLE-1: ...".
Tests MUST compile, run, and FAIL against the current throwing stubs. Every failure MUST be an UnimplementedError.
Weak matchers are FORBIDDEN: never use throwsA(anything), throwsException, throwsA(isA<Error>()), throwsA(isA<Exception>()), try/catch, or any expectation that mentions UnimplementedError. Exception tests must name the exact exception type.
Use hand-written fake classes only. Do NOT use mockito, mocktail, or any mocking package.
Do NOT write tests for: startRecording, stopRecording, isRecording, AudioHardwareException, the exact text of PronunciationResult.feedback, empty transcriptions, evaluating before an exercise is loaded, the Azure assessor's own behavior, Vosk or Whisper classes, or any behavior not listed below.
If any requirement seems ambiguous or contradictory, do NOT invent a test. Stop and report it.
### CRITICAL REQUIREMENTS ###

## Step 1: SRS requirements (verbatim, SRS section 3.2.3.3; whitespace normalized)
- **SRS-3.2.3.3-LST-1** (group "Local Speech Transcription (Privacy & Offline)"): The system shall transcribe recorded speech locally on the mobile device using the embedded Vosk speech recognition engine, ensuring voice audio is never transmitted or uploaded over a network for evaluation.
- **SRS-3.2.3.3-SLE-1** (group "Similarity Threshold Evaluation & Scoring"): The system shall compare the generated text transcription against the expected target phrase using a defined text similarity threshold to determine a Pass or Fail result.
- **SRS-3.2.3.3-VFR-1** (group "Visual Feedback & Unlimited Practice Retries", second bullet): The system shall allow users unlimited recording retries prior to advancing to the next exercise.
- **SRS-3.2.3.3-SREM-1** (group "Speech Recognition Engine Modularity"): The system shall decouple the speech evaluation interface from the underlying ASR model architecture, allowing technical replacement of the Vosk engine (e.g., with OpenAI Whisper) without altering exercise behavior or UI flows.

## Step 2: Contract rules (from the ratified stub documentation; use the ID shown)
- **CONTRACT-ModelInit**: SpeechEvaluationModel.evaluateSpeech "Throws ModelInitializationException if the speech recognizer is not ready." (The SpeechRecognizer interface documents the same exception for transcribe.)
- **CONTRACT-LastResult**: SpeechEvaluationModel.getLastResult "Returns the most recent PronunciationResult, if any."

## Step 3: Project interpretation (ratified by the human engineer)
- evaluateSpeech(audio) passes audio unchanged to SpeechRecognizer.transcribe, then compares the transcription with the loaded exercise's phrase.
- Both strings are normalized by trimming and lowercasing only.
- score = (maxLen - editDistance) / maxLen, where editDistance is the character-level Levenshtein distance between the normalized strings and maxLen is the longer normalized length. score is a double from 0.0 to 1.0.
- passed is true if and only if score >= 0.80 (a score of exactly 0.80 passes).
- PronunciationResult.recognizedText is the transcription returned by the recognizer.
- evaluateSpeech never calls AzurePronunciationAssessor.assess (audio is evaluated locally only).
- getLastResult returns the very same PronunciationResult object that the latest evaluateSpeech returned, and null before any evaluation after loadExercise.
- Use closeTo(value, 0.000001) for every score comparison.

## Step 4: API under test
Imports: package:flutter_test/flutter_test.dart, package:pontis/src/contract/domain_contract.dart,
package:pontis/src/model/pronunciation/speech_evaluation_model.dart,
package:pontis/src/model/pronunciation/speech_recognizer.dart,
package:pontis/src/model/pronunciation/azure_pronunciation_assessor.dart.
Import only what the tests use.

    abstract interface class SpeechRecognizer {
      String transcribe(Object audio);   // may throw ModelInitializationException
    }
    class AzurePronunciationAssessor {
      AzurePronunciationAssessor(String edgeFunctionEndpoint);
      PronunciationResult assess(Object audio, String referenceText);
    }
    class SpeechEvaluationModel {
      SpeechEvaluationModel(SpeechRecognizer speechRecognizer, AzurePronunciationAssessor azureAssessor);
      void loadExercise(PronunciationExercise exercise);
      PronunciationResult evaluateSpeech(Object audio);   // throws ModelInitializationException
      PronunciationResult? getLastResult();
    }
    // Contract types (read their exact constructors in domain_contract.dart):
    // PronunciationExercise(phrase, referenceAudioUrl), PronunciationResult(score, recognizedText, feedback, passed),
    // ModelInitializationException.

## Step 5: Fixture and fakes (declare them in the test file; use exactly these values)
- exercise = PronunciationExercise(phrase: 'gatos', referenceAudioUrl: 'https://example.com/gatos.mp3'), declared const.
- audio = Object() (a final top-level or setUp variable).
- class _FakeRecognizer implements SpeechRecognizer: constructor takes a String transcription (public mutable field `transcription`); field `Object? lastAudio`; transcribe(audio) stores audio in lastAudio and returns transcription.
- class _UppercaseRecognizer implements SpeechRecognizer: transcribe(audio) always returns 'GATOS'.
- class _ThrowingRecognizer implements SpeechRecognizer: transcribe(audio) always throws ModelInitializationException (construct it exactly as declared in domain_contract.dart).
- class _CountingAssessor extends AzurePronunciationAssessor: constructor calls super('https://assessor.invalid'); public int field `calls` starting at 0; assess(audio, referenceText) increments calls and then throws a StateError('Azure assessor must not be called').
- setUp for every test: recognizer = _FakeRecognizer('gatos'); assessor = _CountingAssessor(); model = SpeechEvaluationModel(recognizer, assessor); model.loadExercise(exercise).
- Tests that need a different recognizer (SREM-1, ModelInit) build their own model inside the test body and call loadExercise on it there.

## Step 6: Required test plan (exactly these 15 tests, one test() each, one group() per ID)
In each SLE-1 test set recognizer.transcription (if different from 'gatos') and call model.evaluateSpeech(audio).

SRS-3.2.3.3-SLE-1:
1. transcription 'gatos': score closeTo 1.0, passed true, recognizedText equals 'gatos'
2. transcription 'gatas' (one substitution): score closeTo 0.8, passed true (a score exactly at the threshold passes)
3. transcription 'gatxx' (two substitutions): score closeTo 0.6, passed false
4. transcription 'xxxxx' (nothing in common): score closeTo 0.0, passed false
5. transcription '  GATOS ' (case and padding differ): score closeTo 1.0, passed true
6. transcription 'gato' (one character shorter): score closeTo 0.8, passed true (the longer string sets the denominator)
7. transcription 'gatosss' (two characters longer): score closeTo 5/7, passed false

SRS-3.2.3.3-LST-1:
8. the audio object is handed unchanged to the recognizer: after evaluateSpeech, expect(recognizer.lastAudio, same(audio))
9. evaluation never calls the Azure assessor: after a successful evaluateSpeech, expect(assessor.calls, equals(0))

SRS-3.2.3.3-SREM-1:
10. build a second model with _UppercaseRecognizer (and a fresh _CountingAssessor), load the exercise, evaluate; its score and passed equal the results from the model using _FakeRecognizer('gatos'): both score closeTo 1.0 and passed true

SRS-3.2.3.3-VFR-1:
11. evaluating twice on the same model works: first with 'gatxx' (passed false), then with 'gatos' (passed true)
12. after those two evaluations, getLastResult is the second result: expect(model.getLastResult(), same(second))

CONTRACT-LastResult:
13. getLastResult is null after loadExercise and before any evaluation
14. getLastResult returns the same object that evaluateSpeech returned

CONTRACT-ModelInit:
15. a model built with _ThrowingRecognizer: expect(() => thatModel.evaluateSpeech(audio), throwsA(isA<ModelInitializationException>())). Build the model and call loadExercise OUTSIDE the expect closure.

Style rules:
- No randomness, no DateTime, no skip, no loops that generate test names.
- Explicit expectations only (isTrue, isFalse, closeTo, equals, same, isNull). No tautologies.
- Make each test name state the scenario, after the ID.

## Step 7: Verification
Execute:

    flutter test test/unit/model/pronunciation/similarity_scoring_test.dart

Mandatory outcome: all 15 tests FAIL and every failure is an UnimplementedError.
If any test passes, it is flawed: rewrite it. If the file does not compile, fix the TEST file only (never lib/).

### CRITICAL REQUIREMENTS ###
Do NOT modify any file under lib/.
Do NOT run git commit. Do NOT run scripts/freeze_tests.sh.
Report exactly: "RED SUITE COMPLETE: Tests written and verified failing. Awaiting human review gate."
### CRITICAL REQUIREMENTS ###
