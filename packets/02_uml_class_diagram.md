# PACKET 02: SRS-to-UML Class Diagram Formulation (Course Process Step 1)

### CRITICAL REQUIREMENTS ###
You are an expert software architect and UML designer operating under Fedora Linux.
Your task is to produce the foundational UML Class Diagram for the Pontis application.
Strictly adhere to the policies in `AGENTS.md`.
- **ZERO DART CODE**: Do NOT create, modify, or generate any `*.dart` files anywhere in the repository (specifically zero `*.dart` files in `lib/` or `test/`). This phase is exclusively UML analysis and architectural specification.
- **NO GIT COMMITS**: Do NOT run `git commit` or `git add`. Stop and wait for human ratification.
- **NO INVENTED REQUIREMENT IDS**: `docs/srs/SRS_Project_Description.md` uses section numbers + bold requirement titles (e.g., `3.2.1.3 Recall Assessment & FSRS Spaced Repetition`), NOT `FR-*` or `REQ-*` IDs. Cite requirements strictly by section number and bold title.

Scope of this packet:
1. Read `docs/srs/SRS_Project_Description.md` AND `docs/srs/diagrams/diagrams_transcription.md` (the verified transcription of Section 5 Diagrams 1–13) as the authoritative sources of truth. Do not attempt to parse PNG files directly when `diagrams_transcription.md` provides the exact class structures.
2. Read `reports/uml/mvc_framework_reverse.puml` (and `packages/mvc_framework/lib/` if needed) so the `packages::mvc_framework` package in the diagram matches the actual Phase 1 Dart implementation verbatim.
3. Produce two complete, synchronized UML class diagram artifacts:
   - `reports/uml/pontis_domain_model.puml` (PlantUML)
   - `reports/uml/pontis_domain_model.mmd` (Mermaid)
### CRITICAL REQUIREMENTS ###

---

## Step 1: Authoritative Source Ingestion & Naming Conventions

1. **MVC Framework Package (`packages::mvc_framework`) — Must Match Real Code**:
   - `abstract interface class Model`: `+ notifyChanged(event: ModelEvent): void`
   - `abstract interface class ModelListener`: `+ modelChanged(event: ModelEvent): void`
   - `abstract interface class Controller`: `+ setModel(model: Model?): void`, `+ getModel(): Model?`, `+ setView(view: View?): void`, `+ getView(): View?`
   - `abstract interface class View`: `+ setController(controller: Controller?): void`, `+ getController(): Controller?`, `+ setModel(model: Model?): void`, `+ getModel(): Model?` (Note: `View` itself does not extend `ModelListener`; concrete `View` implementations implement `ModelListener`.)
   - `class ModelEvent`: public final fields `+ source: Object`, `+ message: String`, `+ payload: dynamic`, and named const constructor `+ ModelEvent({required source: Object, message: String = '', payload: dynamic})` (no `getSource()`/`getMessage()`/`getPayload()` getters).
   - `abstract class AbstractModel implements Model`: `- _listeners: List<ModelListener>`, `+ addModelListener(listener: ModelListener): void`, `+ removeModelListener(listener: ModelListener): void`, `+ notifyChanged(event: ModelEvent): void`.
   - `abstract class AbstractController implements Controller`: `- _model: Model?`, `- _view: View?`, `+ setModel(model: Model?): void`, `+ getModel(): Model?`, `+ setView(view: View?): void`, `+ getView(): View?`, `+ {abstract} operation(action: String, [parameter: dynamic]): void`.

