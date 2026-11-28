# PACKET 11M-GREEN: FillInBlankModel Session Implementation

### CRITICAL REQUIREMENTS ###
You are an expert Dart software engineer operating on Fedora Linux in a STRICT GREEN SESSION.
Strictly adhere to the policies in AGENTS.md.
You may modify EXACTLY ONE file: `lib/src/model/fillinblank/fill_in_blank_model.dart`.
You are STRICTLY FORBIDDEN from creating, editing or deleting anything under test/, scripts/, packages/, lib/src/contract/, or any other lib/ file (answer_checker.dart included).
The model must stay pure Dart: no package:flutter, dart:ui, dart:io or dart:html imports.
Do NOT change the public API: same class, constructor `FillInBlankModel(this._answerChecker, {Random? random})`, and the same public method signatures (loadExercise({wordBank}), placeTile, removeTile, submit, reset, isEvaluated, isCorrect, getPlacedTiles, getAvailableTiles, placeInFirstEmptySlot, getExercise, getSlotResults, getCorrectSentence). Private helpers are allowed.
Requirement IDs are DERIVED and do NOT appear in the SRS text: do NOT grep the SRS for them.
Do NOT run git add, git commit or scripts/freeze_tests.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: Read (read-only)
- Frozen tests: `test/unit/model/fillinblank/fill_in_blank_model_session_test.dart` (47), `test/unit/model/fillinblank/fill_in_blank_evaluation_test.dart` (25), `test/unit/controller/fill_in_blank_controller_test.dart` (18; its fake extends this model).
- `packages/mvc_framework/lib/src/abstract_model.dart`, `model_event.dart`.

