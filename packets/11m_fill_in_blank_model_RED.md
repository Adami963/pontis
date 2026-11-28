# PACKET 11M-RED: FillInBlankModel Session Behaviour Tests

### CRITICAL REQUIREMENTS ###
You are an expert Dart test engineer operating on Fedora Linux in a STRICT RED SESSION.
Strictly adhere to the policies in AGENTS.md.
Create EXACTLY ONE new file: `test/unit/model/fillinblank/fill_in_blank_model_session_test.dart`.
Do NOT create, modify or delete any other file (nothing under lib/, scripts/, packages/; do NOT touch the frozen `fill_in_blank_evaluation_test.dart` or any other test file).
Requirement IDs below are DERIVED and do NOT appear in the SRS text: do NOT grep the SRS for them.
Every test must compile and FAIL against the current model. Zero tests may pass.
Do NOT run git add, git commit, scripts/freeze_tests.sh or scripts/run_verify.sh.
### CRITICAL REQUIREMENTS ###

## Step 0: Read (read-only)
- `lib/src/model/fillinblank/fill_in_blank_model.dart` (current API; do NOT modify).
- `lib/src/model/fillinblank/answer_checker.dart`, `lib/src/contract/domain_contract.dart` (NEVER modify).
- `packages/mvc_framework/lib/src/abstract_model.dart`, `model_event.dart`, `model_listener.dart`.
- Frozen reference: `test/unit/model/fillinblank/fill_in_blank_evaluation_test.dart` (style and fixtures).

## Step 1: Approved behaviour (rulings FB1-FB7, FB2r, FB3p, FB13, FB14, K1-K6)
- FB1/K5/K6: every successful mutation emits exactly ONE ModelEvent with `source` = the model and `message` = the mutator name ('loadExercise', 'placeTile', 'placeInFirstEmptySlot', 'removeTile', 'submit', 'reset'). placeInFirstEmptySlot emits only 'placeInFirstEmptySlot'. Rejected calls (any throw) change nothing and emit nothing. loadExercise and reset always emit.
- FB2/FB2r: `loadExercise(exercise, {wordBank})` copies the bank and shuffles the copy once with the injected `Random`. getAvailableTiles() = shuffled bank minus placed tiles (by id), in shuffled order, unmodifiable.
- FB3: placing removes the tile (by id) from available; a tile not in the bank is still accepted; removeTile returns a bank tile to its original shuffled position.
- FB3p: `int placeInFirstEmptySlot(WordTile)` places into the lowest empty slot and returns it; StateError if no slot is empty.
- FB4: reset() restores the full shuffled bank and clears placements, evaluation, slot results and correct sentence.
- FB5/K3: check order = StateError (not loaded, or locked after submit) -> RangeError (slot < 0 or >= blanks.length) -> ArgumentError (tile id already placed) -> SlotOccupiedException. Any mutator except loadExercise before load -> StateError.
- FB6/K2: after submit(): placeTile, placeInFirstEmptySlot, removeTile and submit -> StateError; reset() or loadExercise() unlocks.
- K1: removeTile on an empty in-range slot is a no-op (no throw, no event).
- FB7: `getExercise()` null before load, the same instance after.
- FB13: `getSlotResults()` empty before submit; after submit maps EVERY slot index to whether its tile matches; unmodifiable.
- FB14: `getCorrectSentence()` null unless the last submit was incorrect; then `sentence.text.split(' ')` with the token at each blank.position replaced by its correctAnswer, joined by ' '.

