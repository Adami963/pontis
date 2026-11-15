import 'package:pontis/src/contract/domain_contract.dart';

/// Evaluates and normalizes text input against blank slots.
class AnswerChecker {
  /// Creates an [AnswerChecker].
  AnswerChecker();

  /// Normalizes [input] string by trimming and lowercasing.
  String normalize(String input) {
    throw UnimplementedError('Pending implementation.');
  }

  /// Compares normalized [input] against the target [blank] slot.
  bool compare(String input, Blank blank) {
    throw UnimplementedError('Pending implementation.');
  }
}
