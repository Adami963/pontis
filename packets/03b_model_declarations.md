# PACKET 03B: Incremental Declarations with Dartdoc & Throwing Stubs (Course Step 3)

### CRITICAL REQUIREMENTS ###
You are an expert Dart software engineer operating under Fedora Linux.
Strictly adhere to `AGENTS.md` and `reports/uml/pontis_domain_model.puml` as the authoritative specification.
Do NOT modify `lib/src/contract/domain_contract.dart` under any circumstances.
Do NOT write functional business logic. Every non-abstract method body MUST be `throw UnimplementedError('Pending implementation.');` (constructors may initialize fields).
Declare ALL class attributes, constructors, and method signatures matching `reports/uml/pontis_domain_model.puml`.
Provide comprehensive `///` dartdoc comments on every class, field, constructor, and method, including `/// Throws [ExceptionClass] if <condition>.` on all 15 throwing operations per `AGENTS.md` §7.
Model layer (`lib/src/model/**`) MUST remain 100% pure Dart: ZERO `dart:ui`, `package:flutter`, `package:supabase_flutter`, or `package:sqflite` imports.
Zero client-side Azure Speech API keys or credentials anywhere.
Ensure the project compiles at every stage (`flutter analyze` returns zero errors and zero warnings).
### CRITICAL REQUIREMENTS ###

## Step 1: Curriculum & Flashcard/FSRS Declarations
1. `lib/src/model/curriculum/flashcard_class.dart`:
   - `class FlashcardClass extends StudyClass`
   - Field: `final List<Flashcard> cards;`
   - Constructor: `const FlashcardClass({required super.title, required super.order, required this.cards}) : super(classType: 'flashcard');`
   - Methods (throwing `UnimplementedError`): `void rateCard(Flashcard card, Rating rating)`, `@override void start()`, `@override bool isComplete()`.
2. `lib/src/model/curriculum/fill_in_blank_class.dart`:
   - `class FillInBlankClass extends StudyClass`
   - Field: `final List<FillInBlankExercise> exercises;`
   - Constructor: `const FillInBlankClass({required super.title, required super.order, required this.exercises}) : super(classType: 'fillInBlank');`
   - Methods (throwing `UnimplementedError`): `bool submitAnswer(String answer)`, `@override void start()`, `@override bool isComplete()`.
3. `lib/src/model/curriculum/pronunciation_class.dart`:
   - `class PronunciationClass extends StudyClass`
   - Field: `final List<PronunciationExercise> exercises;`
   - Constructor: `const PronunciationClass({required super.title, required super.order, required this.exercises}) : super(classType: 'pronunciation');`
   - Methods (throwing `UnimplementedError`): `PronunciationResult recordAttempt()`, `@override void start()`, `@override bool isComplete()`.
4. `lib/src/model/flashcard/fsrs_scheduler.dart`:
   - `class FSRSScheduler`
   - Constructor: `FSRSScheduler();`
   - Methods (throwing `UnimplementedError`):
     - `CardReview schedule(CardReview review, Rating rating)` with `/// Throws [CardSchedulingException] if [review] parameters or [rating] are invalid.`
     - `List<Flashcard> getDueCards(String userId)`
5. `lib/src/model/flashcard/flashcard_model.dart`:
   - `class FlashcardModel extends AbstractModel`
   - Private fields: `final FSRSScheduler _scheduler;`, `List<Flashcard> _cards = <Flashcard>[];`, `int _currentIndex = 0;`, `bool _isFlipped = false;`
   - Constructor: `FlashcardModel(this._scheduler);`
   - Methods (throwing `UnimplementedError`):
     - `void loadCards(List<Flashcard> cards)`
     - `void flipCard()`
     - `void rateCurrentCard(Rating rating)` with `/// Throws [CardSchedulingException] if no active card is loaded or scheduling fails.`
     - `void shuffleCards()`
     - `List<Flashcard> getDueCards(String userId)`
     - `Flashcard? getCurrentCard()`
     - `int getRemainingCount()`
     - `bool isFlipped()`

## Step 2: Fill-in-the-Blank & Pronunciation Declarations
1. `lib/src/model/fillinblank/answer_checker.dart`:
   - `class AnswerChecker`
   - Constructor: `AnswerChecker();`
   - Methods (throwing `UnimplementedError`): `String normalize(String input)`, `bool compare(String input, Blank blank)`.