## Step 2: Replace the whole content of `lib/src/model/fillinblank/fill_in_blank_model.dart` with:
```dart
import 'dart:math';

import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';

import 'answer_checker.dart';

/// MVC Model managing interactive fill-in-the-blank exercise sessions.
///
/// Phase 6 rulings: FB1 (one event per successful mutation), FB2/FB2r
/// (injected, shuffled word bank), FB3/FB3p (bank bookkeeping, first empty
/// slot), FB4 (reset restores bank), FB5/K3 (preconditions), FB6/K2 (locked
/// after submit), FB7, FB13, FB14, K1, K5, K6.
class FillInBlankModel extends AbstractModel {
  /// The active sentence completion exercise loaded for this session.
  FillInBlankExercise? _exercise;

  /// Map of slot indices to currently placed word bank tiles.
  final Map<int, WordTile> _placedTiles = <int, WordTile>{};

  /// The loaded word bank, shuffled once on load (FB2r).
  List<WordTile> _bank = <WordTile>[];

  /// Answer checking engine used to validate sentence completions.
  final AnswerChecker _answerChecker;

  /// Indicates whether the active placement has been submitted and evaluated.
  bool _isEvaluated = false;

  /// Indicates whether the evaluated placement was correct.
  bool _isCorrect = false;

  /// Per-slot evaluation results from the last submit (FB13).
  Map<int, bool> _slotResults = const <int, bool>{};

  /// Correct sentence after an incorrect submit (FB14).
  String? _correctSentence;

  /// Random source used to shuffle the word bank on load (FB2r).
  final Random _random;

  /// Creates a [FillInBlankModel] with the required [_answerChecker].
  ///
  /// [random] is injectable so tests can shuffle deterministically (FB2r).
  FillInBlankModel(this._answerChecker, {Random? random})
      : _random = random ?? Random();

  /// Loads [exercise] into the active session.
  ///
  /// The contract carries no word bank, so tiles (correct answers plus
  /// distractors) are supplied via [wordBank] (FB2) and shuffled on load (FB2r).
  void loadExercise(
    FillInBlankExercise exercise, {
    List<WordTile> wordBank = const <WordTile>[],
  }) {
    _exercise = exercise;
    _bank = List<WordTile>.of(wordBank)..shuffle(_random);
    _placedTiles.clear();
    _clearEvaluation();
    _notify('loadExercise');
  }

  /// Places [tile] into the specified [slotIndex].
  ///
  /// [slotIndex] is a zero-based index into the exercise's sentence blanks
  /// (not Blank.position).
  ///
  /// Throws [StateError] before load or after submit, [RangeError] for an
  /// invalid slot, [ArgumentError] if [tile] (by id) is already placed, and
  /// [SlotOccupiedException] if [slotIndex] already contains a tile.
  void placeTile(WordTile tile, int slotIndex) {
    _requireEditable('placeTile');
    _requireSlotInRange(slotIndex);
    _requireNotPlaced(tile);
    if (_placedTiles.containsKey(slotIndex)) {
      throw SlotOccupiedException(
        slotIndex,
        'Slot $slotIndex is already occupied.',
      );
    }
    _placedTiles[slotIndex] = tile;
    _notify('placeTile');
  }

  /// Places [tile] into the first empty slot and returns that slot index (FB3p).
  ///
  /// Throws [StateError] before load, after submit, or when no slot is empty,
  /// and [ArgumentError] if [tile] (by id) is already placed.
  int placeInFirstEmptySlot(WordTile tile) {
    final exercise = _requireEditable('placeInFirstEmptySlot');
    final slotCount = exercise.sentence.blanks.length;
    var target = -1;
    for (var i = 0; i < slotCount; i++) {
      if (!_placedTiles.containsKey(i)) {
        target = i;
        break;
      }
    }
    if (target < 0) {
      throw StateError('placeInFirstEmptySlot: every slot is already filled.');
    }
    _requireNotPlaced(tile);
    _placedTiles[target] = tile;
    _notify('placeInFirstEmptySlot');
    return target;
  }

  /// Removes the tile residing in [slotIndex], returning it to the word bank.
  ///
  /// Removing an empty in-range slot is a no-op without an event (K1).
  void removeTile(int slotIndex) {
    _requireEditable('removeTile');
    _requireSlotInRange(slotIndex);
    if (_placedTiles.remove(slotIndex) == null) {
      return;
    }
    _notify('removeTile');
  }

  /// Submits the current placement for evaluation.
  ///
  /// Tile text is compared to each blank's correct answer or accepted
  /// alternatives after trimming and lowercasing. Every slot is evaluated.
  ///
  /// Throws [StateError] before load or if already submitted (K2), and
  /// [IncompleteSentenceException] if one or more blank slots remain unfilled.
  bool submit() {
    final exercise = _requireEditable('submit');
    final blanks = exercise.sentence.blanks;
    var emptyCount = 0;
    for (var i = 0; i < blanks.length; i++) {
      if (!_placedTiles.containsKey(i)) {
        emptyCount++;
      }
    }
    if (emptyCount > 0) {
      throw IncompleteSentenceException(
        emptyCount,
        'Sentence is incomplete: $emptyCount slot(s) unfilled.',
      );
    }

    final results = <int, bool>{};
    for (var i = 0; i < blanks.length; i++) {
      results[i] = _answerChecker.compare(_placedTiles[i]!.text, blanks[i]);
    }
    _slotResults = Map<int, bool>.unmodifiable(results);
    _isCorrect = results.values.every((bool ok) => ok);
    _isEvaluated = true;
    _correctSentence = _isCorrect ? null : _buildCorrectSentence(exercise);
    _notify('submit');
    return _isCorrect;
  }

  /// Resets the current exercise to its initial unplaced state (FB4).
  ///
  /// Restores the full shuffled word bank and clears the evaluation.
  /// Throws [StateError] before load.
  void reset() {
    _requireLoaded('reset');
    _placedTiles.clear();
    _clearEvaluation();
    _notify('reset');
  }

  /// Returns whether the exercise has been submitted and evaluated.
  bool isEvaluated() {
    return _isEvaluated;
  }

  /// Returns whether the submitted evaluation was correct.
  bool isCorrect() {
    return _isCorrect;
  }

  /// Returns a map of slot index to placed [WordTile].
  Map<int, WordTile> getPlacedTiles() {
    return Map<int, WordTile>.unmodifiable(_placedTiles);
  }

  /// Returns the word bank tiles not currently placed, in shuffled bank order.
  List<WordTile> getAvailableTiles() {
    final placedIds = _placedTiles.values.map((WordTile t) => t.id).toSet();
    return List<WordTile>.unmodifiable(
      _bank.where((WordTile t) => !placedIds.contains(t.id)),
    );
  }

  /// Returns the loaded exercise, or null before [loadExercise] (FB7).
  FillInBlankExercise? getExercise() {
    return _exercise;
  }

  /// Per-slot evaluation results keyed by slot index; empty before submit (FB13).
  Map<int, bool> getSlotResults() {
    return _slotResults;
  }

  /// Correct sentence after an incorrect submit, otherwise null (FB14).
  String? getCorrectSentence() {
    return _correctSentence;
  }

  FillInBlankExercise _requireLoaded(String action) {
    final exercise = _exercise;
    if (exercise == null) {
      throw StateError('$action: no exercise loaded; call loadExercise first.');
    }
    return exercise;
  }

  FillInBlankExercise _requireEditable(String action) {
    final exercise = _requireLoaded(action);
    if (_isEvaluated) {
      throw StateError(
        '$action: exercise already submitted; call reset or loadExercise.',
      );
    }
    return exercise;
  }

  void _requireSlotInRange(int slotIndex) {
    final slotCount = _exercise!.sentence.blanks.length;
    if (slotIndex < 0 || slotIndex >= slotCount) {
      throw RangeError.range(slotIndex, 0, slotCount - 1, 'slotIndex');
    }
  }

  void _requireNotPlaced(WordTile tile) {
    final alreadyPlaced = _placedTiles.values.any(
      (WordTile t) => t.id == tile.id,
    );
    if (alreadyPlaced) {
      throw ArgumentError.value(
        tile.id,
        'tile',
        'A tile with this id is already placed.',
      );
    }
  }

  void _clearEvaluation() {
    _isEvaluated = false;
    _isCorrect = false;
    _slotResults = const <int, bool>{};
    _correctSentence = null;
  }

  String _buildCorrectSentence(FillInBlankExercise exercise) {
    final tokens = exercise.sentence.text.split(' ');
    for (final blank in exercise.sentence.blanks) {
      if (blank.position >= 0 && blank.position < tokens.length) {
        tokens[blank.position] = blank.correctAnswer;
      }
    }
    return tokens.join(' ');
  }

  void _notify(String message) {
    notifyChanged(ModelEvent(source: this, message: message));
  }
}
```

## Step 3: Verification
```bash
dart format lib/src/model/fillinblank/fill_in_blank_model.dart
flutter analyze lib/src/model/fillinblank/fill_in_blank_model.dart
flutter test test/unit/model/fillinblank/
flutter test test/unit/controller/fill_in_blank_controller_test.dart
./scripts/run_verify.sh
```
Confirm: analysis clean; 47 + 25 model tests and 18 controller tests pass; run_verify passes all 6 gates.
If a test fails, fix ONLY the model file without changing its public API; never touch tests. If a test cannot pass without changing a test, another file or the public API, STOP and report it.

### CRITICAL REQUIREMENTS ###
Do NOT touch test files, scripts, the contract, answer_checker.dart or the controller.
Do NOT run git add / git commit / freeze_tests.sh.
Report: "GREEN MODEL COMPLETE: 47/47 session + 25/25 evaluation + 18/18 controller tests pass; run_verify 6/6. Awaiting human review."
### CRITICAL REQUIREMENTS ###