## Step 2: Fixtures
- Imports: `dart:math`, `package:flutter_test/flutter_test.dart`, `package:mvc_framework/mvc_framework.dart`, the contract, `answer_checker.dart` and `fill_in_blank_model.dart` by package path. No `package:flutter/material.dart`. No `DateTime.now(`.
- Same sentence/exercise as the frozen file: blanks position 2 'come' (alternative 'devora') and position 5 'bebe'; text 'La niña ___ pan y ___ leche'; exercise id 'fib-001'. A second exercise `exercise2` (id 'fib-002', same sentence) for the reload test.
- Tiles: tCome, tBebe, tDevora, tCanta (distractor) as in the frozen file; `tExtra = WordTile(id: 't-extra', text: 'come')`.
- `bank = <WordTile>[tCome, tBebe, tCanta, tDevora]`.
- `FillInBlankModel newModel() => FillInBlankModel(AnswerChecker(), random: Random(7));`
- `class _EventLog implements ModelListener` collecting events; helper `List<String> messages`.
- `List<String> ids(List<WordTile> t) => t.map((w) => w.id).toList();`
- Attach the log with `model.addModelListener(log)` BEFORE loadExercise wherever events are asserted.
- Use `allOf(isA<ArgumentError>(), isNot(isA<RangeError>()))` for duplicate-id cases (RangeError is an ArgumentError).

## Step 3: Trace table (put it in a comment at the top of the file)
| ID | Rulings |
|---|---|
| SRS-3.2.2.3-WBG-1 | FB2, FB2r |
| SRS-3.2.2.2-SR-2 | FB3p, FB3 |
| SRS-3.2.2.2-SR-3 | FB3, K1 |
| CONTRACT-FB4 | FB4 |
| CONTRACT-FB5 | FB5, K3 |
| SRS-3.2.2.3-TDR-1 | FB6, K2 ("prior to final submission") |
| CONTRACT-FB1 | FB1, K5, K6 |
| CONTRACT-FB7 | FB7 |
| SRS-3.2.2.3-RE-2 | FB13 |
| SRS-3.2.2.3-RSD-1 | FB14 |

