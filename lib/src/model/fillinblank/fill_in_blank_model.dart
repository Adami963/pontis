import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'answer_checker.dart';
import 'dart:math';

/// MVC Model managing interactive fill-in-the-blank exercise sessions.
class FillInBlankModel extends AbstractModel {
  /// The active sentence completion exercise loaded for this session.
  FillInBlankExercise? _exercise;

  /// Map of slot indices to currently placed word bank tiles.
  final Map<int, WordTile> _placedTiles = <int, WordTile>{};

  /// List of word bank tiles currently available for placement.
  List<WordTile> _availableTiles = <WordTile>[];

  /// Answer checking engine used to validate sentence completions.
  final AnswerChecker _answerChecker;

  /// Indicates whether the active placement has been submitted and evaluated.
  bool _isEvaluated = false;

  /// Indicates whether the evaluated placement was correct.
  bool _isCorrect = false;

  /// Random source used to shuffle the word bank on load (FB2r).
  final Random _random;

  /// Creates a [FillInBlankModel]; [random] is injectable for deterministic tests.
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
    _placedTiles.clear();
    _availableTiles = <WordTile>[];
    _isEvaluated = false;
    _isCorrect = false;
  }

  /// Places [tile] into the specified [slotIndex].
  ///
  /// [slotIndex] is a zero-based index into the exercise's sentence blanks
  /// (not Blank.position).
  ///
  /// Throws [SlotOccupiedException] if [slotIndex] already contains a tile.
  void placeTile(WordTile tile, int slotIndex) {
    if (_placedTiles.containsKey(slotIndex)) {
      throw SlotOccupiedException(
        slotIndex,
        'Slot $slotIndex is already occupied.',
      );
    }
    _placedTiles[slotIndex] = tile;
  }

  /// Removes the tile residing in [slotIndex].
  void removeTile(int slotIndex) {
    _placedTiles.remove(slotIndex);
  }

  /// Submits the current placement for evaluation.
  ///
  /// Tile text is compared to each blank's correct answer or accepted
  /// alternatives after trimming and lowercasing.
  ///
  /// Throws [IncompleteSentenceException] if one or more blank slots remain unfilled.
  bool submit() {
    final blanks = _exercise!.sentence.blanks;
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

    var allCorrect = true;
    for (var i = 0; i < blanks.length; i++) {
      final tile = _placedTiles[i]!;
      if (!_answerChecker.compare(tile.text, blanks[i])) {
        allCorrect = false;
        break;
      }
    }

    _isCorrect = allCorrect;
    _isEvaluated = true;
    return _isCorrect;
  }

  /// Resets the current exercise to its initial unplaced state.
  void reset() {
    _placedTiles.clear();
    _availableTiles = <WordTile>[];
    _isEvaluated = false;
    _isCorrect = false;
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

  /// Returns the list of tiles available to be placed.
  List<WordTile> getAvailableTiles() {
    return List<WordTile>.unmodifiable(_availableTiles);
  }

  /// Places [tile] into the first empty slot and returns that slot index (FB3p).
  int placeInFirstEmptySlot(WordTile tile) {
    _random;
    throw UnimplementedError('Pending implementation (C2-1 skeleton).');
  }

  /// Returns the loaded exercise, or null before [loadExercise] (FB7).
  FillInBlankExercise? getExercise() {
    throw UnimplementedError('Pending implementation (C2-1 skeleton).');
  }

  /// Per-slot evaluation results keyed by slot index; empty before submit (FB13).
  Map<int, bool> getSlotResults() {
    throw UnimplementedError('Pending implementation (C2-1 skeleton).');
  }

  /// Correct sentence after an incorrect submit, otherwise null (FB14).
  String? getCorrectSentence() {
    throw UnimplementedError('Pending implementation (C2-1 skeleton).');
  }
}
