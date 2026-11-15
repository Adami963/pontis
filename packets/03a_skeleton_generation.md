# PACKET 03A: Application Skeleton Generation (Course Step 2)

### CRITICAL REQUIREMENTS ###
You are an expert Dart software engineer operating under Fedora Linux.
Strictly adhere to the policies in AGENTS.md and the ratified UML in `reports/uml/pontis_domain_model.puml`.
Do NOT modify `lib/src/contract/domain_contract.dart` under any circumstances.
Do NOT write any business logic, algorithms, or concrete implementations yet (empty class shells / minimal stub constructors only so `flutter analyze` passes with zero errors).
Model layer (`lib/src/model/**`) MUST be 100% pure Dart: ZERO `dart:ui`, `package:flutter`, `package:supabase_flutter`, or `package:sqflite` imports.
Zero client-side Azure Speech API keys or credentials anywhere.
Ensure the project compiles at every stage (`flutter analyze` returns zero errors and zero warnings).
### CRITICAL REQUIREMENTS ###

## Step 1: Directory Layout
Create the following directory structure under `lib/src/`:
```bash
mkdir -p lib/src/model/curriculum
mkdir -p lib/src/model/flashcard
mkdir -p lib/src/model/fillinblank
mkdir -p lib/src/model/pronunciation
mkdir -p lib/src/model/test
mkdir -p lib/src/model/auth
mkdir -p lib/src/model/onboarding
mkdir -p lib/src/model/progress
mkdir -p lib/src/data
mkdir -p lib/src/audio
mkdir -p lib/src/controller
mkdir -p lib/src/view
mkdir -p lib/src/entrypoint
mkdir -p lib/src/util



## Step 2: Model Layer Skeletons (Model Layer First)

Create skeleton files matching `reports/uml/pontis_domain_model.puml`. Every stateful MVC model class MUST extend `AbstractModel` from `package:mvc_framework/mvc_framework.dart`, and every file MUST import `package:pontis/src/contract/domain_contract.dart`. Do NOT redeclare types already defined in `domain_contract.dart`.

Files to generate under `lib/src/model/`:

1. `lib/src/model/curriculum/flashcard_class.dart`: `class FlashcardClass extends StudyClass`
2. `lib/src/model/curriculum/fill_in_blank_class.dart`: `class FillInBlankClass extends StudyClass`
3. `lib/src/model/curriculum/pronunciation_class.dart`: `class PronunciationClass extends StudyClass`
4. `lib/src/model/flashcard/fsrs_scheduler.dart`: `class FSRSScheduler`
5. `lib/src/model/flashcard/flashcard_model.dart`: `class FlashcardModel extends AbstractModel`
6. `lib/src/model/fillinblank/answer_checker.dart`: `class AnswerChecker`
7. `lib/src/model/fillinblank/fill_in_blank_model.dart`: `class FillInBlankModel extends AbstractModel`
8. `lib/src/model/pronunciation/speech_recognizer.dart`: `abstract interface class SpeechRecognizer`
9. `lib/src/model/pronunciation/vosk_recognizer.dart`: `class VoskRecognizer implements SpeechRecognizer`
10. `lib/src/model/pronunciation/whisper_recognizer.dart`: `class WhisperRecognizer implements SpeechRecognizer`
11. `lib/src/model/pronunciation/azure_pronunciation_assessor.dart`: `class AzurePronunciationAssessor`
12. `lib/src/model/pronunciation/speech_evaluation_model.dart`: `class SpeechEvaluationModel extends AbstractModel`
13. `lib/src/model/test/test_scoring_model.dart`: `class TestScoringModel extends AbstractModel`
14. `lib/src/model/auth/auth_service.dart`: `class AuthService`
15. `lib/src/model/auth/account_deletion_service.dart`: `class AccountDeletionService`
16. `lib/src/model/auth/auth_session_model.dart`: `class AuthSessionModel extends AbstractModel`
17. `lib/src/model/onboarding/onboarding_flow.dart`: `class OnboardingFlow`
18. `lib/src/model/onboarding/onboarding_model.dart`: `class OnboardingModel extends AbstractModel`
19. `lib/src/model/progress/progress_report.dart`: `class ProgressReport`
20. `lib/src/model/progress/completion_rules_engine.dart`: `class CompletionRulesEngine`
21. `lib/src/model/progress/sync_queue_manager.dart`: `class SyncQueueManager`
22. `lib/src/model/progress/user_progress_model.dart`: `class UserProgressModel extends AbstractModel`

## Step 3: Data, Audio, Controller, View, and Entrypoint Skeletons

Generate pure-Dart shells matching `reports/uml/pontis_domain_model.puml`:

* `lib/src/data/supabase_client.dart`: `class PontisSupabaseClient` (or `SupabaseClient` wrapper; avoid name clash with `package:supabase_flutter` if ever imported later)
* `lib/src/data/content_repository.dart`: `class ContentRepository`
* `lib/src/data/progress_repository.dart`: `class ProgressRepository`
* `lib/src/data/user_repository.dart`: `class UserRepository`
* `lib/src/audio/audio_recorder.dart`: `class AudioRecorder`
* `lib/src/audio/audio_player.dart`: `class AudioPlayer`
* `lib/src/audio/speech_service.dart`: `class SpeechService`
* `lib/src/controller/flashcard_controller.dart`: `class FlashcardController extends AbstractController`
* `lib/src/controller/fill_in_blank_controller.dart`: `class FillInBlankController extends AbstractController`
* `lib/src/controller/speech_evaluation_controller.dart`: `class SpeechEvaluationController extends AbstractController`
* `lib/src/controller/test_scoring_controller.dart`: `class TestScoringController extends AbstractController`
* `lib/src/controller/auth_session_controller.dart`: `class AuthSessionController extends AbstractController`
* `lib/src/controller/user_progress_controller.dart`: `class UserProgressController extends AbstractController`
* `lib/src/controller/onboarding_controller.dart`: `class OnboardingController extends AbstractController`
* `lib/src/view/flashcard_view.dart`: `class FlashcardView implements View, ModelListener`
* `lib/src/view/fill_in_blank_view.dart`: `class FillInBlankView implements View, ModelListener`
* `lib/src/view/speech_evaluation_view.dart`: `class SpeechEvaluationView implements View, ModelListener`
* `lib/src/view/test_scoring_view.dart`: `class TestScoringView implements View, ModelListener`
* `lib/src/view/auth_session_view.dart`: `class AuthSessionView implements View, ModelListener`
* `lib/src/view/user_progress_view.dart`: `class UserProgressView implements View, ModelListener`
* `lib/src/view/onboarding_view.dart`: `class OnboardingView implements View, ModelListener`
* `lib/src/entrypoint/pontis_app_main.dart`: `class PontisAppMain` with `static void main(List<String> args)`

## Step 4: Verification

Execute static analysis:

```bash
flutter analyze



Confirm zero errors and zero warnings.

### CRITICAL REQUIREMENTS

Do NOT modify `lib/src/contract/domain_contract.dart`.
Do NOT write business logic.
Do NOT run `git commit`.
Pause execution and wait for human review in VS Code.

### CRITICAL REQUIREMENTS

