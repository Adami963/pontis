import 'package:pontis/src/contract/domain_contract.dart';

/// Curriculum study class for pronunciation assessment exercises.
class PronunciationClass extends StudyClass {
  /// The collection of pronunciation exercises in this study class.
  final List<PronunciationExercise> exercises;

  /// Creates a [PronunciationClass].
  const PronunciationClass({
    required super.title,
    required super.order,
    required this.exercises,
  }) : super(classType: 'pronunciation');

  /// Records and evaluates a learner pronunciation attempt.
  PronunciationResult recordAttempt() {
    throw UnimplementedError('Pending implementation.');
  }

  @override
  void start() {
    throw UnimplementedError('Pending implementation.');
  }

  @override
  bool isComplete() {
    throw UnimplementedError('Pending implementation.');
  }
}
