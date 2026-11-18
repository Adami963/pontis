# PACKET 08C-RED: Fill-in-the-Blank Evaluation Unit Tests

### CRITICAL REQUIREMENTS ###
You are an expert test engineer operating on Fedora Linux in a STRICT RED SESSION.
Strictly adhere to the policies in AGENTS.md.
You are given ONLY: the SRS requirements, contract rules, and API signatures quoted below, and lib/src/contract/domain_contract.dart.
Do NOT open, read, or modify ANY file under lib/src/model/. Do NOT modify ANY file under lib/, scripts/, or packets/.
Write exactly ONE file: test/unit/model/fillinblank/fill_in_blank_evaluation_test.dart (create its directories). Do not create or modify any other file.
Every test name MUST begin with one ID from the tables below followed by a colon and a space, formatted exactly like "SRS-3.2.2.3-TBS-1: ...".
Tests MUST compile, run, and FAIL against the current throwing stubs. Every failure MUST be an UnimplementedError.
Weak matchers are FORBIDDEN: never use throwsA(anything), throwsException, throwsA(isA<Error>()), throwsA(isA<Exception>()), try/catch, or any expectation that mentions UnimplementedError. Exception tests must name the exact exception type.
Do NOT write tests for: word bank generation or contents, getAvailableTiles, returning a removed tile to the bank, randomization, automatic first-available-slot placement, audio, visual highlighting, remedial explanations, or any behavior not listed below.
If any requirement seems ambiguous or contradictory, do NOT invent a test. Stop and report it.
### CRITICAL REQUIREMENTS ###

## Step 1: SRS requirements (verbatim, SRS section 3.2.2.3; whitespace normalized)
- **SRS-3.2.2.3-TBS-1** (group "Tap-Based Tile Selection"): The system shall populate blank sentence slots sequentially with selected word tiles upon detecting user tap gestures on word bank tiles, without requiring typed text input.
- **SRS-3.2.2.3-TDR-1** (group "Tile Deselection & Reordering"): The system shall allow users to remove selected tiles from blank slots and return them to the word bank by tapping the slot prior to final submission.
- **SRS-3.2.2.3-RE-1** (group "Response Evaluation & Visual Feedback", first bullet): The system shall evaluate submitted tile sequences against the correct sentence key upon user submission.

## Step 2: Contract rules (from the ratified stub documentation; use the ID shown)
- **CONTRACT-NormalizeTrimLower**: AnswerChecker.normalize "Normalizes input string by trimming and lowercasing."
- **CONTRACT-SlotOccupied**: FillInBlankModel.placeTile "Throws SlotOccupiedException if slotIndex already contains a tile."
- **CONTRACT-IncompleteSentence**: FillInBlankModel.submit "Throws IncompleteSentenceException if one or more blank slots remain unfilled."
- **CONTRACT-Reset**: FillInBlankModel.reset "Resets the current exercise to its initial unplaced state."

## Step 3: Project interpretation (ratified by the human engineer)
- slotIndex is a zero-based index into sentence.blanks (NOT Blank.position). submit() compares the tile in slot i with sentence.blanks[i].
- A tile is correct for a blank if its text, after normalization (trim + lowercase only; no other transformation), equals the normalized correctAnswer or ANY normalized entry of acceptedAlternatives.
- AnswerChecker.compare(input, blank) applies the same rule to a single string.

## Step 4: API under test
Imports: package:flutter_test/flutter_test.dart, package:pontis/src/contract/domain_contract.dart,
package:pontis/src/model/fillinblank/fill_in_blank_model.dart, package:pontis/src/model/fillinblank/answer_checker.dart.
Import only what the tests use.

    class AnswerChecker {
      AnswerChecker();
      String normalize(String input);
      bool compare(String input, Blank blank);
    }
    class FillInBlankModel {
      FillInBlankModel(AnswerChecker answerChecker);
      void loadExercise(FillInBlankExercise exercise);
      void placeTile(WordTile tile, int slotIndex);   // throws SlotOccupiedException
      void removeTile(int slotIndex);
      bool submit();                                  // throws IncompleteSentenceException
      void reset();
      bool isEvaluated();
      bool isCorrect();
      Map<int, WordTile> getPlacedTiles();
    }

