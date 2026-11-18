# PACKET 08H-GREEN: FSRS Scheduler Implementation

### CRITICAL REQUIREMENTS ###
You are an expert Dart software engineer operating on Fedora Linux in a STRICT GREEN SESSION.
Strictly adhere to the policies in AGENTS.md.
You may read ONLY: test/unit/model/flashcard/fsrs_scheduler_test.dart, lib/src/contract/domain_contract.dart, and the file you are editing.
You are STRICTLY FORBIDDEN from editing, deleting, renaming, or commenting out ANY file under test/, scripts/, or packets/.
Your edits are restricted solely to this ONE file:
  lib/src/model/flashcard/fsrs_scheduler.dart
Do NOT touch any other file under lib/ (in particular not flashcard_model.dart).
If a test cannot be satisfied, or appears wrong or contradictory, do NOT touch it. Write an escalation report to reports/escalation_<ID>.md (use the test's ID) and stop for the human.
The task is finished ONLY when ./scripts/run_verify.sh passes with exit code 0.
### CRITICAL REQUIREMENTS ###

## Step 1: Inspect the failing tests
Read test/unit/model/flashcard/fsrs_scheduler_test.dart (25 tests). Keep the class name FSRSScheduler, its constructor, the method names, parameter names, and signatures EXACTLY as they are.

## Step 2: Implement FSRSScheduler.schedule (FSRS-4.5, default parameters, no clock)
Add exactly one import: import 'dart:math' as math; (needed for exp and pow). No other new imports.
Add private constants in the class:
  static const List<double> _w = <double>[0.4872, 1.4003, 3.7145, 13.8206, 5.1618, 1.2298, 0.8975, 0.031, 1.6474, 0.1367, 1.0461, 2.1072, 0.0793, 0.3246, 1.587, 0.2272, 2.8755];
  static const double _retention = 0.9;   // retrievability assumed at review time (reviewed on time)
  static const double _minDifficulty = 1.0;
  static const double _maxDifficulty = 10.0;

schedule(review, rating):
1. Validate. If review.stability or review.difficulty is NaN, or either is negative (< 0), throw CardSchedulingException with a short descriptive message (constructor as declared in domain_contract.dart).
2. Map rating to a grade g: Rating.again = 1, Rating.hard = 2, Rating.good = 3, Rating.easy = 4.
3. New card (review.stability == 0.0):
     stability = _w[g - 1]
     difficulty = clamp(_w[4] - _w[5] * (g - 3))
4. Established card (review.stability > 0):
     S = review.stability; D = review.difficulty clamped to [_minDifficulty, _maxDifficulty]; R = _retention.
     difficulty = clamp(_w[7] * _w[4] + (1 - _w[7]) * (D - _w[6] * (g - 3)))
     If g == 1 (Again):
       stability = min(S, _w[11] * pow(D, -_w[12]) * (pow(S + 1, _w[13]) - 1) * exp(_w[14] * (1 - R)))
     Otherwise (Hard, Good, Easy):
       hardPenalty = (g == 2) ? _w[15] : 1.0;  easyBonus = (g == 4) ? _w[16] : 1.0;
       stability = S * (1 + exp(_w[8]) * (11 - D) * pow(S, -_w[9]) * (exp(_w[10] * (1 - R)) - 1) * hardPenalty * easyBonus)
   clamp(x) means x limited to the range 1.0 to 10.0 inclusive. Use math.exp, math.pow, and math.min.
5. Interval in whole days: 0 if rating is Rating.again, otherwise max(1, stability.round()) (use a ternary or if, not dart:math max).
6. Return CardReview(cardId: review.cardId, reviewedAt: review.reviewedAt, rating: rating, stability: stability, difficulty: difficulty, dueDate: review.reviewedAt.add(Duration(days: intervalDays))).
   The input review.rating and review.dueDate are ignored. Never read the system clock.
Leave getDueCards(userId) EXACTLY as it is (still throwing UnimplementedError): no test covers it and it has no data source.
Do NOT add new public members, helper classes, or file-level state. Private helpers inside the class are fine. Keep the code pure Dart: no package:flutter, dart:io, dart:html, dart:ui.

## Step 3: Update dartdoc comments (comment-only changes, use /// comments, keep existing summary lines)
- schedule: document that it never reads a system clock and the caller stamps review.reviewedAt with the moment of the rating; stability == 0.0 means a card never reviewed; later reviews assume the card was reviewed on time (retrievability 0.9); FSRS-4.5 default parameters are used; difficulty is kept within 1.0 to 10.0; Rating.again gives 0 days, other ratings give at least 1 day; invalid parameters (negative or NaN stability or difficulty) throw CardSchedulingException; no maximum interval is applied because the SRS does not define one.
- Above the class, add: "Open contract issues: (1) the controller layer must stamp CardReview.reviewedAt with the rating moment, because the scheduler has no clock; (2) getDueCards is intentionally unimplemented until a data source and clock abstraction exist; (3) parameters are the FSRS-4.5 defaults and are not optimized per user. Resolve before the controller layer is built."
- IMPORTANT: no comment or code in this file may contain the exact text DateTime.now followed by an opening parenthesis, nor the strings dart:io, dart:html, dart:ui, or package:flutter/ (an architecture guard greps this file). Write "system clock" in prose instead.

## Step 4: Run the full verification pipeline
Execute:

    ./scripts/run_verify.sh

Confirm: (1) flutter analyze reports 0 issues, (2) verify_frozen.sh passes, (3) all four architectural guards pass (including the FSRS purity guard), (4) all 85 unit tests pass (4 mvc_framework, 16 completion rules, 25 fill-in-the-blank, 15 similarity scoring, 25 FSRS).

### CRITICAL REQUIREMENTS ###
Do NOT modify any file under test/.
Do NOT run git commit. Do NOT run scripts/freeze_tests.sh.
Pause and notify the human supervisor when the verify script passes. Report which files you changed.
### CRITICAL REQUIREMENTS ###
