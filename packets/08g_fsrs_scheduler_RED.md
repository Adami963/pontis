# PACKET 08G-RED: FSRS Scheduler Unit Tests

### CRITICAL REQUIREMENTS ###
You are an expert test engineer operating on Fedora Linux in a STRICT RED SESSION.
Strictly adhere to the policies in AGENTS.md.
You are given ONLY: the SRS requirement, contract rules, interpretations, and API signatures quoted below, and lib/src/contract/domain_contract.dart.
Do NOT open, read, or modify ANY file under lib/src/model/. Do NOT modify ANY file under lib/, scripts/, or packets/.
Write exactly ONE file: test/unit/model/flashcard/fsrs_scheduler_test.dart (create its directories). Do not create or modify any other file.
Every test name MUST begin with one ID from the tables below followed by a colon and a space, formatted exactly like "SRS-3.2.1.3-RAF-2: ...".
Tests MUST compile, run, and FAIL against the current throwing stub. Every failure MUST be caused by an UnimplementedError thrown from FSRSScheduler.schedule.
Weak matchers are FORBIDDEN: never use throwsA(anything), throwsException, throwsA(isA<Error>()), throwsA(isA<Exception>()), try/catch, or any expectation that mentions UnimplementedError. Exception tests must name the exact exception type CardSchedulingException.
Never call DateTime.now(). Use only fixed DateTime.utc(...) values.
Do NOT write tests for: getDueCards (on any class), FlashcardModel, exact numeric weights or exact stability/difficulty/interval values, persistence or sync, or any behavior not listed below.
If any requirement seems ambiguous or contradictory, do NOT invent a test. Stop and report it.
### CRITICAL REQUIREMENTS ###

## Step 1: SRS requirement (verbatim, SRS section 3.2.1.3, group "Recall Assessment & FSRS Spaced Repetition", second bullet; whitespace normalized)
- **SRS-3.2.1.3-RAF-2**: The system shall execute the Free Spaced Repetition Scheduler (FSRS) algorithm to calculate each card's next review date, difficulty, stability, and last review timestamp based on user ratings.

## Step 2: Contract rule (from the ratified stub documentation; use the ID shown)
- **CONTRACT-InvalidParams**: FSRSScheduler.schedule "Throws CardSchedulingException if review parameters or rating are invalid."

## Step 3: Project interpretation (ratified by the human engineer)
- schedule never reads a system clock. The input review.reviewedAt is the moment of the current rating, stamped by the caller. The result keeps that same reviewedAt, records the given rating, and sets dueDate = reviewedAt plus a whole number of days. intervalDays(result) means result.dueDate.difference(result.reviewedAt).inDays.
- review.stability == 0.0 means the card has never been reviewed, so the first review uses initial values chosen by the rating. A reviewed card has stability > 0. The input review.rating field is ignored; the rating argument decides the outcome.
- Rating.again always gives intervalDays 0 (dueDate equals reviewedAt) and lowers stability of an established card below its previous value.
- Rating.hard, Rating.good, and Rating.easy on an established card each raise stability above its previous value.
- Difficulty of every result is between 1.0 and 10.0 inclusive. Stability of every valid result is greater than 0.
- Invalid parameters are: negative stability, negative difficulty, or a NaN value for either. The rating cannot be invalid because it is an enum.
- These are invariants of any FSRS-family algorithm. Do not assert exact numeric values.

## Step 4: API under test
Imports: package:flutter_test/flutter_test.dart, package:pontis/src/contract/domain_contract.dart,
package:pontis/src/model/flashcard/fsrs_scheduler.dart.
Import only what the tests use.

    class FSRSScheduler {
      FSRSScheduler();
      CardReview schedule(CardReview review, Rating rating);   // throws CardSchedulingException
    }
    // Contract types (read their exact constructors in domain_contract.dart):
    // enum Rating { again, hard, good, easy }
    // CardReview(cardId, reviewedAt, rating, stability, difficulty, dueDate)   // all required named, const
    // CardSchedulingException(String message)