2. `lib/src/model/fillinblank/fill_in_blank_model.dart`:
   - `class FillInBlankModel extends AbstractModel`
   - Private fields: `FillInBlankExercise? _exercise;`, `final Map<int, WordTile> _placedTiles = <int, WordTile>{};`, `List<WordTile> _availableTiles = <WordTile>[];`, `final AnswerChecker _answerChecker;`, `bool _isEvaluated = false;`, `bool _isCorrect = false;`
   - Constructor: `FillInBlankModel(this._answerChecker);`
   - Methods (throwing `UnimplementedError`):
     - `void loadExercise(FillInBlankExercise exercise)`
     - `void placeTile(WordTile tile, int slotIndex)` with `/// Throws [SlotOccupiedException] if [slotIndex] already contains a tile.`
     - `void removeTile(int slotIndex)`
     - `bool submit()` with `/// Throws [IncompleteSentenceException] if one or more blank slots remain unfilled.`
     - `void reset()`
     - `bool isEvaluated()`
     - `bool isCorrect()`
     - `Map<int, WordTile> getPlacedTiles()`
     - `List<WordTile> getAvailableTiles()`
3. `lib/src/model/pronunciation/speech_recognizer.dart`:
   - `abstract interface class SpeechRecognizer`
   - Method: `String transcribe(Object audio);` with `/// Throws [ModelInitializationException] if the speech recognition model is not initialized.`
4. `lib/src/model/pronunciation/vosk_recognizer.dart`:
   - `class VoskRecognizer implements SpeechRecognizer`
   - Field: `final String _modelPath;`
   - Constructor: `VoskRecognizer(this._modelPath);`
   - Method (throwing `UnimplementedError`): `@override String transcribe(Object audio)` with `/// Throws [ModelInitializationException] if the Vosk model at [_modelPath] fails to load.`
5. `lib/src/model/pronunciation/whisper_recognizer.dart`:
   - `class WhisperRecognizer implements SpeechRecognizer`
   - Field: `final String _modelPath;`
   - Constructor: `WhisperRecognizer(this._modelPath);`
   - Method (throwing `UnimplementedError`): `@override String transcribe(Object audio)` with `/// Throws [ModelInitializationException] if the Whisper model at [_modelPath] fails to load.`
6. `lib/src/model/pronunciation/azure_pronunciation_assessor.dart`:
   - `class AzurePronunciationAssessor`
   - Field: `final String _edgeFunctionEndpoint;` (Supabase Edge Function URL only; zero client keys)
   - Constructor: `AzurePronunciationAssessor(this._edgeFunctionEndpoint);`
   - Method (throwing `UnimplementedError`): `PronunciationResult assess(Object audio, String referenceText)`
7. `lib/src/model/pronunciation/speech_evaluation_model.dart`:
   - `class SpeechEvaluationModel extends AbstractModel`
   - Private fields: `PronunciationExercise? _currentExercise;`, `final SpeechRecognizer _speechRecognizer;`, `final AzurePronunciationAssessor _azureAssessor;`, `bool _isRecording = false;`, `PronunciationResult? _lastResult;`
   - Constructor: `SpeechEvaluationModel(this._speechRecognizer, this._azureAssessor);`
   - Methods (throwing `UnimplementedError`):
     - `void loadExercise(PronunciationExercise exercise)`
     - `void startRecording()` with `/// Throws [AudioHardwareException] if microphone access fails or permission is denied.`
     - `void stopRecording()`
     - `PronunciationResult evaluateSpeech(Object audio)` with `/// Throws [ModelInitializationException] if the speech recognizer is not ready.`
     - `bool isRecording()`
     - `PronunciationResult? getLastResult()`

## Step 3: Module Test, Auth, Onboarding & Progress Declarations
1. `lib/src/model/test/test_scoring_model.dart`:
   - `class TestScoringModel extends AbstractModel`
   - Private fields: `Test? _currentTest;`, `TestAttempt? _currentAttempt;`, `int _currentQuestionIndex = 0;`, `AnswerOption? _selectedOption;`
   - Constructor: `TestScoringModel();`
   - Methods (throwing `UnimplementedError`):
     - `void startTest(Test test, String userId)` with `/// Throws [PrerequisiteNotMetException] if required module lessons are incomplete.`
     - `void selectOption(AnswerOption option)`
     - `bool submitCurrentAnswer()`
     - `void nextQuestion()`
     - `TestAttempt finishTest()`
     - `int getScore()`
     - `Question? getCurrentQuestion()`
     - `int getCurrentQuestionIndex()`
2. `lib/src/model/auth/auth_service.dart`:
   - `class AuthService`
   - Constructor: `AuthService();`
   - Methods (throwing `UnimplementedError`):
     - `User signUp(String email, String password)`
     - `Session signIn(String email, String password)` with `/// Throws [AuthenticationFailedException] if credentials are invalid or rejected.`
     - `void signOut()`
     - `void resetPassword(String email)`
3. `lib/src/model/auth/account_deletion_service.dart`:
   - `class AccountDeletionService`
   - Constructor: `AccountDeletionService();`
   - Methods (throwing `UnimplementedError`): `void requestDeletion(String userId)`, `void confirmDeletion(String userId)`, `void deleteUserData(String userId)`.
