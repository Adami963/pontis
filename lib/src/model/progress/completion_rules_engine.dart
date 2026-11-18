/// Deterministic business rules engine evaluating curriculum completion criteria.
class CompletionRulesEngine {
  /// Creates a [CompletionRulesEngine].
  CompletionRulesEngine();

  /// Evaluates whether a flashcard class is complete based on review counts.
  ///
  /// [ratingsCount] is the number of DISTINCT cards that have received at least
  /// one rating, not the number of rating events (SRS-3.2.6.3-HCR-1).
  /// Behavior for zero totals, negative counts, or counts above the total is not
  /// specified by the SRS.
  bool isFlashcardClassComplete(int ratingsCount, int totalCards) {
    return ratingsCount >= totalCards;
  }

  /// Evaluates whether a fill-in-the-blank class is complete based on submission counts.
  ///
  /// [submittedCount] is the number of DISTINCT sentence exercises with a
  /// submitted answer (SRS-3.2.6.3-HCR-2).
  /// Behavior for zero totals, negative counts, or counts above the total is not
  /// specified by the SRS.
  bool isFillInBlankClassComplete(int submittedCount, int totalExercises) {
    return submittedCount >= totalExercises;
  }

  /// Evaluates whether a pronunciation class is complete based on evaluated phrase counts.
  ///
  /// [evaluatedCount] is the number of phrases passed PLUS the number of
  /// phrases skipped (SRS-3.2.6.3-HCR-3).
  /// Behavior for zero totals, negative counts, or counts above the total is not
  /// specified by the SRS.
  bool isPronunciationClassComplete(int evaluatedCount, int totalPhrases) {
    return evaluatedCount >= totalPhrases;
  }

  /// Evaluates whether a lesson is complete given its child [classesComplete] status.
  ///
  /// [classesComplete] is true only if every contained Class is complete (SRS-3.2.6.3-HCR-4).
  bool isLessonComplete(bool classesComplete) {
    return classesComplete;
  }

  /// Evaluates whether a module is complete given the end-of-module [testPassed] status.
  ///
  /// [testPassed] is true only if the Module Test was successfully completed (SRS-3.2.6.3-HCR-5).
  bool isModuleComplete(bool testPassed) {
    return testPassed;
  }
}
