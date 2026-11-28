/// Immutable curriculum structure used by `UserProgressModel` to evaluate
/// learner progress (Component 6 ruling P1).
///
/// The ratified domain contract's curriculum types carry no ids, so progress
/// tracking uses this outline instead. Value classes only: no logic. Ids must
/// be unique across the whole outline.
library;

/// One study class inside a lesson.
class OutlineClass {
  /// Unique class id.
  final String id;

  /// Class kind: 'flashcard', 'fillInBlank' or 'pronunciation'.
  final String classType;

  /// Number of items (cards, exercises or phrases) in the class.
  final int itemCount;

  /// Creates an [OutlineClass].
  const OutlineClass({
    required this.id,
    required this.classType,
    required this.itemCount,
  });
}

/// One lesson inside a module.
class OutlineLesson {
  /// Unique lesson id.
  final String id;

  /// Classes in this lesson, in order.
  final List<OutlineClass> classes;

  /// Creates an [OutlineLesson].
  const OutlineLesson({
    required this.id,
    required this.classes,
  });
}

/// One module of a language curriculum.
class OutlineModule {
  /// Unique module id.
  final String id;

  /// Language code of the module (e.g. 'es').
  final String languageCode;

  /// Display title of the module.
  final String title;

  /// Id of the end-of-module test.
  final String testId;

  /// Lessons in this module, in order.
  final List<OutlineLesson> lessons;

  /// Creates an [OutlineModule].
  const OutlineModule({
    required this.id,
    required this.languageCode,
    required this.title,
    required this.testId,
    required this.lessons,
  });
}

/// The full curriculum outline across all languages.
class CurriculumOutline {
  /// Modules across all languages, in order.
  final List<OutlineModule> modules;

  /// Creates a [CurriculumOutline].
  const CurriculumOutline({required this.modules});
}