4. `lib/src/model/auth/auth_session_model.dart`:
   - `class AuthSessionModel extends AbstractModel`
   - Private fields: `final AuthService _authService;`, `final AccountDeletionService _deletionService;`, `User? _currentUser;`, `Session? _currentSession;`
   - Constructor: `AuthSessionModel(this._authService, this._deletionService);`
   - Methods (throwing `UnimplementedError`):
     - `User signUp(String email, String password)`
     - `Session signIn(String email, String password)` with `/// Throws [AuthenticationFailedException] if credentials are invalid or rejected.`
     - `void signOut()`
     - `void resetPassword(String email)`
     - `void requestAccountDeletion()`
     - `void confirmAccountDeletion()`
     - `User? getCurrentUser()`
     - `Session? getCurrentSession()`
     - `bool isAuthenticated()`
5. `lib/src/model/onboarding/onboarding_flow.dart`:
   - `class OnboardingFlow`
   - Field: `int currentStep;`
   - Constructor: `OnboardingFlow({this.currentStep = 0});`
   - Methods (throwing `UnimplementedError`): `void next()`, `void back()`, `void complete()`.
6. `lib/src/model/onboarding/onboarding_model.dart`:
   - `class OnboardingModel extends AbstractModel`
   - Private fields: `final OnboardingFlow _flow;`, `UserPreferences _preferences;`
   - Constructor: `OnboardingModel(this._flow, this._preferences);`
   - Methods (throwing `UnimplementedError`): `void nextStep()`, `void previousStep()`, `void selectLanguage(String code)`, `void setExperienceLevel(String level)`, `void completeOnboarding()`, `int getCurrentStep()`, `UserPreferences getPreferences()`, `bool isCompleted()`.
7. `lib/src/model/progress/progress_report.dart`:
   - `class ProgressReport`
   - Constructor: `ProgressReport();`
   - Methods (throwing `UnimplementedError`): `void generate(String userId)`, `String getSummary()`.
8. `lib/src/model/progress/completion_rules_engine.dart`:
   - `class CompletionRulesEngine`
   - Constructor: `CompletionRulesEngine();`
   - Methods (throwing `UnimplementedError`): `bool isFlashcardClassComplete(int ratingsCount, int totalCards)`, `bool isFillInBlankClassComplete(int submittedCount, int totalExercises)`, `bool isPronunciationClassComplete(int evaluatedCount, int totalPhrases)`, `bool isLessonComplete(bool classesComplete)`, `bool isModuleComplete(bool testPassed)`.
9. `lib/src/model/progress/sync_queue_manager.dart`:
   - `class SyncQueueManager`
   - Private field: `final List<SyncQueueItem> _queue = <SyncQueueItem>[];`
   - Constructor: `SyncQueueManager();`
   - Methods (throwing `UnimplementedError`):
     - `void enqueue(SyncQueueItem item)`
     - `void flushQueue()` with `/// Throws [SyncNetworkException] if remote synchronization fails while flushing queued items.`
     - `List<SyncQueueItem> getPendingItems()`
10. `lib/src/model/progress/user_progress_model.dart`:
    - `class UserProgressModel extends AbstractModel`
    - Private fields: `UserProgress? _userProgress;`, `final CompletionRulesEngine _rulesEngine;`, `final SyncQueueManager _syncQueueManager;`
    - Constructor: `UserProgressModel(this._rulesEngine, this._syncQueueManager);`
    - Methods (throwing `UnimplementedError`):
      - `void loadProgress(String userId)`
      - `void markClassComplete(String classId)`
      - `void recordTestAttempt(TestAttempt attempt)`
      - `double getOverallPercent()`
      - `ModuleCompletion? getModuleProgress(String moduleId)`
      - `void syncPendingProgress()` with `/// Throws [SyncNetworkException] if remote synchronization fails.`
      - `UserProgress? getUserProgress()`

## Step 4: Data, Audio, Controller, View, and Entrypoint Declarations
Ensure all files in `lib/src/data/`, `lib/src/audio/`, `lib/src/controller/`, `lib/src/view/`, and `lib/src/entrypoint/` also have full `///` dartdoc comments, UML-matching fields/constructors/method signatures, and `throw UnimplementedError('Pending implementation.');` bodies (including `AudioRecorder.startRecording()` annotated with `/// Throws [AudioHardwareException] if microphone capture cannot be started.`). Avoid any unused private field lint warnings (`unused_field`) by either exposing them via the UML methods/getters or referencing them cleanly without implementing business logic.

## Step 5: Verification
Run static analysis:
```bash
flutter analyze



Confirm zero errors and zero warnings.

### CRITICAL REQUIREMENTS

Do NOT modify `lib/src/contract/domain_contract.dart`.
Do NOT write concrete business logic.
Do NOT run `git commit`.
Pause execution and wait for human review.

### CRITICAL REQUIREMENTS