2. **All 13 SRS Diagrams + MVC State Models**:
   Synthesize all entities, attributes, operations, stereotypes, multiplicities, and relationships from Diagrams 1–13 in `docs/srs/diagrams/diagrams_transcription.md`, organized into clean packages under `pontis`:
   - `pontis::model::curriculum` (Diagram 1 & 2): `Language`, `Module`, `Lesson`, `abstract class StudyClass` (with `title: String`, `order: int`, `start(): void`, `isComplete(): bool` — named `StudyClass` to avoid Dart's reserved `class` keyword), `FlashcardClass`, `FillInBlankClass`, `PronunciationClass`. Note: `Language` composes (`*--`) `3` `Module` instances; `Module` composes `1..*` `Lesson` and `1` `Test`; `Lesson` composes `1..*` `StudyClass`.
   - `pontis::model::flashcard` (Diagram 3 + SRS 3.2.1): `FlashcardModel` (extends `AbstractModel`), `FSRSScheduler`, `Flashcard`, `CardReview`, `enum Rating { Again, Hard, Good, Easy }`.
   - `pontis::model::fillinblank` (Diagram 4 + SRS 3.2.2): `FillInBlankModel` (extends `AbstractModel`), `FillInBlankExercise`, `Sentence`, `Blank` (with `position`, `correctAnswer`, `acceptedAlternatives`), `WordTile` (for tap-to-fill word bank per SRS 3.2.2), and `AnswerChecker`.
   - `pontis::model::pronunciation` (Diagram 5 + SRS 3.2.3 & 3.5.1): `SpeechEvaluationModel` (extends `AbstractModel`), `PronunciationExercise`, `interface SpeechRecognizer`, `VoskRecognizer`, `WhisperRecognizer`, `AzurePronunciationAssessor` (proxied via Supabase Edge Function with zero client API keys), and `PronunciationResult`.
   - `pontis::model::test` (Diagram 6 + SRS 3.2.4): `TestScoringModel` (extends `AbstractModel`), `Test`, `TestAttempt`, `abstract class Question`, `AnswerOption`, `ImageQuestion`, `SimulationQuestion`, `AudioQuestion`.
   - `pontis::model::auth` (Diagrams 7 & 8 + SRS 3.2.5): `AuthSessionModel` (extends `AbstractModel`), `AuthService`, `User`, `Session`, `AccountDeletionService`.
   - `pontis::model::onboarding` (Diagram 9 + SRS 3.2.5): `OnboardingModel` (extends `AbstractModel`), `OnboardingFlow`, `UserPreferences`.
   - `pontis::model::progress` (Diagram 10 + SRS 3.2.6 & 3.4.4): `UserProgressModel` (extends `AbstractModel`), `UserProgress`, `ModuleCompletion`, `LessonCompletion`, `ClassCompletion`, `TestResult`, `ProgressReport`, `CompletionRulesEngine`, `SyncQueueManager`, `SyncQueueItem`, `ProgressRecord`.
   - `pontis::model::media` (Diagram 11): `Phrase`, `AudioClip`, `ImageAsset`, `enum ContentSource { Tatoeba, MozillaCommonVoice, Wikimedia }` (linking cleanly to `Sentence` in `fillinblank`).
   - `pontis::data` (Diagram 12): `ContentRepository`, `ProgressRepository`, `UserRepository`, `SupabaseClient`.
   - `pontis::audio` (Diagram 13): `SpeechService`, `AudioRecorder`, `AudioPlayer`, plus external hardware stereotypes `<<hardware>> Microphone` and `<<hardware>> Speaker`.
   - `pontis::entrypoint`: `PontisAppMain` with `+ {static} main(args: List<String>): void`, demonstrating the John Hunt MVC startup wiring sequence (instantiating Models, Controllers, injecting Models into Controllers, instantiating Views implementing `ModelListener`, and registering Views as listeners on Models).

3. **Pure Dart Model Layer**:
   - None of the model/domain classes may import or reference `package:flutter/*` or `dart:ui`.

4. **Exception Declarations (`<<throws ...>>`)**:
   - Every operation that can fail must explicitly declare its thrown exception type on the UML diagram using `<<throws ExceptionName>>` (matching the `/// Throws [ExceptionName]` convention in `AGENTS.md` §7):
     - `FSRSScheduler.schedule(...)`: `<<throws CardSchedulingException>>`
     - `FillInBlankModel.placeTile(...)`: `<<throws SlotOccupiedException>>`
     - `FillInBlankModel.submit()`: `<<throws IncompleteSentenceException>>`
     - `AudioRecorder.startRecording()` / `SpeechEvaluationModel.startRecording()`: `<<throws AudioHardwareException>>`
     - `VoskRecognizer.transcribe(...)` / `SpeechEvaluationModel.evaluateSpeech(...)`: `<<throws ModelInitializationException>>`
     - `TestScoringModel.startTest(...)`: `<<throws PrerequisiteNotMetException>>`
     - `AuthService.signIn(...)` / `AuthSessionModel.signIn(...)`: `<<throws AuthenticationFailedException>>`
     - `SyncQueueManager.flushQueue()`: `<<throws SyncNetworkException>>`

---

## Step 2: Generate PlantUML Specification (`reports/uml/pontis_domain_model.puml`)

Write the complete PlantUML class diagram to `reports/uml/pontis_domain_model.puml`:
- Include explicit constructors, attributes with types and visibility (`+`/`-`/`#`), operations with parameter types, return types, and `<<throws ...>>` stereotypes where applicable.
- Use accurate UML relationships: generalization (`--|>`) / realization (`..|>`), composition (`*--`), aggregation (`o--`), directed association (`-->`), and dependency (`..>`) with multiplicities (`1`, `3`, `0..1`, `0..*`, `1..*`, `2..*`).
- Ensure the file compiles cleanly with local PlantUML (`plantuml -checkonly` or `plantuml -tsvg`) with zero syntax warnings or errors.

---

## Step 3: Generate Mermaid Specification (`reports/uml/pontis_domain_model.mmd`)

Write the equivalent Mermaid `classDiagram` specification to `reports/uml/pontis_domain_model.mmd`:
- Use valid Mermaid `classDiagram` syntax (note: Mermaid uses tilde generics like `List~String~` rather than angle brackets `List<String>`).
- Preserve all packages/namespaces (or clear grouped sections), classes, interfaces, enums, generalizations, compositions, aggregations, associations, multiplicities, attributes, operations, exception notes/annotations, and `PontisAppMain`.

---

## Step 4: Verification & Pause for Human Gate

1. Verify that both `reports/uml/pontis_domain_model.puml` and `reports/uml/pontis_domain_model.mmd` exist and are non-empty.
2. Verify that zero `.dart` files were created or modified (`git status --short`).
3. Output the exact status message:
   `UML DIAGRAMS GENERATED. Please open reports/uml/pontis_domain_model.puml in VS Code and press Alt+D to review the visual diagram.`
4. Stop and wait for human review and ratification. Do NOT commit anything.
