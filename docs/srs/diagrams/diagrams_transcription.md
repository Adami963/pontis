# Pontis SRS Section 5 — Verbatim Class Diagrams Transcription (Diagrams 1–13)

Source images: `docs/srs/diagrams/diagram_01.png` through `docs/srs/diagrams/diagram_13.png`.
Note: In Dart implementations, the domain entity `Class` (Diagrams 1–2) is named `StudyClass` to avoid colliding with the Dart `class` keyword (consistent with `Lesson.getClasses(): List<StudyClass>` in Diagram 1).

---

## DIAGRAM 1: Content Hierarchy (`diagram_01.png`)
- **Language**
  - Attributes: `+String name`, `+String code`
  - Operations: `+getModules() : List<Module>`
- **Module**
  - Attributes: `+String title`, `+int order`
  - Operations: `+getLessons() : List<Lesson>`
- **Lesson**
  - Attributes: `+String title`, `+int order`
  - Operations: `+getClasses() : List<StudyClass>`
- **Class** (modeled as `StudyClass` in Dart)
  - Attributes: `+String classType`, `+int order`
  - Operations: `+isComplete() : bool`
- **Test**
  - Attributes: `+String title`, `+int passingScore`
  - Operations: `+getQuestions() : List<Question>`
- **Relationships**:
  - `Language "1" *-- "3" Module : contains` (composition, exactly 3)
  - `Module "1" *-- "1..*" Lesson : contains` (composition)
  - `Module "1" *-- "1" Test : ends with` (composition)
  - `Lesson "1" *-- "1..*" Class : contains` (composition)

---

## DIAGRAM 2: Class Types — Inheritance (`diagram_02.png`)
- **`«abstract»` Class** (modeled as `StudyClass` in Dart)
  - Attributes: `+String title`, `+int order`
  - Operations: `+start() : void`, `+isComplete() : bool`
- **FlashcardClass** (`--|> Class`, generalization)
  - Attributes: `+List<Flashcard> cards`
  - Operations: `+rateCard(card, rating) : void`, `+isComplete() : bool`
- **FillInBlankClass** (`--|> Class`, generalization)
  - Attributes: `+List<FillInBlankExercise> exercises`
  - Operations: `+submitAnswer(answer) : bool`, `+isComplete() : bool`
- **PronunciationClass** (`--|> Class`, generalization)
  - Attributes: `+List<PronunciationExercise> exercises`
  - Operations: `+recordAttempt() : PronunciationResult`, `+isComplete() : bool`

---

## DIAGRAM 3: Flashcards & Spaced Repetition — FSRS (`diagram_03.png`)
- **FSRSScheduler**
  - Attributes: (none)
  - Operations: `+schedule(review, rating) : CardReview`, `+getDueCards(userId) : List<Flashcard>`
- **Flashcard**
  - Attributes: `+String id`, `+String frontText`, `+String backText`, `+String audioUrl`
  - Operations: (none)
- **CardReview**
  - Attributes: `+DateTime reviewedAt`, `+Rating rating`, `+float stability`, `+float difficulty`, `+DateTime dueDate`
  - Operations: (none)
- **`«enumeration»` Rating**
  - Literals: `Again`, `Hard`, `Good`, `Easy`
- **Relationships**:
  - `FSRSScheduler ..> Flashcard : schedules`
  - `FSRSScheduler ..> CardReview : creates`
  - `Flashcard "1" --> "0..*" CardReview : has reviews`
  - `CardReview --> Rating`

---

## DIAGRAM 4: Fill-in-the-Blank (`diagram_04.png`)
- **FillInBlankExercise**
  - Attributes: `+String id`, `+String prompt`, `+String hint`
  - Operations: `+checkAnswer(input) : bool`
- **Sentence**
  - Attributes: `+String text`, `+String translation`, `+String languageCode`
  - Operations: (none)
- **Blank**
  - Attributes: `+int position`, `+String correctAnswer`, `+List<String> acceptedAlternatives`
  - Operations: (none)
- **AnswerChecker**
  - Attributes: (none)
  - Operations: `+normalize(input) : String`, `+compare(input, blank) : bool`
- **Relationships**:
  - `FillInBlankExercise --> "1" Sentence : uses`
  - `FillInBlankExercise ..> AnswerChecker : validates with`
  - `Sentence "1" *-- "1..*" Blank : contains`

---

