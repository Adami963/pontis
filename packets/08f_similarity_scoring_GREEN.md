# PACKET 08F-GREEN: Similarity Threshold Scoring Implementation (SpeechEvaluationModel)

### CRITICAL REQUIREMENTS ###
You are an expert Dart software engineer operating on Fedora Linux in a STRICT GREEN SESSION.
Strictly adhere to the policies in AGENTS.md.
You may read ONLY: test/unit/model/pronunciation/similarity_scoring_test.dart, lib/src/contract/domain_contract.dart, lib/src/model/pronunciation/speech_recognizer.dart, lib/src/model/pronunciation/azure_pronunciation_assessor.dart, and the file you are editing.
You are STRICTLY FORBIDDEN from editing, deleting, renaming, or commenting out ANY file under test/, scripts/, or packets/.
Your edits are restricted solely to this ONE file:
  lib/src/model/pronunciation/speech_evaluation_model.dart
Do NOT touch any other file under lib/.
If a test cannot be satisfied, or appears wrong or contradictory, do NOT touch it. Write an escalation report to reports/escalation_<ID>.md (use the test's ID) and stop for the human.
The task is finished ONLY when ./scripts/run_verify.sh passes with exit code 0.
### CRITICAL REQUIREMENTS ###

## Step 1: Inspect the failing tests
Read test/unit/model/pronunciation/similarity_scoring_test.dart (15 tests). Keep the class name, constructor, method names, parameter names, and signatures EXACTLY as they are.

## Step 2: Implement in lib/src/model/pronunciation/speech_evaluation_model.dart
- Add a private constant: static const double _passThreshold = 0.80;
- loadExercise(exercise): set _currentExercise = exercise and _lastResult = null. Do not touch _isRecording.
- evaluateSpeech(audio):
  1. final exercise = _currentExercise!; (null assertion only, no other handling for an unloaded exercise)
  2. final transcription = _speechRecognizer.transcribe(audio); Pass audio unchanged. If transcribe throws, let the exception propagate untouched and do not change _lastResult.
  3. Normalize the transcription and exercise.phrase: trim() then toLowerCase(). Nothing else.
  4. editDistance = character-level Levenshtein distance between the two normalized strings. maxLen = the longer normalized length (use a ternary, not dart:math). score = (maxLen - editDistance) / maxLen as a double (0.0 to 1.0).
  5. passed = score >= _passThreshold.
  6. Build PronunciationResult(score: score, recognizedText: transcription, feedback: passed ? 'Pass' : 'Fail', passed: passed). recognizedText is the raw transcription returned by the recognizer.
  7. Assign _lastResult = result, then return result.
  Remove the stub's early `_lastResult = null;` and the leftover bare statements (`_speechRecognizer;`, `_currentExercise;`). Do NOT call anything on _azureAssessor.
- getLastResult(): return _lastResult. Remove the bare `_lastResult;` statement.
- Implement the Levenshtein distance as a private static method or private top-level function in this file (standard two-row or full-matrix dynamic programming, pure Dart).
- Leave startRecording(), stopRecording(), and isRecording() EXACTLY as they are, still throwing UnimplementedError. No test covers them and the contract has no microphone abstraction.
- _azureAssessor is never read, so put "// ignore: unused_field" on the line directly above its field declaration and keep the constructor signature unchanged.
- Add no new imports. Keep the code pure Dart: no package:flutter, dart:io, dart:ui, dart:math, no network or system-clock use.
- Do NOT call any notify or listener method inherited from AbstractModel.
- Do NOT add special handling for empty strings, empty phrases, or null results beyond what is described.
- Keep comments free of the words "HttpClient", "WebSocket", and any line containing both "azure" and "key" (architecture guards scan this folder).

## Step 3: Update dartdoc comments (comment-only changes, use /// comments, keep existing summary lines)
- evaluateSpeech: state that the audio is transcribed locally by the injected recognizer, that both strings are trimmed and lowercased, that score = (maxLen - editDistance) / maxLen on a 0.0 to 1.0 scale, that passed is true when score >= 0.80, that the Azure assessor is not used, and that behavior for empty strings is not specified by the SRS.
- loadExercise: add that it clears the previous result.
- getLastResult: add that it returns the same instance last returned by evaluateSpeech.
- Above the class or the _azureAssessor field, add: "Open contract issues: (1) the SRS requires local-only evaluation, so the Azure assessor is currently unused; (2) startRecording, stopRecording, and isRecording are intentionally unimplemented until a microphone abstraction exists; (3) feedback text is a placeholder. Resolve before the controller layer is built."

## Step 4: Run the full verification pipeline
Execute:

    ./scripts/run_verify.sh

Confirm: (1) flutter analyze reports 0 issues, (2) verify_frozen.sh passes, (3) all four architectural guards pass, (4) all 60 unit tests pass (4 mvc_framework, 16 completion rules, 25 fill-in-the-blank, 15 similarity scoring).

### CRITICAL REQUIREMENTS ###
Do NOT modify any file under test/.
Do NOT run git commit. Do NOT run scripts/freeze_tests.sh.
Pause and notify the human supervisor when the verify script passes. Report which files you changed.
### CRITICAL REQUIREMENTS ###
