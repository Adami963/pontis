# PACKET 08-RED: Completion Rules Engine Unit Tests

### CRITICAL REQUIREMENTS ###
You are an expert test engineer operating on Fedora Linux in a STRICT RED SESSION.
Strictly adhere to the policies in AGENTS.md.
You are given ONLY: the SRS requirements quoted below, the API signatures below, and lib/src/contract/domain_contract.dart.
Do NOT open, read, or modify ANY file under lib/src/model/. Do NOT modify ANY file under lib/.
Write exactly ONE file: test/unit/model/progress/completion_rules_engine_test.dart (create its directories). Do not create or modify any other file.
Every test name MUST begin with one SRS ID from the table below, formatted exactly like "SRS-3.2.6.3-HCR-1: ...".
Tests MUST compile, run, and FAIL against the current throwing stubs. Every failure MUST be an UnimplementedError.
Do NOT write tests for zero totals, negative counts, or counts greater than the total: the SRS does not define those cases.
If any requirement seems ambiguous or contradictory, do NOT invent a test. Stop and report it.
### CRITICAL REQUIREMENTS ###

## Step 1: SRS Requirements (verbatim, SRS section 3.2.6.3 "Hierarchical Completion Rules"; whitespace normalized)
- **SRS-3.2.6.3-HCR-1**: The system shall mark a Flashcard Class complete once the user has provided an FSRS rating (Again, Hard, Good, Easy) for every card in the set at least once.
- **SRS-3.2.6.3-HCR-2**: The system shall mark a Fill-in-the-Blank Class complete once the user has submitted an answer for every sentence exercise in the set.
- **SRS-3.2.6.3-HCR-3**: The system shall mark a Pronunciation Class to complete (sic) once the user has passed or skipped every phrase in the set.
- **SRS-3.2.6.3-HCR-4**: The system shall mark a Lesson complete once all contained Classes are marked complete.
- **SRS-3.2.6.3-HCR-5**: The system shall mark a Module complete once the user successfully completes its corresponding Module Test.

## Step 2: Project interpretation of the parameters (ratified by the human engineer)
- ratingsCount = number of DISTINCT cards that have received at least one rating (not the number of rating events).
- submittedCount = number of DISTINCT sentence exercises that have a submitted answer.
- evaluatedCount = number of phrases passed PLUS number of phrases skipped.
- classesComplete is true only if every contained Class is complete. testPassed is true only if the Module Test was successfully completed.

## Step 3: API under test
Import: package:pontis/src/model/progress/completion_rules_engine.dart
Import only what the tests actually use. Use package:flutter_test/flutter_test.dart as the test framework.

    class CompletionRulesEngine {
      CompletionRulesEngine();
      bool isFlashcardClassComplete(int ratingsCount, int totalCards);          // HCR-1
      bool isFillInBlankClassComplete(int submittedCount, int totalExercises);  // HCR-2
      bool isPronunciationClassComplete(int evaluatedCount, int totalPhrases);  // HCR-3
      bool isLessonComplete(bool classesComplete);                              // HCR-4
      bool isModuleComplete(bool testPassed);                                   // HCR-5
    }

## Step 4: Required test plan (exactly these 16 tests, one test() each, grouped one group() per SRS ID)
- HCR-1: (3,3) true; (1,1) true; (0,3) false; (2,3) false
- HCR-2: (5,5) true; (1,1) true; (0,5) false; (4,5) false
- HCR-3: (6,6) true; (2,2) true; (0,6) false; (5,6) false
- HCR-4: true -> true; false -> false
- HCR-5: true -> true; false -> false

Style rules:
- Create the engine in setUp(). No mocks, no randomness, no DateTime, no skip, no loops that generate test names.
- Use explicit expectations (isTrue / isFalse). No tautologies such as expect(true, isTrue).
- Make each test name state the scenario, for example:

    test('SRS-3.2.6.3-HCR-1: 3 of 3 cards rated is complete', () {
      expect(engine.isFlashcardClassComplete(3, 3), isTrue);
    });

- For HCR-3, make the names say that passed OR skipped phrases both count (the engine only receives the combined count).

## Step 5: Verification
Execute:

    flutter test test/unit/model/progress/completion_rules_engine_test.dart

Mandatory outcome: all 16 tests FAIL and every failure is an UnimplementedError.
If any test passes, it is flawed: rewrite it. If the file does not compile, fix the TEST file only (never lib/).

### CRITICAL REQUIREMENTS ###
Do NOT modify any file under lib/.
Do NOT run git commit. Do NOT run scripts/freeze_tests.sh.
Report exactly: "RED SUITE COMPLETE: Tests written and verified failing. Awaiting human review gate."
### CRITICAL REQUIREMENTS ###