## Step 4: Write EXACTLY these 47 tests in ONE `group('FillInBlankModel session (Phase 6)', ...)`. Each name starts with its ID then a colon. No loops that generate tests. Each test must fail on the current model; the bracketed notes say how.
1. `SRS-3.2.2.3-WBG-1: load with a 4-tile bank makes available a permutation of the bank (same 4 ids) and unmodifiable` [length 4]
2. `SRS-3.2.2.3-WBG-1: two models seeded Random(7) with the same bank produce the same available order` [assert length 4 and equal id lists]
3. `SRS-3.2.2.3-WBG-1: load copies the bank so clearing the passed list leaves all 4 tiles available` [pass `List.of(bank)`, clear it after load]
4. `SRS-3.2.2.2-SR-2: placeInFirstEmptySlot on a fresh exercise returns 0 and stores the tile at slot 0`
5. `SRS-3.2.2.2-SR-2: a second placeInFirstEmptySlot returns 1`
6. `SRS-3.2.2.2-SR-2: after slots 0 and 1 are filled and slot 0 removed, placeInFirstEmptySlot returns 0`
7. `SRS-3.2.2.2-SR-2: placeInFirstEmptySlot with every slot filled throws StateError and changes nothing`
8. `SRS-3.2.2.2-SR-2: placing a bank tile removes it from available and the other tiles keep their order` [use the tile at available index 1]
9. `SRS-3.2.2.2-SR-2: placing a tile that is not in the bank is accepted and all 4 bank tiles stay available` [placeTile(tExtra, 0)]
10. `SRS-3.2.2.2-SR-3: removing a placed bank tile returns it to its original position in available` [place available[2] via placeInFirstEmptySlot, removeTile(0), ids equal the original order]
11. `SRS-3.2.2.2-SR-3: removing an empty in-range slot is a no-op that emits no event` [messages == ['loadExercise']]
12. `CONTRACT-FB4: reset restores the full bank in its loaded order and clears placements`
13. `CONTRACT-FB4: reset after an incorrect submit clears slot results and the correct sentence`
14. `CONTRACT-FB5: placeTile before loadExercise throws StateError`
15. `CONTRACT-FB5: placeInFirstEmptySlot before loadExercise throws StateError`
16. `CONTRACT-FB5: removeTile before loadExercise throws StateError`
17. `CONTRACT-FB5: submit before loadExercise throws StateError`
18. `CONTRACT-FB5: reset before loadExercise throws StateError`
19. `CONTRACT-FB5: placeTile into slot -1 throws RangeError`
20. `CONTRACT-FB5: placeTile into slot 2 (equal to blanks.length) throws RangeError`
21. `CONTRACT-FB5: removeTile of slot 2 throws RangeError`
22. `CONTRACT-FB5: placeTile of an already placed tile id into another slot throws ArgumentError (not RangeError) and changes nothing`
23. `CONTRACT-FB5: placeInFirstEmptySlot with an already placed tile id throws ArgumentError (not RangeError)`
24. `SRS-3.2.2.3-TDR-1: after submit, placeTile throws StateError` [use placeTile(tCanta, 0): today this throws SlotOccupiedException, which must NOT satisfy the test]
25. `SRS-3.2.2.3-TDR-1: after submit, placeInFirstEmptySlot throws StateError`
26. `SRS-3.2.2.3-TDR-1: after submit, removeTile throws StateError`
27. `SRS-3.2.2.3-TDR-1: after submit, a second submit throws StateError`
28. `SRS-3.2.2.3-TDR-1: after submit and reset, placeInFirstEmptySlot works again and returns 0`
29. `SRS-3.2.2.3-TDR-1: after submit, loadExercise of exercise2 unlocks: slot results empty and placeInFirstEmptySlot returns 0`
30. `CONTRACT-FB1: loadExercise emits exactly one event with message loadExercise and the model as source`
31. `CONTRACT-FB1: placeTile emits exactly one placeTile event`
32. `CONTRACT-FB1: placeInFirstEmptySlot emits exactly one placeInFirstEmptySlot event and no placeTile event`
33. `CONTRACT-FB1: removeTile of an occupied slot emits exactly one removeTile event`
34. `CONTRACT-FB1: submit emits exactly one submit event`
35. `CONTRACT-FB1: reset emits exactly one reset event`
36. `CONTRACT-FB1: SlotOccupied and IncompleteSentence rejections emit nothing and change nothing` [load, placeTile(tCome,0), rejected placeTile(tBebe,0), rejected submit; messages == ['loadExercise','placeTile'], placed == {0: tCome}]
37. `CONTRACT-FB1: RangeError, ArgumentError and locked-after-submit rejections emit nothing` [load, placeTile(tCome,0), rejected placeTile(tBebe,-1), rejected placeTile(tCome,1), placeTile(tBebe,1), submit, rejected removeTile(0); messages == ['loadExercise','placeTile','placeTile','submit']]
38. `CONTRACT-FB7: getExercise returns null before loadExercise`
39. `CONTRACT-FB7: getExercise returns the same exercise instance after loadExercise`
40. `SRS-3.2.2.3-RE-2: getSlotResults is empty before submit`
41. `SRS-3.2.2.3-RE-2: after a correct submit getSlotResults is {0: true, 1: true}`
42. `SRS-3.2.2.3-RE-2: after submitting tCanta and tBebe getSlotResults is {0: false, 1: true}`
43. `SRS-3.2.2.3-RE-2: getSlotResults is unmodifiable`
44. `SRS-3.2.2.3-RSD-1: getCorrectSentence is null before submit`
45. `SRS-3.2.2.3-RSD-1: getCorrectSentence is null after a correct submit`
46. `SRS-3.2.2.3-RSD-1: after an incorrect submit getCorrectSentence is 'La niña come pan y bebe leche'`
47. `SRS-3.2.2.3-RSD-1: getCorrectSentence is null again after reset`
Use `same(...)` for tile/exercise identity. Use exact lists/maps for messages, ids, slot results.

## Step 5: Verification (only these commands)
```bash
flutter analyze test/unit/model/fillinblank/fill_in_blank_model_session_test.dart
flutter test test/unit/model/fillinblank/fill_in_blank_model_session_test.dart
```
Analyze must be clean. All 47 must FAIL (failure or error). If any test PASSES, strengthen it per the bracketed note (never weaken the behaviour); do NOT modify the model.

### CRITICAL REQUIREMENTS ###
Do NOT modify any file except the new test file. Do NOT run git add / git commit / freeze_tests.sh / run_verify.sh.
Report: "RED MODEL SUITE COMPLETE: 47 tests verified failing (FB1-FB7, FB2r, FB3p, FB13, FB14). Awaiting human gate."
### CRITICAL REQUIREMENTS ###
