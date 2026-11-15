// lib/src/contract/domain_contract.dart
// -----------------------------------------------------------------------------
// PONTIS DOMAIN CONTRACT — SINGLE SOURCE OF TRUTH
// RATIFIED BY HUMAN TEAM — AGENTS SHALL NEVER MODIFY THIS FILE
// Reconciled against reports/uml/pontis_domain_model.puml (commit 875bdfd)
// -----------------------------------------------------------------------------

// =============================================================================
// 1. CURRICULUM HIERARCHY TYPES (pontis::model::curriculum)
// =============================================================================

/// Represents a supported target language in the Pontis curriculum.
class Language {
  final String name;
  final String code;

  const Language({
    required this.name,
    required this.code,
  });
}

/// Represents one of the three ordered curriculum modules (Introduction,
/// Navigation, Business) within a [Language].
class Module {
  final String title;
  final int order;

  const Module({
    required this.title,
    required this.order,
  });
}

/// Represents an ordered lesson within a [Module].
class Lesson {
  final String title;
  final int order;

  const Lesson({
    required this.title,
    required this.order,
  });
}

/// Abstract exercise unit within a [Lesson] (named [StudyClass] to avoid
/// colliding with Dart's reserved `class` keyword).
abstract class StudyClass {
  final String title;
  final int order;
  final String classType;

  const StudyClass({
    required this.title,
    required this.order,
    required this.classType,
  });

  /// Starts or initializes this study class session.
  void start();

  /// Returns `true` when all completion rules for this class are satisfied.
  bool isComplete();
}

// =============================================================================
// 2. FLASHCARD & FSRS SPACING TYPES (pontis::model::flashcard)
// =============================================================================

/// Self-reported recall rating for FSRS spaced repetition scheduling.
enum Rating {
  again,
  hard,
  good,
  easy,
}

/// Immutable vocabulary or phrase flashcard item.
class Flashcard {
  final String id;
  final String frontText;
  final String backText;
  final String audioUrl;

  const Flashcard({
    required this.id,
    required this.frontText,
    required this.backText,
    required this.audioUrl,
  });
}

/// Persisted FSRS scheduling state and review record for a [Flashcard].
class CardReview {
  final String cardId;
  final DateTime reviewedAt;
  final Rating rating;
  final double stability;
  final double difficulty;
  final DateTime dueDate;

  const CardReview({
    required this.cardId,
    required this.reviewedAt,
    required this.rating,
    required this.stability,
    required this.difficulty,
    required this.dueDate,
  });
}

// =============================================================================
// 3. FILL-IN-THE-BLANK TYPES (pontis::model::fillinblank)
// =============================================================================

/// Represents a single missing-word slot inside a [Sentence].
class Blank {
  final int position;
  final String correctAnswer;
  final List<String> acceptedAlternatives;

  const Blank({
    required this.position,
    required this.correctAnswer,
    this.acceptedAlternatives = const <String>[],
  });
}

/// Target-language sentence containing one or more [Blank] slots.
class Sentence {
  final String text;
  final String translation;
  final String languageCode;
  final List<Blank> blanks;

  const Sentence({
    required this.text,
    required this.translation,
    required this.languageCode,
    this.blanks = const <Blank>[],
  });
}

/// Interactive word bank tile that can be placed into a blank slot.
class WordTile {
  final String id;
  final String text;
  final bool isDistractor;

  const WordTile({
    required this.id,
    required this.text,
    this.isDistractor = false,
  });
}

/// Fill-in-the-blank sentence completion exercise.
class FillInBlankExercise {
  final String id;
  final String prompt;
  final String hint;
  final Sentence sentence;

  const FillInBlankExercise({
    required this.id,
    required this.prompt,
    required this.hint,
    required this.sentence,
  });
}

// =============================================================================
// 4. PRONUNCIATION & MEDIA TYPES (pontis::model::pronunciation & media)
// =============================================================================

/// Result of evaluating a learner's spoken pronunciation attempt.
class PronunciationResult {
  final double score;
  final String recognizedText;
  final String feedback;
  final bool passed;

  const PronunciationResult({
    required this.score,
    required this.recognizedText,
    required this.feedback,
    required this.passed,
  });
}

/// Speaking prompt and reference audio for a pronunciation exercise.
class PronunciationExercise {
  final String phrase;
  final String referenceAudioUrl;