## Step 5: Fixture (use exactly these values; declare them const at the top of the file)
- blankA = Blank(position: 2, correctAnswer: 'come', acceptedAlternatives: <String>['devora'])
- blankB = Blank(position: 5, correctAnswer: 'bebe')
- sentence = Sentence(text: 'La niña ___ pan y ___ leche', translation: 'The girl eats bread and drinks milk', languageCode: 'es', blanks: <Blank>[blankA, blankB])
- exercise = FillInBlankExercise(id: 'fib-001', prompt: 'Complete the sentence', hint: 'Think of eating and drinking verbs', sentence: sentence)
- tiles: tCome = WordTile(id: 't-come', text: 'come'); tBebe = WordTile(id: 't-bebe', text: 'bebe'); tDevora = WordTile(id: 't-devora', text: 'devora'); tCanta = WordTile(id: 't-canta', text: 'canta', isDistractor: true); tComePadded = WordTile(id: 't-come-pad', text: '  COME '); tBebeMixed = WordTile(id: 't-bebe-mix', text: 'Bebe')
For every model test: create `model = FillInBlankModel(AnswerChecker())` and call `model.loadExercise(exercise)` in setUp. For checker tests: create `checker = AnswerChecker()` in setUp.

## Step 6: Required test plan (exactly these 25 tests, one test() each)
Use one group() per ID (RE-1 gets two groups: one for FillInBlankModel, one for AnswerChecker). Compare tiles with same(tile).

SRS-3.2.2.3-TBS-1 (model):
1. placing tCome in slot 0 stores that same tile at index 0
2. placing tCome in slot 0 and tBebe in slot 1 stores both at their indices

SRS-3.2.2.3-TDR-1 (model):
3. after placing tCome in slot 0 and removing slot 0, the slot is no longer in the placed tiles
4. after removal, slot 0 can be filled again with tDevora and holds that tile
5. removing slot 0 leaves the tile in slot 1 unchanged

SRS-3.2.2.3-RE-1 (model):
6. tCome in slot 0 and tBebe in slot 1: submit returns true
7. tBebe in slot 0 and tCome in slot 1 (swapped): submit returns false
8. tCanta (distractor) in slot 0 and tBebe in slot 1: submit returns false
9. accepted alternative tDevora in slot 0 and tBebe in slot 1: submit returns true
10. tComePadded in slot 0 and tBebeMixed in slot 1 (case and padding differ): submit returns true
11. isEvaluated is false after loading and before submit
12. isEvaluated is true after a submit
13. isCorrect is true after submitting the correct tiles
14. isCorrect is false (and isEvaluated true) after submitting a wrong tile

SRS-3.2.2.3-RE-1 (AnswerChecker):
15. compare('come', blankA) is true
16. compare('  COME ', blankA) is true
17. compare('devora', blankA) is true (accepted alternative)
18. compare('canta', blankA) is false

CONTRACT-NormalizeTrimLower (AnswerChecker):
19. normalize('  hola  ') equals 'hola'
20. normalize('HOLA') equals 'hola'

CONTRACT-SlotOccupied (model):
21. placing tCome in slot 0 and then tBebe in slot 0 throws SlotOccupiedException (place the first tile OUTSIDE the expect closure; use expect(() => model.placeTile(tBebe, 0), throwsA(isA<SlotOccupiedException>())))

CONTRACT-IncompleteSentence (model):
22. submit with no tiles placed throws IncompleteSentenceException
23. submit with only slot 0 filled throws IncompleteSentenceException

CONTRACT-Reset (model):
24. after placing two tiles, reset leaves the placed tiles empty
25. after a correct submit, reset makes both isEvaluated and isCorrect false

Style rules:
- No mocks, no randomness, no DateTime, no skip, no loops that generate test names.
- Explicit expectations only (isTrue, isFalse, equals, same, isEmpty, containsKey checks). No tautologies.
- Make each test name state the scenario, after the ID.

## Step 7: Verification
Execute:

    flutter test test/unit/model/fillinblank/fill_in_blank_evaluation_test.dart

Mandatory outcome: all 25 tests FAIL and every failure is an UnimplementedError.
If any test passes, it is flawed: rewrite it. If the file does not compile, fix the TEST file only (never lib/).

### CRITICAL REQUIREMENTS ###
Do NOT modify any file under lib/.
Do NOT run git commit. Do NOT run scripts/freeze_tests.sh.
Report exactly: "RED SUITE COMPLETE: Tests written and verified failing. Awaiting human review gate."
### CRITICAL REQUIREMENTS ###