## Step 5: Fixture and helpers (declare them in the test file; use exactly these values)
- final DateTime t0 = DateTime.utc(2026, 1, 1); final DateTime t1 = DateTime.utc(2026, 4, 11);
- int intervalDays(CardReview r) => r.dueDate.difference(r.reviewedAt).inDays;
- CardReview newCard({DateTime? at}): cardId 'card-001', reviewedAt at ?? t0, rating Rating.good, stability 0.0, difficulty 0.0, dueDate equal to reviewedAt.
- CardReview establishedCard({double difficulty = 5.0}): cardId 'card-001', reviewedAt t0, rating Rating.good, stability 10.0, difficulty difficulty, dueDate t0 plus 10 days.
- CardReview reviewWith({required double stability, required double difficulty}): cardId 'card-001', reviewedAt t0, rating Rating.good, the given stability and difficulty, dueDate t0 plus 10 days.
- setUp for every test: scheduler = FSRSScheduler(). Compute results inside each test with scheduler.schedule(card, rating).

## Step 6: Required test plan (exactly these 25 tests, one test() each; one group() per ID, with a nested comment or sub-group name is optional)
SRS-3.2.1.3-RAF-2, new card (newCard()):
1. Again: intervalDays is 0 and dueDate equals reviewedAt
2. Hard: intervalDays >= 1
3. Good: intervalDays >= 1
4. Easy interval is strictly greater than Good interval
5. Hard interval is less than or equal to Good interval
6. stability is strictly ordered: again < hard < good < easy
7. all four results have stability > 0
8. difficulty is strictly ordered: again > hard > good > easy
9. all four difficulties are between 1.0 and 10.0 inclusive

SRS-3.2.1.3-RAF-2, established card (establishedCard(), stability 10.0, difficulty 5.0):
10. Again: stability is greater than 0 and less than 10.0, and intervalDays is 0
11. Hard, Good, and Easy each give stability greater than 10.0
12. stability is strictly ordered: again < hard < good < easy
13. intervals: Hard >= 1, Hard <= Good, and Easy > Good
14. difficulty direction: Again > 5.0, Hard > 5.0, Good <= 5.0, Easy < 5.0
15. difficulty is strictly ordered: again > hard > good > easy
16. difficulty cap: establishedCard(difficulty: 10.0) rated Again has difficulty <= 10.0
17. difficulty floor: establishedCard(difficulty: 1.0) rated Easy has difficulty >= 1.0
18. identity: for each of the four ratings (loop inside the test body), the result has cardId 'card-001', rating equal to the rating passed, and reviewedAt equal to t0
19. due date is a whole number of days: for each of the four ratings (loop inside the test body), result.dueDate.difference(result.reviewedAt).inMinutes % 1440 is 0
20. determinism: scheduling the same established card and rating twice gives equal stability, equal difficulty, and equal dueDate
21. calendar shift invariance: newCard(at: t0) and newCard(at: t1) rated Good give the same stability, the same difficulty, and the same intervalDays

CONTRACT-InvalidParams:
22. negative stability: reviewWith(stability: -1.0, difficulty: 5.0) rated Good throws CardSchedulingException
23. negative difficulty: reviewWith(stability: 10.0, difficulty: -1.0) rated Good throws CardSchedulingException
24. NaN stability: reviewWith(stability: double.nan, difficulty: 5.0) rated Good throws CardSchedulingException
25. NaN difficulty: reviewWith(stability: 10.0, difficulty: double.nan) rated Good throws CardSchedulingException
For tests 22 to 25 build the review OUTSIDE the closure and use exactly: expect(() => scheduler.schedule(bad, Rating.good), throwsA(isA<CardSchedulingException>())).

Style rules:
- No mocks, no randomness, no skip, no DateTime.now.
- Explicit expectations only (isTrue, isFalse, greaterThan, lessThan, lessThanOrEqualTo, greaterThanOrEqualTo, equals, closeTo). No tautologies.
- Make each test name state the scenario, after the ID.

## Step 7: Verification
Execute:

    flutter test test/unit/model/flashcard/fsrs_scheduler_test.dart

Mandatory outcome: all 25 tests FAIL because FSRSScheduler.schedule throws UnimplementedError.
If any test passes, it is flawed: rewrite it. If the file does not compile, fix the TEST file only (never lib/).

### CRITICAL REQUIREMENTS ###
Do NOT modify any file under lib/.
Do NOT run git commit. Do NOT run scripts/freeze_tests.sh.
Report exactly: "RED SUITE COMPLETE: Tests written and verified failing. Awaiting human review gate."
### CRITICAL REQUIREMENTS ###