  const PronunciationExercise({
    required this.phrase,
    required this.referenceAudioUrl,
  });
}

/// Attribution source for open-licensed media and corpus sentences.
enum ContentSource {
  tatoeba,
  mozillaCommonVoice,
  wikimedia,
}

/// Reference audio asset with duration metadata.
class AudioClip {
  final String url;
  final int durationSeconds;
  final ContentSource source;

  const AudioClip({
    required this.url,
    required this.durationSeconds,
    this.source = ContentSource.mozillaCommonVoice,
  });
}

/// Visual illustration asset used in lessons and image-based test questions.
class ImageAsset {
  final String url;
  final String altText;
  final ContentSource source;

  const ImageAsset({
    required this.url,
    required this.altText,
    this.source = ContentSource.wikimedia,
  });
}

/// Core traveler phrase linking sentences, audio clips, and illustrations.
class Phrase {
  final String id;
  final String text;
  final String translation;
  final String languageCode;

  const Phrase({
    required this.id,
    required this.text,
    required this.translation,
    required this.languageCode,
  });
}

// =============================================================================
// 5. MODULE TEST TYPES (pontis::model::test)
// =============================================================================

/// Single multiple-choice option belonging to a [Question].
class AnswerOption {
  final String text;
  final bool isCorrect;

  const AnswerOption({
    required this.text,
    required this.isCorrect,
  });
}

/// Abstract multiple-choice question within a module [Test].
abstract class Question {
  final String id;
  final String prompt;
  final List<AnswerOption> options;

  const Question({
    required this.id,
    required this.prompt,
    required this.options,
  });

  /// Returns `true` if [option] is the correct answer for this question.
  bool checkAnswer(AnswerOption option) => option.isCorrect;
}

/// Multiple-choice question accompanied by an image prompt.
class ImageQuestion extends Question {
  final String imageUrl;

  const ImageQuestion({
    required super.id,
    required super.prompt,
    required super.options,
    required this.imageUrl,
  });
}

/// Multiple-choice question presenting a real-world travel scenario.
class SimulationQuestion extends Question {
  final String scenarioText;

  const SimulationQuestion({
    required super.id,
    required super.prompt,
    required super.options,
    required this.scenarioText,
  });
}

/// Multiple-choice listening comprehension question with an audio clip.
class AudioQuestion extends Question {
  final String audioUrl;

  const AudioQuestion({
    required super.id,
    required super.prompt,
    required super.options,
    required this.audioUrl,
  });
}

/// End-of-module competency assessment.
class Test {
  final String id;
  final String title;
  final int passingScore;
  final List<Question> questions;

  const Test({
    required this.id,
    required this.title,
    required this.passingScore,
    required this.questions,
  });

  /// Returns the ordered list of questions in this test.
  List<Question> getQuestions() => List<Question>.unmodifiable(questions);
}

/// Recorded learner attempt on a module [Test].
class TestAttempt {
  final String id;
  final String testId;
  final String userId;
  final DateTime startedAt;
  final int score;
  final bool passed;

  const TestAttempt({
    required this.id,
    required this.testId,
    required this.userId,
    required this.startedAt,
    required this.score,
    required this.passed,
  });
}

// =============================================================================
// 6. USER, AUTH & ONBOARDING TYPES (pontis::model::auth & onboarding)
// =============================================================================

/// Authenticated Pontis learner account.
class User {
  final String id;
  final String email;
  final String displayName;
  final DateTime createdAt;

  const User({
    required this.id,
    required this.email,
    required this.displayName,
    required this.createdAt,
  });
}

/// Active authentication session token and expiration timestamp.
class Session {
  final String token;
  final DateTime expiresAt;

  const Session({
    required this.token,
    required this.expiresAt,
  });

  /// Returns `true` if the session has not yet expired relative to [now].
  bool isValid({DateTime? now}) => (now ?? DateTime.now()).isBefore(expiresAt);
}

/// Learner's selected target language and self-reported experience level.
class UserPreferences {
  final String selectedLanguageCode;
  final String experienceLevel;

  const UserPreferences({
    required this.selectedLanguageCode,
    required this.experienceLevel,
  });
}

// =============================================================================
// 7. PROGRESSION & OFFLINE SYNC QUEUE TYPES (pontis::model::progress)
// =============================================================================

