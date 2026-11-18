import 'package:pontis/src/contract/domain_contract.dart';

/// Evaluates and normalizes text input against blank slots.
class AnswerChecker {
  /// Creates an [AnswerChecker].
  AnswerChecker();

  /// Normalizes [input] string by trimming and lowercasing.
  String normalize(String input) {
    return input.trim().toLowerCase();
  }

  /// Compares normalized [input] against the target [blank] slot.
  ///
  /// Tile text is compared to each blank's correct answer or accepted
  /// alternatives after trimming and lowercasing.
  bool compare(String input, Blank blank) {
    final normalizedInput = normalize(input);
    if (normalizedInput == normalize(blank.correctAnswer)) {
      return true;
    }
    for (final alt in blank.acceptedAlternatives) {
      if (normalizedInput == normalize(alt)) {
        return true;
      }
    }
    return false;
  }
}
