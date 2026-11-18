import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'answer_checker.dart';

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

  /// Creates a [FillInBlankModel] with the required [_answerChecker].
  FillInBlankModel(this._answerChecker);

  /// Loads [exercise] into the active session.
  ///
  /// Open contract issue: FillInBlankExercise carries no word bank tile list or
  /// distractors, so no bank is generated here. Resolve before the controller
  /// layer is built.
  void loadExercise(FillInBlankExercise exercise) {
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
}
