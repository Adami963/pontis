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
  void loadExercise(FillInBlankExercise exercise) {
    _exercise = exercise;
    throw UnimplementedError('Pending implementation.');
  }

  /// Places [tile] into the specified [slotIndex].
  ///
  /// Throws [SlotOccupiedException] if [slotIndex] already contains a tile.
  void placeTile(WordTile tile, int slotIndex) {
    _placedTiles[slotIndex] = tile;
    throw UnimplementedError('Pending implementation.');
  }

  /// Removes the tile residing in [slotIndex].
  void removeTile(int slotIndex) {
    _placedTiles.remove(slotIndex);
    throw UnimplementedError('Pending implementation.');
  }

  /// Submits the current placement for evaluation.
  ///
  /// Throws [IncompleteSentenceException] if one or more blank slots remain unfilled.
  bool submit() {
    _answerChecker;
    _isEvaluated = true;
    _isCorrect = false;
    throw UnimplementedError('Pending implementation.');
  }

  /// Resets the current exercise to its initial unplaced state.
  void reset() {
    _exercise;
    _availableTiles = <WordTile>[];
    _isEvaluated = false;
    _isCorrect = false;
    throw UnimplementedError('Pending implementation.');
  }

  /// Returns whether the exercise has been submitted and evaluated.
  bool isEvaluated() {
    _isEvaluated;
    throw UnimplementedError('Pending implementation.');
  }

  /// Returns whether the submitted evaluation was correct.
  bool isCorrect() {
    _isCorrect;
    throw UnimplementedError('Pending implementation.');
  }

  /// Returns a map of slot index to placed [WordTile].
  Map<int, WordTile> getPlacedTiles() {
    _placedTiles;
    throw UnimplementedError('Pending implementation.');
  }

  /// Returns the list of tiles available to be placed.
  List<WordTile> getAvailableTiles() {
    _availableTiles;
    throw UnimplementedError('Pending implementation.');
  }
}
