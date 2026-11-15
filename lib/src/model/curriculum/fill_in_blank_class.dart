import 'package:pontis/src/contract/domain_contract.dart';

/// Curriculum study class presenting fill-in-the-blank sentence completion exercises.
class FillInBlankClass extends StudyClass {
  /// The collection of exercises in this study class.
  final List<FillInBlankExercise> exercises;

  /// Creates a [FillInBlankClass].
  const FillInBlankClass({
    required super.title,
    required super.order,
    required this.exercises,
  }) : super(classType: 'fillInBlank');

  /// Submits an [answer] for the active exercise and returns whether it is correct.
  bool submitAnswer(String answer) {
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