/// Completion status of an individual [StudyClass].
class ClassCompletion {
  final String classId;
  final bool isComplete;
  final DateTime completedAt;

  const ClassCompletion({
    required this.classId,
    required this.isComplete,
    required this.completedAt,
  });
}

/// Aggregated completion status of a [Lesson] and its child classes.
class LessonCompletion {
  final String lessonId;
  final bool isComplete;
  final List<ClassCompletion> classes;

  const LessonCompletion({
    required this.lessonId,
    required this.isComplete,
    this.classes = const <ClassCompletion>[],
  });
}

/// Best score and attempt count summary for a module [Test].
class TestResult {
  final String testId;
  final int bestScore;
  final int attempts;

  const TestResult({
    required this.testId,
    required this.bestScore,
    required this.attempts,
  });
}

/// Aggregated completion status for a [Module].
class ModuleCompletion {
  final String moduleId;
  final bool testPassed;
  final double percentComplete;
  final List<LessonCompletion> lessons;
  final TestResult? testResult;

  const ModuleCompletion({
    required this.moduleId,
    required this.testPassed,
    required this.percentComplete,
    this.lessons = const <LessonCompletion>[],
    this.testResult,
  });
}

/// Root progress snapshot for a learner across all modules.
class UserProgress {
  final String userId;
  final List<ModuleCompletion> moduleCompletions;

  const UserProgress({
    required this.userId,
    this.moduleCompletions = const <ModuleCompletion>[],
  });
}

/// Local persistence record representing a progress mutation.
class ProgressRecord {
  final String id;
  final String userId;
  final String entityId;
  final String entityType;
  final String status;
  final DateTime timestamp;

  const ProgressRecord({
    required this.id,
    required this.userId,
    required this.entityId,
    required this.entityType,
    required this.status,
    required this.timestamp,
  });
}

/// Queued offline progress mutation awaiting cloud synchronization.
class SyncQueueItem {
  final String id;
  final ProgressRecord record;
  final DateTime createdAt;
  final int retryCount;

  const SyncQueueItem({
    required this.id,
    required this.record,
    required this.createdAt,
    this.retryCount = 0,
  });
}

// =============================================================================
// 8. DOMAIN EXCEPTION DEFINITIONS (pontis::exceptions — AGENTS.md §7)
// =============================================================================

/// Base type for all Pontis domain exceptions.
abstract class PontisDomainException implements Exception {
  final String message;

  const PontisDomainException(this.message);

  @override
  String toString() => '$runtimeType: $message';
}

/// Thrown when FSRS spaced repetition scheduling encounters invalid state.
class CardSchedulingException extends PontisDomainException {
  const CardSchedulingException(super.message);
}

/// Thrown when attempting to place a [WordTile] into an occupied blank slot.
class SlotOccupiedException extends PontisDomainException {
  final int slotIndex;

  const SlotOccupiedException(this.slotIndex, String message) : super(message);
}

/// Thrown when submitting a fill-in-the-blank exercise with unfilled blanks.
class IncompleteSentenceException extends PontisDomainException {
  final int emptySlotsCount;

  const IncompleteSentenceException(this.emptySlotsCount, String message)
      : super(message);
}

/// Thrown when microphone capture fails or hardware permissions are denied.
class AudioHardwareException extends PontisDomainException {
  final String cause;

  const AudioHardwareException(this.cause) : super(cause);
}

/// Thrown when on-device speech recognition models fail to initialize.
class ModelInitializationException extends PontisDomainException {
  final String modelName;

  const ModelInitializationException(this.modelName, String message)
      : super(message);
}

/// Thrown when starting a module test before required lessons are complete.
class PrerequisiteNotMetException extends PontisDomainException {
  final String moduleId;
  final String uncompletedItem;

  const PrerequisiteNotMetException(this.moduleId, this.uncompletedItem)
      : super('Prerequisite not met for module $moduleId: $uncompletedItem');
}

/// Thrown when user sign-in or session validation fails.
class AuthenticationFailedException extends PontisDomainException {
  final String reason;

  const AuthenticationFailedException(this.reason) : super(reason);
}

/// Thrown when flushing offline progress records to Supabase fails.
class SyncNetworkException extends PontisDomainException {
  final String endpoint;

  const SyncNetworkException(this.endpoint, String message) : super(message);
}