## DIAGRAM 5: Pronunciation & Speech Recognition (`diagram_05.png`)
- **PronunciationExercise**
  - Attributes: `+String phrase`, `+String referenceAudioUrl`
  - Operations: `+evaluate(audio) : PronunciationResult`
- **`«interface»` SpeechRecognizer**
  - Attributes: (none)
  - Operations: `+transcribe(audio) : String`
- **VoskRecognizer** (`..|> SpeechRecognizer`, realization)
  - Operations: `+transcribe(audio) : String`
- **WhisperRecognizer** (`..|> SpeechRecognizer`, realization)
  - Operations: `+transcribe(audio) : String`
- **AzurePronunciationAssessor**
  - Attributes: (none)
  - Operations: `+assess(audio, referenceText) : PronunciationResult`
- **PronunciationResult**
  - Attributes: `+float score`, `+String recognizedText`, `+String feedback`
  - Operations: (none)
- **Relationships**:
  - `PronunciationExercise --> SpeechRecognizer : uses`
  - `PronunciationExercise ..> PronunciationResult : produces`
  - `PronunciationExercise ..> AzurePronunciationAssessor : scores with`
  - `AzurePronunciationAssessor ..> PronunciationResult : returns`

---

## DIAGRAM 6: Tests & Question Types (`diagram_06.png`)
- **TestAttempt**
  - Attributes: `+DateTime startedAt`, `+int score`, `+bool passed`
  - Operations: `+grade() : int`
- **Test**
  - Attributes: `+String id`, `+String title`, `+int passingScore`
  - Operations: `+getQuestions() : List<Question>`
- **`«abstract»` Question**
  - Attributes: `+String id`, `+String prompt`
  - Operations: `+checkAnswer(option) : bool`
- **AnswerOption**
  - Attributes: `+String text`, `+bool isCorrect`
  - Operations: (none)
- **ImageQuestion** (`--|> Question`, generalization)
  - Attributes: `+String imageUrl`
- **SimulationQuestion** (`--|> Question`, generalization)
  - Attributes: `+String scenarioText`
- **AudioQuestion** (`--|> Question`, generalization)
  - Attributes: `+String audioUrl`
- **Relationships**:
  - `TestAttempt "0..*" --> "1" Test : attempts`
  - `Test "1" *-- "1..*" Question : contains`
  - `Question "1" *-- "2..*" AnswerOption : offers`

---

## DIAGRAM 7: Account & Authentication (`diagram_07.png`)
- **AuthService**
  - Attributes: (none)
  - Operations: `+signUp(email, password) : User`, `+signIn(email, password) : Session`, `+signOut() : void`, `+resetPassword(email) : void`
- **User**
  - Attributes: `+String id`, `+String email`, `+String displayName`, `+DateTime createdAt`
  - Operations: (none)
- **Session**
  - Attributes: `+String token`, `+DateTime expiresAt`
  - Operations: `+isValid() : bool`
- **Relationships**:
  - `AuthService ..> User : creates`
  - `AuthService ..> Session : manages`
  - `User "1" --> "0..*" Session : has`

---

## DIAGRAM 8: Account Deletion (`diagram_08.png`)
- **AccountDeletionService**
  - Attributes: (none)
  - Operations: `+requestDeletion(userId) : void`, `+confirmDeletion(userId) : void`, `+deleteUserData(userId) : void`
- **Referenced Types**: `User` (`+String id`, `+String email`), `UserProgress` (`+String userId`), `CardReview` (`+DateTime reviewedAt`), `TestAttempt` (`+int score`), `AuthService` (`+signOut() : void`)
- **Relationships**:
  - `AccountDeletionService ..> User : deletes`
  - `AccountDeletionService ..> UserProgress : removes`
  - `AccountDeletionService ..> CardReview : removes`
  - `AccountDeletionService ..> TestAttempt : removes`
  - `AccountDeletionService ..> AuthService : ends session via`

---

## DIAGRAM 9: Onboarding (`diagram_09.png`)
- **OnboardingFlow**
  - Attributes: `+int currentStep`
  - Operations: `+next() : void`, `+back() : void`, `+complete() : void`
- **UserPreferences**
  - Attributes: `+String selectedLanguageCode`
  - Operations: `+save() : void`
- **Referenced Types**: `User` (`+String id`, `+String email`), `Language` (`+String name`, `+String code`)
- **Relationships**:
  - `OnboardingFlow --> UserPreferences : collects`
  - `User "1" *-- "1" UserPreferences : has`
  - `UserPreferences --> Language : selects`

---

## DIAGRAM 10: Progress Tracking (`diagram_10.png`)
- **ProgressReport**
  - Attributes: (none)
  - Operations: `+generate(userId) : void`, `+getSummary() : String`
- **UserProgress**
  - Attributes: `+String userId`
  - Operations: `+getModuleProgress(moduleId) : ModuleCompletion`, `+getOverallPercent() : float`
- **ModuleCompletion**
  - Attributes: `+String moduleId`, `+bool testPassed`, `+float percentComplete`
  - Operations: (none)
- **LessonCompletion**
  - Attributes: `+String lessonId`, `+bool isComplete`
  - Operations: (none)
- **ClassCompletion**
  - Attributes: `+String classId`, `+bool isComplete`, `+DateTime completedAt`
  - Operations: (none)
- **TestResult**
  - Attributes: `+String testId`, `+int bestScore`, `+int attempts`
  - Operations: (none)
- **Relationships**:
  - `ProgressReport ..> UserProgress : reads`
  - `UserProgress "1" *-- "0..*" ModuleCompletion`
  - `ModuleCompletion "1" *-- "0..*" LessonCompletion`
  - `ModuleCompletion "1" --> "0..1" TestResult`
  - `LessonCompletion "1" *-- "0..*" ClassCompletion`

---

## DIAGRAM 11: Media & Content Assets (`diagram_11.png`)
- **Phrase**
  - Attributes: `+String id`, `+String text`, `+String translation`, `+String languageCode`
  - Operations: (none)
- **Sentence**
  - Attributes: `+String text`, `+String translation`
  - Operations: (none)
- **AudioClip**
  - Attributes: `+String url`, `+int durationSeconds`
  - Operations: (none)
- **ImageAsset**
  - Attributes: `+String url`, `+String altText`
  - Operations: (none)
- **`«enumeration»` ContentSource**
  - Literals: `Tatoeba`, `MozillaCommonVoice`, `Wikimedia`
- **Relationships**:
  - `Phrase "1" o-- "0..*" Sentence : example uses`
  - `Phrase "1" o-- "0..*" AudioClip : pronounced by`
  - `Phrase "1" o-- "0..*" ImageAsset : illustrated by`
  - `Sentence --> ContentSource`
  - `AudioClip --> ContentSource`
  - `ImageAsset --> ContentSource`

---

## DIAGRAM 12: Data Access Layer — Supabase (`diagram_12.png`)
- **ContentRepository**
  - Attributes: (none)
  - Operations: `+getLanguages() : List<Language>`, `+getModules(languageId) : List<Module>`, `+getLessons(moduleId) : List<Lesson>`
- **ProgressRepository**
  - Attributes: (none)
  - Operations: `+saveCompletion(userId, classId) : void`, `+getProgress(userId) : UserProgress`, `+saveReview(review) : void`
- **UserRepository**
  - Attributes: (none)
  - Operations: `+getUser(id) : User`, `+savePreferences(prefs) : void`, `+deleteUser(id) : void`
- **SupabaseClient**
  - Attributes: (none)
  - Operations: `+query(table, filters) : List`, `+insert(table, data) : void`, `+update(table, id, data) : void`, `+delete(table, id) : void`
- **Relationships**:
  - `ContentRepository --> SupabaseClient`
  - `ProgressRepository --> SupabaseClient`
  - `UserRepository --> SupabaseClient`

---

## DIAGRAM 13: Audio Services — Hardware (`diagram_13.png`)
- **SpeechService**
  - Attributes: (none)
  - Operations: `+evaluate(audio, phrase) : PronunciationResult`
- **AudioRecorder**
  - Attributes: (none)
  - Operations: `+startRecording() : void`, `+stopRecording() : AudioFile`, `+hasMicPermission() : bool`
- **`«interface»` SpeechRecognizer**
  - Attributes: (none)
  - Operations: `+transcribe(audio) : String`
- **AudioPlayer**
  - Attributes: (none)
  - Operations: `+play(url) : void`, `+pause() : void`, `+stop() : void`
- **`«hardware»` Microphone** (external hardware stereotype)
- **`«hardware»` Speaker** (external hardware stereotype)
- **Relationships**:
  - `SpeechService --> AudioRecorder : receives audio from`
  - `SpeechService --> SpeechRecognizer : delegates to`
  - `AudioRecorder --> Microphone : captures from`
  - `AudioPlayer --> Speaker : outputs to`
