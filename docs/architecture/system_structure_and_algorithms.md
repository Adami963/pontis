# Pontis System Structure and Critical Algorithms

## 1. Purpose and scope

Pontis is an offline-first Flutter language-learning application structured around strict Model-View-Controller (MVC) separation using the pure-Dart `mvc_framework` package, with all business logic, scheduling, scoring, and state isolated inside a pure-Dart Model layer free of Flutter UI (`package:flutter/*`, `dart:ui`) and direct network/I/O dependencies (`package:http/`, `package:dio/`, `dart:io`, `HttpClient`, `WebSocket`) `[src: packages/mvc_framework/lib/mvc_framework.dart:Model]` `[src: scripts/guards/guard_mvc_boundaries.sh:guard_mvc_boundaries]` `[src: scripts/guards/guard_offline_purity.sh:guard_offline_purity]`. This document describes the system's layer structure, component inventory, and the five critical algorithms as implemented in `lib/`, along with verified deviations from the SRS (`docs/srs/SRS_Project_Description.md`) and guide, deferred or DEMO-only capabilities (`docs/phase7_deferral_log.md`), and cross-references to the four UML statecharts.

---

## 2. System structure

### 2.1 Layers and dependency direction

1. **Domain Contract (`lib/src/contract/`)**: Defines immutable domain entities, value types, abstract question/class bases, enums, and the `PontisDomainException` hierarchy as the single ratified source of truth `[src: lib/src/contract/domain_contract.dart:PontisDomainException]`.
2. **MVC Framework Package (`packages/mvc_framework/`)**: Provides the observer-based MVC contracts and base classes (`Model`, `AbstractModel`, `Controller`, `AbstractController`, `View`, `ModelEvent`, `ModelListener`) in pure Dart `[src: packages/mvc_framework/lib/src/abstract_model.dart:AbstractModel]` `[src: packages/mvc_framework/lib/src/abstract_controller.dart:AbstractController]`.
3. **Model Layer (`lib/src/model/` and `lib/pontis.dart`)**: Contains all stateful MVC models (`AbstractModel` subclasses), mathematical/rule engines, and abstract service boundaries (`AuthService`, `AccountDeletionService`, `ProgressSyncService`, `SpeechRecognizer`, `SpeechTranscriber`, `AudioCapture`). Every accepted mutation emits a `ModelEvent` via `notifyChanged` `[src: packages/mvc_framework/lib/src/abstract_model.dart:AbstractModel.notifyChanged]` `[src: lib/pontis.dart:pontis]`.
4. **Controller Layer (`lib/src/controller/`)**: Contains pure-Dart `AbstractController` subclasses that dispatch UI intent through `operation(String action, [dynamic parameter])`, plus five `ModelListener` bridges (`FlashcardProgressBridge`, `FillInBlankProgressBridge`, `PronunciationProgressBridge`, `TestProgressBridge`, `AccountPurgeBridge`) that observe model getters and forward cross-component updates to `UserProgressController` `[src: lib/src/controller/flashcard_progress_bridge.dart:FlashcardProgressBridge]` `[src: lib/src/controller/account_purge_bridge.dart:AccountPurgeBridge]`.
5. **View Layer (`lib/src/view/`)**: Contains Flutter `StatefulWidget` screens implementing `View` (`AuthSessionView`, `OnboardingView`, `FlashcardView`, `FillInBlankView`, `SpeechEvaluationView`, `TestScoringView`, `UserProgressView`) whose `State` classes register as `ModelListener` observers, plus `AppFlowShell`, a top-level `StatefulWidget` router (explicitly not an MVC `View`) that switches between auth, onboarding, and the dashboard and dispatches only the progress `'load'` action `[src: lib/src/view/app_flow_shell.dart:AppFlowShell]` `[src: lib/src/view/flashcard_view.dart:FlashcardView]`.
6. **Data, DEMO, and Audio Seams (`lib/src/data/`, `lib/src/data/demo/`, `lib/src/audio/`)**: Holds unimplemented Supabase/data repository stubs (`PontisSupabaseClient`, `ContentRepository`, `ProgressRepository`, `UserRepository`), unimplemented audio hardware stubs (`AudioPlayer`, `AudioRecorder`, `SpeechService`), and in-memory DEMO fixtures/services (`InMemoryDemoAuthService`, `DemoProgressSyncService`, `DemoSpeechEngine`, `DemoAudioCapture`, `demoCurriculumOutline`, `demoFillInBlankSet`, `demoPronunciationSet`, `demoModuleTest`) `[src: lib/src/data/supabase_client.dart:PontisSupabaseClient]` `[src: lib/src/data/demo/in_memory_demo_auth_service.dart:InMemoryDemoAuthService]` `[src: lib/src/audio/audio_player.dart:AudioPlayer]`.
7. **Entrypoint Composition Root (`lib/main.dart`, `lib/src/entrypoint/pontis_app_main.dart`)**: `PontisAppMain.build([PontisAppConfig])` instantiates all engines, DEMO services, models, controllers, views, bridges, and `AppFlowShell` in John Hunt startup order, and `PontisAppMain.main` passes the resulting `MaterialApp` to `runApp` `[src: lib/main.dart:main]` `[src: lib/src/entrypoint/pontis_app_main.dart:PontisAppMain.build]`.

**Dependency direction (strictly acyclic downward)**:

```text
entrypoint (PontisAppMain)
  ├──> view (StatefulWidgets, AppFlowShell) ──> controller, model (read-only getters), contract, mvc_framework, flutter/material
  ├──> controller & bridges                 ──> model, contract, mvc_framework  (pure Dart; no flutter/dart:ui)
  ├──> data/demo                            ──> model interfaces, contract
  └──> model                                ──> contract, mvc_framework       (pure Dart; no view/controller/data/network)
```
`[src: lib/src/entrypoint/pontis_app_main.dart:PontisAppMain.build]` `[src: scripts/guards/guard_mvc_boundaries.sh:guard_mvc_boundaries]` `[src: scripts/guards/guard_offline_purity.sh:guard_offline_purity]`

### 2.2 Architectural guards and engine isolation

- **MVC Boundary Guard**: `scripts/guards/guard_mvc_boundaries.sh` enforces two invariants: (1) files under `lib/src/controller/` cannot import or export `package:flutter*` or `dart:ui`, and (2) files under `lib/src/view/` cannot invoke any of the 49 enumerated model mutator methods on any receiver; all view-initiated state changes must go through `controller.operation(...)` `[src: scripts/guards/guard_mvc_boundaries.sh:guard_mvc_boundaries]` `[src: lib/src/view/flashcard_view.dart:_FlashcardViewState._dispatch]`.
- **Engine Isolation & Composition Root**: Algorithmic and external-boundary engines reside solely in their dedicated source files (`FSRSScheduler`, `AnswerChecker`, `CompletionRulesEngine`, `SyncQueueManager`, `VoskRecognizer`, `WhisperRecognizer`, `AzurePronunciationAssessor`, `DemoSpeechEngine`, `DemoAudioCapture`, `InMemoryDemoAuthService`, `DemoProgressSyncService`) and are constructed and injected only in `PontisAppMain.build` (or unit tests), never instantiated inside Views or Controllers `[src: lib/src/entrypoint/pontis_app_main.dart:PontisAppMain.build]`. `scripts/guards/guard_speech_isolation.sh` verifies that `lib/src/model/` contains no imports of concrete speech SDK packages (`vosk_flutter`, `speech_to_text`, `whisper*`) `[src: scripts/guards/guard_speech_isolation.sh:guard_speech_isolation]`. `scripts/guards/guard_fsrs_purity.sh` verifies that `fsrs_scheduler.dart` contains no `package:flutter/`, `dart:io`, `dart:html`, `dart:ui`, or `DateTime.now()` calls `[src: scripts/guards/guard_fsrs_purity.sh:guard_fsrs_purity]`.

### 2.3 Component inventory

| Component | Files (`lib/src/...`) | Responsibility | Key public API |
|---|---|---|---|
| **1. Flashcards & FSRS** | `model/flashcard/fsrs_scheduler.dart`, `model/flashcard/flashcard_model.dart`, `controller/flashcard_controller.dart`, `controller/flashcard_progress_bridge.dart`, `view/flashcard_view.dart` | Manage two-sided flashcard sessions, flip/shuffle/rate cards, compute next review intervals with FSRS, and report deck completion to progress `[src: lib/src/model/flashcard/flashcard_model.dart:FlashcardModel]` | `FSRSScheduler.schedule`, `FlashcardModel.{loadCards, flipCard, rateCurrentCard, shuffleCards, getCurrentCard, getRemainingCount, isFlipped}`, `FlashcardController.operation` (`'flip'`, `'rate'`, `'shuffle'`, `'load'`) `[src: lib/src/controller/flashcard_controller.dart:FlashcardController.operation]` |
| **2. Fill-in-the-Blank** | `model/fillinblank/answer_checker.dart`, `model/fillinblank/fill_in_blank_model.dart`, `controller/fill_in_blank_controller.dart`, `controller/fill_in_blank_progress_bridge.dart`, `view/fill_in_blank_view.dart`, `data/demo/demo_fill_in_blank_set.dart` | Shuffle word bank tiles, place/remove tiles in blank slots, normalize and evaluate answers per slot, and record distinct submitted exercises `[src: lib/src/model/fillinblank/fill_in_blank_model.dart:FillInBlankModel]` | `AnswerChecker.{normalize, compare}`, `FillInBlankModel.{loadExercise, placeTile, placeInFirstEmptySlot, removeTile, submit, reset, getAvailableTiles, getSlotResults, getCorrectSentence}`, `FillInBlankController.operation` (`'load'`, `'place'`, `'remove'`, `'submit'`, `'reset'`) `[src: lib/src/controller/fill_in_blank_controller.dart:FillInBlankController.operation]` |
| **3. Pronunciation** | `model/pronunciation/speech_evaluation_model.dart`, `model/pronunciation/speech_session_state.dart`, `model/pronunciation/speech_recognizer.dart`, `model/pronunciation/speech_transcriber.dart`, `model/pronunciation/audio_capture.dart`, `model/pronunciation/vosk_recognizer.dart`, `model/pronunciation/whisper_recognizer.dart`, `model/pronunciation/azure_pronunciation_assessor.dart`, `controller/speech_evaluation_controller.dart`, `controller/pronunciation_progress_bridge.dart`, `view/speech_evaluation_view.dart`, `data/demo/demo_speech_engine.dart`, `data/demo/demo_pronunciation_set.dart` | Manage recording lifecycle (`idle`/`recording`/`evaluating`), transcribe locally via `SpeechRecognizer`/`SpeechTranscriber`, score normalized Levenshtein similarity, and track passed/skipped phrases `[src: lib/src/model/pronunciation/speech_evaluation_model.dart:SpeechEvaluationModel]` | `SpeechEvaluationModel.{loadExercise, loadPhraseSet, startRecording, stopRecording, evaluateSpeech, nextPhrase, skipPhrase, getStatus, getLastResult, getLastFailure}`, `SpeechEvaluationController.operation` (`'load'`, `'startRecording'`, `'stopRecording'`, `'next'`, `'skip'`) `[src: lib/src/controller/speech_evaluation_controller.dart:SpeechEvaluationController.operation]` |
| **4. Module Tests** | `model/test/test_scoring_model.dart`, `controller/test_scoring_controller.dart`, `controller/test_progress_bridge.dart`, `view/test_scoring_view.dart`, `data/demo/demo_module_test.dart` | Enforce prerequisite locks on test start, manage single-select MCQ sessions across `ImageQuestion`/`SimulationQuestion`/`AudioQuestion`, compute rounded percentage score, and record `TestAttempt` `[src: lib/src/model/test/test_scoring_model.dart:TestScoringModel]` | `TestScoringModel.{startTest, selectOption, submitCurrentAnswer, nextQuestion, finishTest, getScore, getPrerequisiteLock, getLastAttempt}`, `TestScoringController.operation` (`'start'`, `'select'`, `'submit'`, `'next'`, `'finish'`) `[src: lib/src/controller/test_scoring_controller.dart:TestScoringController.operation]` |
| **5. Onboarding & Auth** | `model/auth/auth_service.dart`, `model/auth/account_deletion_service.dart`, `model/auth/auth_session_model.dart`, `model/onboarding/onboarding_flow.dart`, `model/onboarding/onboarding_model.dart`, `controller/auth_session_controller.dart`, `controller/onboarding_controller.dart`, `controller/account_purge_bridge.dart`, `view/auth_session_view.dart`, `view/onboarding_view.dart`, `view/app_flow_shell.dart`, `data/demo/in_memory_demo_auth_service.dart` | Authenticate users, manage active session and two-step account deletion + local purge trigger, drive the 3-step onboarding flow, and route top-level app flow `[src: lib/src/model/auth/auth_session_model.dart:AuthSessionModel]` `[src: lib/src/model/onboarding/onboarding_model.dart:OnboardingModel]` | `AuthSessionModel.{signUp, signIn, signOut, resetPassword, requestAccountDeletion, cancelAccountDeletion, confirmAccountDeletion, isAuthenticated}`, `OnboardingModel.{nextStep, previousStep, selectLanguage, setExperienceLevel, completeOnboarding}`, `AuthSessionController.operation`, `OnboardingController.operation` `[src: lib/src/controller/auth_session_controller.dart:AuthSessionController.operation]` `[src: lib/src/controller/onboarding_controller.dart:OnboardingController.operation]` |
| **6. Progress & Sync** | `model/progress/completion_rules_engine.dart`, `model/progress/curriculum_outline.dart`, `model/progress/user_progress_model.dart`, `model/progress/sync_queue_manager.dart`, `model/progress/progress_sync_service.dart`, `controller/user_progress_controller.dart`, `view/user_progress_view.dart`, `data/demo/demo_curriculum_outline.dart`, `data/demo/demo_progress_sync_service.dart` | Evaluate hierarchical class/lesson/module completion, compute overall/language/module percentages and test locks, queue offline progress mutations, and flush batches via `ProgressSyncService` `[src: lib/src/model/progress/user_progress_model.dart:UserProgressModel]` `[src: lib/src/model/progress/sync_queue_manager.dart:SyncQueueManager]` | `CompletionRulesEngine.*`, `UserProgressModel.{loadProgress, recordClassProgress, recordTestAttempt, syncPendingProgress, purgeUserData, getUserProgress, getTestLock, getOverallPercent, getLanguagePercent}`, `SyncQueueManager.{enqueue, flushQueue, discardUserItems, getPendingItems}`, `UserProgressController.operation` (`'load'`, `'recordClass'`, `'recordAttempt'`, `'sync'`, `'purge'`) `[src: lib/src/controller/user_progress_controller.dart:UserProgressController.operation]` |

### 2.4 Data-flow walk: one flashcard review from view to model and back to progress

1. On `FlashcardView`, after tapping the card to flip it (`_dispatch('flip')`), the learner taps one of the four rating buttons (`Rating.again`, `hard`, `good`, `easy`), calling `_dispatch('rate', rating)` `[src: lib/src/view/flashcard_view.dart:_FlashcardViewState._dispatch]`.
2. `FlashcardController.operation('rate', rating)` verifies a `FlashcardModel` is bound and `parameter is Rating`, then invokes `model.rateCurrentCard(rating)` `[src: lib/src/controller/flashcard_controller.dart:FlashcardController.operation]`.
3. `FlashcardModel.rateCurrentCard` reads `reviewedAt = _clock()`, looks up any prior `CardReview` in `_reviews[card.id]` (defaulting `stability = 0.0`, `difficulty = 0.0`), calls `FSRSScheduler.schedule(input, rating)`, stores the returned `CardReview` in `_reviews[card.id]`, increments `_currentIndex`, resets `_isFlipped = false`, and emits `ModelEvent(source: this, message: 'rateCurrentCard')` `[src: lib/src/model/flashcard/flashcard_model.dart:FlashcardModel.rateCurrentCard]` `[src: lib/src/model/flashcard/fsrs_scheduler.dart:FSRSScheduler.schedule]`.
4. `AbstractModel.notifyChanged` notifies both `_FlashcardViewState` (which calls `setState(() {})` to show the next card or `'Session complete'`) and `FlashcardProgressBridge` `[src: packages/mvc_framework/lib/src/abstract_model.dart:AbstractModel.notifyChanged]` `[src: lib/src/view/flashcard_view.dart:_FlashcardViewState.modelChanged]`.
5. When rating the final card transitions `getRemainingCount()` from `> 0` to `0` on a non-empty deck while `_progressModel.getUserProgress() != null`, `FlashcardProgressBridge.modelChanged` dispatches `_progressController.operation('recordClass', (classId: _classId, completedItems: _deckSize))` (wired in `PontisAppMain.build` with `classId: 'c-es-1'` and `_demoDeck` size `3`) `[src: lib/src/controller/flashcard_progress_bridge.dart:FlashcardProgressBridge.modelChanged]` `[src: lib/src/entrypoint/pontis_app_main.dart:PontisAppMain.build]`.
6. `UserProgressController.operation('recordClass', ...)` invokes `UserProgressModel.recordClassProgress('c-es-1', 3)`. `UserProgressModel` checks `CompletionRulesEngine.isFlashcardClassComplete(3, 3)` (`true`), records `_completedAt['c-es-1'] = _clock()`, enqueues a `SyncQueueItem` (`entityType: 'class'`, `entityId: 'c-es-1'`, `status: 'complete'`) into `SyncQueueManager`, and emits `'recordClassProgress'`, updating any listening `UserProgressView` `[src: lib/src/controller/user_progress_controller.dart:UserProgressController.operation]` `[src: lib/src/model/progress/user_progress_model.dart:UserProgressModel.recordClassProgress]` `[src: lib/src/view/user_progress_view.dart:_UserProgressViewState.modelChanged]`.

---

## 3. The five critical algorithms

### 3.1 FSRS spaced-repetition scheduling

- **Purpose**: Compute the next `CardReview` state (`stability`, `difficulty`, `dueDate`) for a flashcard given its prior review state and a learner's recall `Rating` `[src: lib/src/model/flashcard/fsrs_scheduler.dart:FSRSScheduler]`.
- **Source files**: `lib/src/model/flashcard/fsrs_scheduler.dart` (`FSRSScheduler`), `lib/src/model/flashcard/flashcard_model.dart` (`FlashcardModel.rateCurrentCard`), `lib/src/contract/domain_contract.dart` (`CardReview`, `Rating`, `CardSchedulingException`).
- **Inputs and outputs**:
  - Inputs to `FSRSScheduler.schedule`: `CardReview review` (where `reviewedAt` is stamped by caller `FlashcardModel` using its `_clock`, and `stability == 0.0` denotes a card never previously reviewed) and `Rating rating` (`again`, `hard`, `good`, `easy`) `[src: lib/src/model/flashcard/fsrs_scheduler.dart:FSRSScheduler.schedule]` `[src: lib/src/model/flashcard/flashcard_model.dart:FlashcardModel.rateCurrentCard]`.
  - Output: a new `CardReview` preserving `cardId` and `reviewedAt`, recording `rating`, updated `stability`, updated `difficulty` clamped to `[1.0, 10.0]`, and `dueDate = review.reviewedAt.add(Duration(days: intervalDays))` `[src: lib/src/model/flashcard/fsrs_scheduler.dart:FSRSScheduler.schedule]`.
- **Exact constants and formulas as implemented**:
  - Constants in `FSRSScheduler` `[src: lib/src/model/flashcard/fsrs_scheduler.dart:FSRSScheduler]`:
    - `_w = [0.4872, 1.4003, 3.7145, 13.8206, 5.1618, 1.2298, 0.8975, 0.031, 1.6474, 0.1367, 1.0461, 2.1072, 0.0793, 0.3246, 1.587, 0.2272, 2.8755]` (17 FSRS-4.5-style weights).
    - `_retention = 0.9`, `_minDifficulty = 1.0`, `_maxDifficulty = 10.0`.
    - Grade mapping: `again -> g = 1`, `hard -> g = 2`, `good -> g = 3`, `easy -> g = 4`.
  - **Open Issue 3 notice**: The FSRS-4.5-style formulas and `_w` weights were never verified against the official FSRS reference source (the fetch was blocked in Phase 5; `docs/phase7_deferral_log.md` §2a P5-3) `[src: lib/src/model/flashcard/fsrs_scheduler.dart:FSRSScheduler]`.
  - Formulas `[src: lib/src/model/flashcard/fsrs_scheduler.dart:FSRSScheduler.schedule]`:
    ```text
    clamp(x) = min(10.0, max(1.0, x))

    If review.stability == 0.0 (initial review):
      stability  = _w[g - 1]
      difficulty = clamp(_w[4] - _w[5] * (g - 3))

    Else (subsequent review; assumes on-time retrievability r = _retention = 0.9):
      s = review.stability
      d = clamp(review.difficulty)
      difficulty = clamp(_w[7] * _w[4] + (1 - _w[7]) * (d - _w[6] * (g - 3)))

      If g == 1 (Rating.again):
        stability = min(s, _w[11] * (d ^ -_w[12]) * ((s + 1) ^ _w[13] - 1) * exp(_w[14] * (1 - r)))
      Else (g in {2, 3, 4}):
        hardPenalty = (g == 2) ? _w[15] : 1.0
        easyBonus   = (g == 4) ? _w[16] : 1.0
        stability = s * (1 + exp(_w[8]) * (11 - d) * (s ^ -_w[9]) * (exp(_w[10] * (1 - r)) - 1) * hardPenalty * easyBonus)

    Interval:
      if rating == Rating.again: intervalDays = 0
      else: intervalDays = max(1, stability.round())
      dueDate = review.reviewedAt.add(Duration(days: intervalDays))
    ```
    Note: subsequent stability uses `d` (the clamped input difficulty), not the newly computed `difficulty` `[src: lib/src/model/flashcard/fsrs_scheduler.dart:FSRSScheduler.schedule]`.
- **Numbered pseudocode** `[src: lib/src/model/flashcard/fsrs_scheduler.dart:FSRSScheduler.schedule]`:
  1. Validate `review.stability` and `review.difficulty` are not NaN and `>= 0.0`; else throw `CardSchedulingException`.
  2. Map `rating` to grade `g` in `{1, 2, 3, 4}`.
  3. If `review.stability == 0.0`, set `stability = _w[g - 1]` and `difficulty = clamp(_w[4] - _w[5] * (g - 3))`.
  4. Otherwise set `s = review.stability`, `d = clamp(review.difficulty)`, `r = 0.9`, update `difficulty = clamp(_w[7] * _w[4] + (1 - _w[7]) * (d - _w[6] * (g - 3)))`, and compute `stability` using the lapse (`g == 1`) or recall (`g > 1`) equation.
  5. Set `intervalDays = 0` if `rating == Rating.again`, else `max(1, stability.round())`.
  6. Return `CardReview(cardId, reviewedAt, rating, stability, difficulty, reviewedAt + Duration(days: intervalDays))`.
- **Worked example** (computed from `_w`, `_retention = 0.9`):
  - **Step A (new card, `stability = 0.0`, `difficulty = 0.0`, `reviewedAt = 2026-01-01T00:00Z`, `rating = Rating.good` -> `g = 3`)**:
    - `stability = _w[2] = 3.7145`.
    - `difficulty = clamp(5.1618 - 1.2298 * (3 - 3)) = 5.1618`.
    - `intervalDays = max(1, round(3.7145)) = 4`.
    - `dueDate = 2026-01-05T00:00Z`.
  - **Step B (established card, `s = 10.0`, `d = 5.0`, `reviewedAt = 2026-01-01T00:00Z`, `rating = Rating.again` -> `g = 1`)**:
    - `difficulty = clamp(0.031 * 5.1618 + 0.969 * (5.0 - 0.8975 * (-2))) = clamp(0.1600158 + 0.969 * 6.795) = 6.7443708`.
    - `stability = min(10.0, 2.1072 * (5.0 ^ -0.0793) * ((11.0 ^ 0.3246) - 1) * exp(1.587 * 0.1)) ≈ min(10.0, 2.1072 * 0.880168 * 1.177485 * 1.171987) ≈ 2.560383`.
    - `intervalDays = 0`, `dueDate = 2026-01-01T00:00Z`.
- **Complexity**: $O(1)$ time and $O(1)$ space per `schedule` call `[src: lib/src/model/flashcard/fsrs_scheduler.dart:FSRSScheduler.schedule]`.
- **Edge cases and error behaviour**:
  - `review.stability.isNaN || review.stability < 0.0` or `review.difficulty.isNaN || review.difficulty < 0.0` throws `CardSchedulingException` `[src: lib/src/model/flashcard/fsrs_scheduler.dart:FSRSScheduler.schedule]`.
  - `FlashcardModel.rateCurrentCard` throws `CardSchedulingException` when `getCurrentCard() == null` `[src: lib/src/model/flashcard/flashcard_model.dart:FlashcardModel.rateCurrentCard]`.
  - `FSRSScheduler.getDueCards` and `FlashcardModel.getDueCards` both throw `UnimplementedError` `[src: lib/src/model/flashcard/fsrs_scheduler.dart:FSRSScheduler.getDueCards]` `[src: lib/src/model/flashcard/flashcard_model.dart:FlashcardModel.getDueCards]`.
  - Because `FSRSScheduler` has no clock, elapsed time since last review is not tracked; later reviews assume on-time recall at `r = 0.9` `[src: lib/src/model/flashcard/fsrs_scheduler.dart:FSRSScheduler.schedule]`.
- **Frozen tests**:
  - `[test: test/unit/model/flashcard/fsrs_scheduler_test.dart]` (all rating orderings, clamping, calendar invariance, invalid parameters)
  - `[test: test/unit/model/flashcard/flashcard_model_test.dart]` (review stamping via clock, review persistence across `loadCards`)
  - `[test: test/unit/controller/flashcard_controller_test.dart]`
  - `[test: test/unit/controller/flashcard_progress_bridge_test.dart]`
  - `[test: integration_test/scenarios/scenario_a_spanish_test.dart]`

---

### 3.2 Fill-in-the-blank evaluation (tokenization, slots, distractors, correctness check)

- **Purpose**: Tokenize sentence templates around blank positions, manage interactive placement/removal of word-bank and distractor tiles in slots, and evaluate submitted slot selections against accepted answers `[src: lib/src/model/fillinblank/fill_in_blank_model.dart:FillInBlankModel]` `[src: lib/src/model/fillinblank/answer_checker.dart:AnswerChecker]`.
- **Source files**: `lib/src/model/fillinblank/answer_checker.dart` (`AnswerChecker`), `lib/src/model/fillinblank/fill_in_blank_model.dart` (`FillInBlankModel`), `lib/src/view/fill_in_blank_view.dart` (`FillInBlankView`), `lib/src/data/demo/demo_fill_in_blank_set.dart` (`demoFillInBlankSet`), `lib/src/contract/domain_contract.dart` (`Blank`, `Sentence`, `WordTile`, `FillInBlankExercise`, `SlotOccupiedException`, `IncompleteSentenceException`).
- **Inputs and outputs**:
  - `loadExercise(FillInBlankExercise exercise, {List<WordTile> wordBank = const []})` -> shuffles `wordBank` once with `_random` and clears `_placedTiles` and evaluation state `[src: lib/src/model/fillinblank/fill_in_blank_model.dart:FillInBlankModel.loadExercise]`.
  - `placeTile(WordTile tile, int slotIndex)` / `placeInFirstEmptySlot(WordTile tile)` / `removeTile(int slotIndex)` -> mutates `_placedTiles` (`Map<int, WordTile>`) `[src: lib/src/model/fillinblank/fill_in_blank_model.dart:FillInBlankModel.placeTile]`.
  - `submit()` -> returns `bool` (`isCorrect`), populates `getSlotResults()` (`Map<int, bool>`), sets `isEvaluated() == true`, and populates `getCorrectSentence()` (`String?`) when incorrect `[src: lib/src/model/fillinblank/fill_in_blank_model.dart:FillInBlankModel.submit]`.
- **Exact rules as implemented**:
  - **Tokenization**: Both `FillInBlankView` (rendering) and `FillInBlankModel._buildCorrectSentence` (post-failure reconstruction) split `exercise.sentence.text` on single ASCII space: `tokens = exercise.sentence.text.split(' ')`. Each `Blank` in `exercise.sentence.blanks` identifies a token index via `blank.position`; `FillInBlankView` maps `blanks[i].position -> slot i` `[src: lib/src/view/fill_in_blank_view.dart:_FillInBlankViewState.build]` `[src: lib/src/model/fillinblank/fill_in_blank_model.dart:FillInBlankModel._buildCorrectSentence]`.
  - **Slots**: Slot indices are `0 .. blanks.length - 1` (indices into `sentence.blanks`, not `Blank.position`). `placeInFirstEmptySlot` selects the smallest `i` in `0 .. blanks.length - 1` not present in `_placedTiles` `[src: lib/src/model/fillinblank/fill_in_blank_model.dart:FillInBlankModel.placeInFirstEmptySlot]`.
  - **Distractors and word bank**: `WordTile.isDistractor` marks distractor tiles in data fixtures, while `FillInBlankModel` tracks availability strictly by tile `id`: `getAvailableTiles()` returns `_bank.where((t) => !placedIds.contains(t.id))` in the shuffled `_bank` order `[src: lib/src/contract/domain_contract.dart:WordTile]` `[src: lib/src/model/fillinblank/fill_in_blank_model.dart:FillInBlankModel.getAvailableTiles]`.
  - **Correctness check**:
    ```text
    normalize(s) = s.trim().toLowerCase()
    compare(input, blank) =
        normalize(input) == normalize(blank.correctAnswer)
        OR exists alt in blank.acceptedAlternatives: normalize(input) == normalize(alt)

    For each slot i in 0 .. blanks.length - 1:
      results[i] = compare(_placedTiles[i].text, blanks[i])
    isCorrect = all results[i] == true
    correctSentence = isCorrect ? null : tokens[blank.position := blank.correctAnswer].join(' ')
    ```
    `[src: lib/src/model/fillinblank/answer_checker.dart:AnswerChecker.compare]` `[src: lib/src/model/fillinblank/fill_in_blank_model.dart:FillInBlankModel.submit]`
- **Numbered pseudocode** `[src: lib/src/model/fillinblank/fill_in_blank_model.dart:FillInBlankModel]`:
  1. On `loadExercise(ex, wordBank)`: store `ex`, copy and shuffle `wordBank` with `_random`, clear `_placedTiles` and evaluation flags, emit `'loadExercise'`.
  2. On `placeInFirstEmptySlot(tile)`: verify loaded and `!_isEvaluated`; scan `i = 0 .. blanks.length - 1` for first empty key in `_placedTiles` (throw `StateError` if full); verify `tile.id` not already in `_placedTiles`; set `_placedTiles[target] = tile`; emit `'placeInFirstEmptySlot'`; return `target`.
  3. On `removeTile(slotIndex)`: verify loaded, `!_isEvaluated`, and `0 <= slotIndex < blanks.length`; remove key; if nothing removed return silently; else emit `'removeTile'`.
  4. On `submit()`: verify loaded and `!_isEvaluated`; count missing keys in `0 .. blanks.length - 1`; if `emptyCount > 0` throw `IncompleteSentenceException(emptyCount, ...)`.
  5. For each `i in 0 .. blanks.length - 1`, compute `results[i] = _answerChecker.compare(_placedTiles[i].text, blanks[i])`.
  6. Store unmodifiable `_slotResults`, set `_isCorrect = results.values.every((ok) => ok)`, set `_isEvaluated = true`, compute `_correctSentence` if `!_isCorrect`, emit `'submit'`, return `_isCorrect`.
- **Worked example** (using DEMO item `fib-es-2-5` `[src: lib/src/data/demo/demo_fill_in_blank_set.dart:demoFillInBlankSet]`):
  - Sentence: `'Mi hermano ___ pan y ___ queso'` -> `tokens = ['Mi', 'hermano', '___', 'pan', 'y', '___', 'queso']` (7 tokens).
  - Blanks: `slot 0 -> Blank(position: 2, correctAnswer: 'come')`, `slot 1 -> Blank(position: 5, correctAnswer: 'compra')`.
  - Word bank contains `come`, `compra`, and distractors `bebe`, `canta`.
  - Suppose a test/caller places a tile with text `'  COME '` in slot 0 and distractor `'bebe'` in slot 1, then calls `submit()` `[src: lib/src/model/fillinblank/answer_checker.dart:AnswerChecker.compare]` `[src: lib/src/model/fillinblank/fill_in_blank_model.dart:FillInBlankModel.submit]`:
    - `results[0] = compare('  COME ', Blank(correctAnswer: 'come'))` -> `normalize('  COME ') == 'come'` -> `true`.
    - `results[1] = compare('bebe', Blank(correctAnswer: 'compra'))` -> `'bebe' == 'compra'` -> `false`.
    - `isCorrect = (true && false) = false`, `isEvaluated = true`.
    - `_buildCorrectSentence` replaces `tokens[2] = 'come'`, `tokens[5] = 'compra'` -> `'Mi hermano come pan y compra queso'`.
- **Complexity**: Let $B$ be `blanks.length`, $W$ be `wordBank.length`, $T$ be token count, and $A$ total alternatives across blanks. `loadExercise` is $O(W)$ (Fisher-Yates shuffle); `placeInFirstEmptySlot` is $O(B)$; `getAvailableTiles` is $O(W + B)$; `submit` is $O(B + A + T)$ `[src: lib/src/model/fillinblank/fill_in_blank_model.dart:FillInBlankModel]`.
- **Edge cases and error behaviour**:
  - Calling `placeTile`, `placeInFirstEmptySlot`, `removeTile`, `submit`, or `reset` before `loadExercise` throws `StateError` `[src: lib/src/model/fillinblank/fill_in_blank_model.dart:FillInBlankModel._requireLoaded]`.
  - Calling `placeTile`, `placeInFirstEmptySlot`, `removeTile`, or `submit` after `submit` (`_isEvaluated == true`) throws `StateError` until `reset()` or `loadExercise()` `[src: lib/src/model/fillinblank/fill_in_blank_model.dart:FillInBlankModel._requireEditable]`.
  - Out-of-range `slotIndex` throws `RangeError`; occupied slot in `placeTile` throws `SlotOccupiedException`; duplicate `tile.id` already placed throws `ArgumentError`; empty slot in `removeTile` is a no-op with no event; unfilled slots on `submit` throw `IncompleteSentenceException` `[src: lib/src/model/fillinblank/fill_in_blank_model.dart:FillInBlankModel]`.
  - `split(' ')` does not strip punctuation attached to `___` (open issue 29; DEMO fixtures avoid attached punctuation) `[src: lib/src/data/demo/demo_fill_in_blank_set.dart:demoFillInBlankSet]`.
- **Frozen tests**:
  - `[test: test/unit/model/fillinblank/fill_in_blank_evaluation_test.dart]`
  - `[test: test/unit/model/fillinblank/fill_in_blank_model_session_test.dart]`
  - `[test: test/unit/controller/fill_in_blank_controller_test.dart]`
  - `[test: test/unit/controller/fill_in_blank_progress_bridge_test.dart]`
  - `[test: integration_test/scenarios/scenario_a_spanish_test.dart]`

---

### 3.3 Similarity scoring and the pronunciation pass decision

- **Purpose**: Normalize a local speech transcription and target phrase, compute normalized Levenshtein similarity in `[0.0, 1.0]`, and decide pass/fail against `_passThreshold` without calling remote assessment services `[src: lib/src/model/pronunciation/speech_evaluation_model.dart:SpeechEvaluationModel]`.
- **Source files**: `lib/src/model/pronunciation/speech_evaluation_model.dart` (`SpeechEvaluationModel`), `lib/src/model/pronunciation/speech_session_state.dart` (`SpeechSessionStatus`, `SpeechFailure`), `lib/src/model/pronunciation/speech_recognizer.dart` (`SpeechRecognizer`), `lib/src/model/pronunciation/speech_transcriber.dart` (`SpeechTranscriber`, `SyncRecognizerTranscriber`), `lib/src/model/pronunciation/audio_capture.dart` (`AudioCapture`), `lib/src/contract/domain_contract.dart` (`PronunciationExercise`, `PronunciationResult`, `AudioHardwareException`, `ModelInitializationException`).
- **Inputs and outputs**:
  - Inputs: `rawTranscript` (returned by `SpeechRecognizer.transcribe(audio)` or `SpeechTranscriber.transcribeAsync(audio)`) and active `PronunciationExercise.phrase` `[src: lib/src/model/pronunciation/speech_evaluation_model.dart:SpeechEvaluationModel._scoreTranscript]`.
  - Output: `PronunciationResult(score: double, recognizedText: rawTranscript, feedback: passed ? 'Pass' : 'Fail', passed: bool)`; on pass, adds current phrase index to `_completed` `[src: lib/src/model/pronunciation/speech_evaluation_model.dart:SpeechEvaluationModel._scoreTranscript]`.
- **Exact constants and formulas as implemented** `[src: lib/src/model/pronunciation/speech_evaluation_model.dart:SpeechEvaluationModel]`:
  - Constants:
    - `_passThreshold = 0.80`
    - `_punctuationPattern = RegExp(r'''[¡!¿?.,;:"'«»]''')`
    - `_whitespacePattern = RegExp(r'\s+')`
  - Normalization and scoring:
    ```text
    normalize(s) = s.toLowerCase()
                    .replaceAll(_punctuationPattern, '')
                    .replaceAll(_whitespacePattern, ' ')
                    .trim()

    a = normalize(rawTranscript)
    b = normalize(exercise.phrase)
    d = levenshteinDistance(a, b)          // unit cost 1 for insert, delete, substitute
    maxLen = max(a.length, b.length)
    score = (maxLen == 0) ? 0.0 : (maxLen - d) / maxLen
    passed = (score >= 0.80)
    ```
    Accented characters (such as `í`, `á`, `ñ`) are preserved by `toLowerCase()` and not stripped by `_punctuationPattern` `[src: lib/src/model/pronunciation/speech_evaluation_model.dart:SpeechEvaluationModel._normalize]`.
- **Numbered pseudocode** `[src: lib/src/model/pronunciation/speech_evaluation_model.dart:SpeechEvaluationModel]`:
  1. Transcribe captured audio locally (`_speechRecognizer.transcribe` or `_transcriber.transcribeAsync`); do not call `_azureAssessor`.
  2. Normalize `rawTranscript` -> `a` and `exercise.phrase` -> `b`.
  3. Compute `d = _levenshteinDistance(a, b)` via two-row dynamic programming (`v0`, `v1` of length `b.length + 1`).
  4. Set `maxLen = max(a.length, b.length)`; set `score = (maxLen == 0) ? 0.0 : (maxLen - d) / maxLen`.
  5. Set `passed = (score >= 0.80)`, `feedback = passed ? 'Pass' : 'Fail'`.
  6. Store `_lastResult = PronunciationResult(score, rawTranscript, feedback, passed)`; if `passed`, add current index to `_completed`; emit `'evaluateSpeech'`.
- **Worked example** (with DEMO phrase `'buenos días'` `[src: lib/src/data/demo/demo_pronunciation_set.dart:demoPronunciationSet]`):
  - Target `exercise.phrase = 'buenos días'` -> `b = 'buenos días'` (`b.length = 11`).
  - Case 1 (pass at threshold): suppose `rawTranscript = '¡Buenos dias!'`:
    - `a = 'buenos dias'` (`a.length = 11`; `í` vs `i` differs at index 8).
    - `d = 1`, `maxLen = 11`.
    - `score = (11 - 1) / 11 = 10 / 11 ≈ 0.9091 >= 0.80` -> `passed = true`, `feedback = 'Pass'`, `recognizedText = '¡Buenos dias!'`.
  - Case 2 (DEMO odd-attempt failure `[src: lib/src/data/demo/demo_speech_engine.dart:DemoSpeechEngine.transcribe]`): for `'hola'` (`b.length = 4`), `DemoSpeechEngine` returns `'ho'` (`a.length = 2`) on attempt 1:
    - `d = 2`, `maxLen = 4`.
    - `score = (4 - 2) / 4 = 0.50 < 0.80` -> `passed = false`, `feedback = 'Fail'`.
  - Case 3 (exact boundary from frozen test): target `'gatos'` (`5`), actual `'gatas'` (`5`): `d = 1`, `maxLen = 5`, `score = (5 - 1) / 5 = 0.80 >= 0.80` -> `passed = true` `[test: test/unit/model/pronunciation/similarity_scoring_test.dart]`.
- **Complexity**: Let $m = |a|$ and $n = |b|$. `_levenshteinDistance` takes $O(mn)$ time and $O(n)$ space (`v0`, `v1` of size `n + 1`) `[src: lib/src/model/pronunciation/speech_evaluation_model.dart:SpeechEvaluationModel._levenshteinDistance]`.
- **Edge cases and error behaviour**:
  - `loadExercise` and `loadPhraseSet` throw `StateError` if status is not `idle`, and `ArgumentError` if list is empty or any phrase normalizes to empty string `''` `[src: lib/src/model/pronunciation/speech_evaluation_model.dart:SpeechEvaluationModel._loadSet]`.
  - Empty `rawTranscript` against non-empty target gives `d = maxLen`, `score = 0.0`, `passed = false`; `maxLen == 0` guards against division by zero returning `0.0` `[src: lib/src/model/pronunciation/speech_evaluation_model.dart:SpeechEvaluationModel._scoreTranscript]`.
  - In `evaluateSpeech`, `ModelInitializationException` from `_speechRecognizer.transcribe` propagates synchronously without mutating state; in `startRecording`/`stopRecording`, `AudioHardwareException` sets `_failure = SpeechFailure.microphone` and `ModelInitializationException` sets `_failure = SpeechFailure.recognizer`, returning status to `idle` and emitting `'recordingFailed'` `[src: lib/src/model/pronunciation/speech_evaluation_model.dart:SpeechEvaluationModel._runStopRecording]`.
  - `nextPhrase()` throws `StateError` unless `_completed.contains(_index)`; `skipPhrase()` adds `_index` to `_completed` and advances without double counting `[src: lib/src/model/pronunciation/speech_evaluation_model.dart:SpeechEvaluationModel.nextPhrase]` `[src: lib/src/model/pronunciation/speech_evaluation_model.dart:SpeechEvaluationModel.skipPhrase]`.
- **Frozen tests**:
  - `[test: test/unit/model/pronunciation/similarity_scoring_test.dart]`
  - `[test: test/unit/model/pronunciation/speech_evaluation_session_test.dart]`
  - `[test: test/unit/controller/speech_evaluation_controller_test.dart]`
  - `[test: test/unit/controller/pronunciation_progress_bridge_test.dart]`
  - `[test: test/unit/data/demo_speech_engine_test.dart]`
  - `[test: integration_test/scenarios/scenario_a_spanish_test.dart]`
  - `[test: integration_test/edge/mic_denial_test.dart]`
  - `[test: integration_test/perf/speech_feedback_test.dart]`

---

### 3.4 Hierarchical completion rules (class, lesson, module, module-test gating)

- **Purpose**: Determine completion across the curriculum hierarchy (class -> lesson -> module), compute overall/language/module completion percentages, score module tests, and enforce prerequisite completion locks before starting a module test `[src: lib/src/model/progress/completion_rules_engine.dart:CompletionRulesEngine]` `[src: lib/src/model/progress/user_progress_model.dart:UserProgressModel]` `[src: lib/src/model/test/test_scoring_model.dart:TestScoringModel]`.
- **Source files**: `lib/src/model/progress/completion_rules_engine.dart`, `lib/src/model/progress/curriculum_outline.dart`, `lib/src/model/progress/user_progress_model.dart`, `lib/src/model/test/test_scoring_model.dart`, `lib/src/data/demo/demo_curriculum_outline.dart`, `lib/src/data/demo/demo_module_test.dart`, `lib/src/contract/domain_contract.dart`.
- **Inputs and outputs**:
  - Class completion: `(String classId, int completedItems)` -> updates `_completedAt[classId]` and enqueues sync record if newly complete `[src: lib/src/model/progress/user_progress_model.dart:UserProgressModel.recordClassProgress]`.
  - Test scoring & module completion: `TestScoringModel.finishTest()` -> `TestAttempt(score, passed)`; `UserProgressModel.recordTestAttempt(attempt)` -> appends `_history`, adds `module.id` to `_passedModules` if `attempt.passed`, enqueues sync record `[src: lib/src/model/test/test_scoring_model.dart:TestScoringModel.finishTest]` `[src: lib/src/model/progress/user_progress_model.dart:UserProgressModel.recordTestAttempt]`.
  - Test gating: `UserProgressModel.getTestLock(testId)` -> `null` (unlocked) or `PrerequisiteNotMetException(module.id, firstIncompleteClassId)` `[src: lib/src/model/progress/user_progress_model.dart:UserProgressModel.getTestLock]`.
- **Exact rules and formulas as implemented**:
  - **Class completion** (`CompletionRulesEngine`):
    - `'flashcard'`: `ratingsCount >= totalCards` (distinct cards rated at least once; bridged on deck remaining `> 0 -> 0`).
    - `'fillInBlank'`: `submittedCount >= totalExercises` (distinct exercises submitted).
    - `'pronunciation'`: `evaluatedCount >= totalPhrases` (distinct phrases passed or skipped).
    - Sticky once `_completedAt.containsKey(classId)` `[src: lib/src/model/progress/completion_rules_engine.dart:CompletionRulesEngine]` `[src: lib/src/model/progress/user_progress_model.dart:UserProgressModel.recordClassProgress]`.
  - **Lesson completion**:
    - `allClassesComplete = every studyClass in lesson.classes has _completedAt.containsKey(studyClass.id)`.
    - `isLessonComplete(allClassesComplete)` returns `allClassesComplete`. (Only completed classes are added to `LessonCompletion.classes`.) `[src: lib/src/model/progress/user_progress_model.dart:UserProgressModel._buildLessonCompletion]`
  - **Module test scoring & module completion**:
    - `score = ((100.0 * correctCount) / test.questions.length).round()` (unanswered questions count as incorrect).
    - `passed = (score >= test.passingScore)` (DEMO `demoModuleTest` sets `passingScore = 70`; the SRS specifies no numeric threshold).
    - `isModuleComplete(attempt.passed)` returns `attempt.passed`; `_passedModules.add(module.id)` is sticky per loaded user `[src: lib/src/model/test/test_scoring_model.dart:TestScoringModel.getScore]` `[src: lib/src/model/test/test_scoring_model.dart:TestScoringModel.finishTest]` `[src: lib/src/data/demo/demo_module_test.dart:demoModuleTest]`.
  - **Percentage rollup (`UserProgressModel._percent`)**:
    - Each `OutlineModule` contributes `1` unit for its test (`done++` if `module.id` in `_passedModules`) plus `1` unit for each `OutlineClass` across its lessons (`done++` if `studyClass.id` in `_completedAt`). Lessons themselves are not separate units.
    - If `_userId == null` or `units == 0`, returns `0.0`; else returns `(done / units) * 100` (unrounded `double`) `[src: lib/src/model/progress/user_progress_model.dart:UserProgressModel._percent]`.
  - **Module-test prerequisite gating**:
    - `getTestLock(testId)` finds `module = _modulesByTestId[testId]` and scans `module.lessons` -> `lesson.classes` in outline order, returning `PrerequisiteNotMetException(module.id, studyClass.id)` for the first class where `!isClassComplete(studyClass.id)` (note `isClassComplete` is always `false` if `_userId == null`). If every class is complete (or the module has zero classes), returns `null` `[src: lib/src/model/progress/user_progress_model.dart:UserProgressModel.getTestLock]`.
    - `TestScoringModel.startTest` checks `_prerequisiteCheck?.call(test.id)` first and throws the returned exception before modifying state or emitting `'startTest'` `[src: lib/src/model/test/test_scoring_model.dart:TestScoringModel.startTest]`.
- **Numbered pseudocode**:
  1. On `recordClassProgress(classId, completedItems)`: verify `_userId != null`, known `classId`, `completedItems >= 0`; if already in `_completedAt`, return; evaluate `CompletionRulesEngine` for `classType` against `itemCount`; if true, store `_completedAt[classId] = _clock()`, enqueue `'class'` item, emit `'recordClassProgress'`.
  2. On `getTestLock(testId)`: look up owning `OutlineModule`; iterate lessons and classes in order; return `PrerequisiteNotMetException(module.id, studyClass.id)` on first incomplete class; otherwise return `null`.
  3. On `startTest(test, userId)`: if `_prerequisiteCheck?.call(test.id)` is non-null, throw it; validate non-empty questions, non-blank `userId`, and exactly one `isCorrect` option per question; initialize session and emit `'startTest'`.
  4. On `finishTest()`: compute `score = ((100.0 * correctCount) / questions.length).round()`, `passed = score >= test.passingScore`, create `TestAttempt`, store `_lastAttempt`, set `_finished = true`, emit `'finishTest'`.
  5. On `recordTestAttempt(attempt)`: verify `_userId != null`, known `testId`, matching `userId`; append to `_history`; if `attempt.passed`, add `module.id` to `_passedModules`; enqueue `'testAttempt'` item; emit `'recordTestAttempt'`.
- **Worked example** (against `demoCurriculumOutline` and `demoModuleTest` `[src: lib/src/data/demo/demo_curriculum_outline.dart:demoCurriculumOutline]` `[src: lib/src/data/demo/demo_module_test.dart:demoModuleTest]`):
  - `demoCurriculumOutline` has two modules:
    - `m-es-1` (`languageCode: 'es'`, `testId: 't-es-1'`): `l-es-1` (`c-es-1` itemCount 3, `c-es-2` itemCount 5) and `l-es-2` (`c-es-3` itemCount 4). Units in `m-es-1` = 1 (test) + 3 (classes) = 4.
    - `m-fr-1` (`languageCode: 'fr'`, `testId: 't-fr-1'`): `l-fr-1` (`c-fr-1` itemCount 8). Units in `m-fr-1` = 1 (test) + 1 (class) = 2. Total overall units = 6.
  - After completing `c-es-1` (3/3) and `c-es-2` (5/5):
    - `l-es-1` is complete (`isLessonComplete(true) == true`); `l-es-2` is incomplete (`c-es-3` incomplete).
    - `getTestLock('t-es-1')` returns `PrerequisiteNotMetException('m-es-1', 'c-es-3')` -> `startTest` throws.
    - `m-es-1` percent = `(2 / 4) * 100 = 50.0%`; `getLanguagePercent('es') = 50.0%`; `getOverallPercent() = (2 / 6) * 100 = 33.333...%`.
  - After completing `c-es-3` (4/4): `getTestLock('t-es-1') == null` (unlocked); `m-es-1` percent = `(3 / 4) * 100 = 75.0%`.
  - Learner takes `t-es-1` (4 questions, `passingScore: 70`) and answers 3 of 4 correctly:
    - `score = ((100.0 * 3) / 4).round() = 75`. `passed = (75 >= 70) = true`.
    - `_passedModules.add('m-es-1')`; `m-es-1` percent = `(4 / 4) * 100 = 100.0%`; `getOverallPercent() = (4 / 6) * 100 = 66.666...%`.
- **Complexity**: Let $M$ be module count and $C$ total classes in the outline. `getTestLock` is $O(C_{module})$; `_percent` and `getUserProgress` are $O(M + C + H)$ where $H = |\text{\_history}|$; `recordClassProgress` is $O(1)$ `[src: lib/src/model/progress/user_progress_model.dart:UserProgressModel]`.
- **Edge cases and error behaviour**:
  - `recordClassProgress` throws `StateError` when `_userId == null` or unsupported `classType`, and `ArgumentError` on unknown `classId` or `completedItems < 0` `[src: lib/src/model/progress/user_progress_model.dart:UserProgressModel.recordClassProgress]`.
  - `recordClassProgress` accepts `completedItems > itemCount` and `itemCount == 0` (since check is `>=`); `CurriculumOutline` performs no duplicate-id check (open issues 21 and 22) `[src: lib/src/model/progress/completion_rules_engine.dart:CompletionRulesEngine]` `[src: lib/src/model/progress/curriculum_outline.dart:CurriculumOutline]`.
  - `recordTestAttempt` throws `StateError` if `_userId == null`, and `ArgumentError` if `testId` is unknown or `attempt.userId != _userId` `[src: lib/src/model/progress/user_progress_model.dart:UserProgressModel.recordTestAttempt]`.
  - `TestScoringModel.startTest` throws `ArgumentError` for empty `questions`, blank `userId`, or any question without exactly 1 `isCorrect` option `[src: lib/src/model/test/test_scoring_model.dart:TestScoringModel.startTest]`.
  - In `PontisAppMain.build`, `TestScoringModel` receives `prerequisiteCheck: progressModel.getTestLock`; without injection, `TestScoringModel` treats all tests as unlocked (open issue 40) `[src: lib/src/model/test/test_scoring_model.dart:TestScoringModel]` `[src: lib/src/entrypoint/pontis_app_main.dart:PontisAppMain.build]`.
- **Frozen tests**:
  - `[test: test/unit/model/progress/completion_rules_engine_test.dart]`
  - `[test: test/unit/model/progress/user_progress_model_test.dart]`
  - `[test: test/unit/model/progress/user_progress_test_lock_test.dart]`
  - `[test: test/unit/model/test/test_scoring_model_test.dart]`
  - `[test: test/unit/model/test/test_scoring_session_test.dart]`
  - `[test: test/unit/controller/user_progress_controller_test.dart]`
  - `[test: test/unit/controller/test_progress_bridge_test.dart]`
  - `[test: integration_test/scenarios/scenario_a_spanish_test.dart]`
  - `[test: integration_test/scenarios/scenario_c_module_test_gating_test.dart]`

---

### 3.5 Offline sync queue (enqueue, flush, retry counter) as implemented

- **Purpose**: Buffer offline progress mutations (`ProgressRecord` wrapped in `SyncQueueItem`) in memory and flush them in batches through `ProgressSyncService`, tracking per-item failures with a `retryCount` increment `[src: lib/src/model/progress/sync_queue_manager.dart:SyncQueueManager]`.
- **Source files**: `lib/src/model/progress/sync_queue_manager.dart` (`SyncQueueManager`), `lib/src/model/progress/progress_sync_service.dart` (`ProgressSyncService`), `lib/src/model/progress/user_progress_model.dart` (`UserProgressModel._enqueue`, `syncPendingProgress`, `purgeUserData`), `lib/src/data/demo/demo_progress_sync_service.dart` (`DemoProgressSyncService`), `lib/src/contract/domain_contract.dart` (`ProgressRecord`, `SyncQueueItem`, `SyncNetworkException`).
- **Inputs and outputs**:
  - `enqueue(SyncQueueItem item)` -> appends `item` to `_pending` (no return value) `[src: lib/src/model/progress/sync_queue_manager.dart:SyncQueueManager.enqueue]`.
  - `flushQueue()` -> `Future<void>`; pushes snapshot batch to `_service.pushRecords(batch)`; on success removes pushed items; on failure increments `retryCount` on those items and rethrows `[src: lib/src/model/progress/sync_queue_manager.dart:SyncQueueManager.flushQueue]`.
  - `discardUserItems(String userId)` -> returns count of removed items matching `userId` `[src: lib/src/model/progress/sync_queue_manager.dart:SyncQueueManager.discardUserItems]`.
- **Exact rules as implemented**:
  - `enqueue` performs `_pending.add(item)` with **no deduplication** `[src: lib/src/model/progress/sync_queue_manager.dart:SyncQueueManager.enqueue]`.
  - `UserProgressModel._enqueue` creates `id = '${userId}_${entityType}_${entityId}_${t.microsecondsSinceEpoch}'` and enqueues `SyncQueueItem(id: id, record: record, createdAt: t, retryCount: 0)` `[src: lib/src/model/progress/user_progress_model.dart:UserProgressModel._enqueue]`.
  - `flushQueue()` tracks the batch using object-identity (`Set<SyncQueueItem>.identity()..addAll(batch)`):
    - Items enqueued *during* an in-flight `pushRecords` call are not in `inBatch`, so they remain pending untouched (`retryCount` unchanged) whether the flush succeeds or fails.
    - Items removed by `discardUserItems` during an in-flight `pushRecords` call are absent from `_pending` after the call and are never resurrected or retried.
    - On any `Object` failure in `pushRecords`, each item in `_pending` present in `inBatch` is replaced in place with `SyncQueueItem(id: old.id, record: old.record, createdAt: old.createdAt, retryCount: old.retryCount + 1)`, preserving FIFO order, and the caught object is rethrown unchanged `[src: lib/src/model/progress/sync_queue_manager.dart:SyncQueueManager.flushQueue]`.
  - **Features explicitly absent in code**: no dead-letter queue, no retry cap, no exponential backoff, no connectivity detection, no automatic reconnect/auto-sync (only explicit manual `UserProgressController.operation('sync')`), and concurrent `flushQueue()` calls are unsupported at `SyncQueueManager` (prevented by `UserProgressModel._syncing`) `[src: lib/src/model/progress/sync_queue_manager.dart:SyncQueueManager.flushQueue]` `[src: lib/src/model/progress/user_progress_model.dart:UserProgressModel.syncPendingProgress]`.
- **Numbered pseudocode** `[src: lib/src/model/progress/user_progress_model.dart:UserProgressModel.syncPendingProgress]` `[src: lib/src/model/progress/sync_queue_manager.dart:SyncQueueManager.flushQueue]`:
  1. In `UserProgressModel.syncPendingProgress()`: if `_syncing` is true or `_syncQueueManager.getPendingItems().isEmpty`, return immediately with no event.
  2. Set `_lastSyncError = null`, `_syncing = true`, emit `'syncPendingProgress'`.
  3. Call `SyncQueueManager.flushQueue()`:
     - 3a. If `_pending.isEmpty`, return.
     - 3b. Snapshot `batch = List.unmodifiable(_pending)` and `inBatch = Set.identity()..addAll(batch)`.
     - 3c. `await _service.pushRecords(batch)`.
     - 3d. If step 3c throws `e`: for each `i` in `0 .. _pending.length - 1`, if `inBatch.contains(_pending[i])`, replace `_pending[i]` with copy having `retryCount: old.retryCount + 1`; rethrow `e`.
     - 3e. If step 3c succeeds: `_pending.removeWhere(inBatch.contains)`.
  4. In `UserProgressModel`: catch `Exception` into `_lastSyncError` (non-`Exception` errors propagate); in `finally`, set `_syncing = false` and emit `'syncPendingProgress'`.
- **Worked example** (with `DemoProgressSyncService(failFirstPushes: 1)` `[src: lib/src/data/demo/demo_progress_sync_service.dart:DemoProgressSyncService]`):
  - Learner completes `c-es-1`: `enqueue` adds `q1` (`retryCount: 0`). Pending count = `1`.
  - Learner taps `'Sync now'` (`syncPendingProgress()`):
    - `_syncing = true`; `batch = [q1]`; `DemoProgressSyncService.pushRecords([q1])` waits `600 ms`, decrements `_remainingFailures` `1 -> 0`, and throws `SyncNetworkException`.
    - `flushQueue` replaces `_pending[0]` with `q1'` (`retryCount: 0 + 1 = 1`) and rethrows; `UserProgressModel` sets `_lastSyncError = SyncNetworkException(...)`, `_syncing = false`. Pending items = `[q1'(retryCount=1)]`.
  - Learner completes `c-es-2` (`enqueue` adds `q2` with `retryCount: 0`), then taps `'Sync now'` again:
    - `batch = [q1'(retryCount=1), q2(retryCount=0)]`.
    - `DemoProgressSyncService.pushRecords` waits `600 ms` and succeeds (`_remainingFailures == 0`).
    - `_pending.removeWhere(inBatch.contains)` empties `_pending`; `_lastSyncError == null`, pending count = `0`.
- **Complexity**: Let $N = |\text{\_pending}|$ and $K = |\text{batch}|$. `enqueue` is $O(1)$ amortized; `flushQueue` snapshot, `removeWhere`, and failure replacement are $O(N + K)$ (`inBatch` identity-set lookup is $O(1)$ expected); `discardUserItems` is $O(N)$ `[src: lib/src/model/progress/sync_queue_manager.dart:SyncQueueManager]`.
- **Edge cases and error behaviour**:
  - `flushQueue()` on an empty queue completes immediately with zero service calls `[src: lib/src/model/progress/sync_queue_manager.dart:SyncQueueManager.flushQueue]`.
  - `syncPendingProgress()` works even when `_userId == null` (e.g., pending items queued before switching/clearing user) `[src: lib/src/model/progress/user_progress_model.dart:UserProgressModel.syncPendingProgress]`.
  - `discardUserItems(userId)` throws `ArgumentError` if `userId.trim().isEmpty` `[src: lib/src/model/progress/sync_queue_manager.dart:SyncQueueManager.discardUserItems]`.
  - An in-flight `pushRecords` call is not cancelled if `purgeUserData` runs mid-flush (observation `O-H5`) `[src: lib/src/model/progress/user_progress_model.dart:UserProgressModel.purgeUserData]`.
- **Frozen tests**:
  - `[test: test/unit/model/progress/sync_queue_manager_test.dart]`
  - `[test: test/unit/model/progress/user_progress_model_test.dart]`
  - `[test: test/unit/model/progress/user_progress_purge_test.dart]`
  - `[test: integration_test/scenarios/scenario_b_offline_sync_test.dart]`
  - `[test: integration_test/edge/sync_idempotency_test.dart]`

---

## 4. Deviations from the SRS and from the guide

| Item | Expected (SRS / Guide) | Actual in code | Source tag |
|---|---|---|---|
| **Sync retry & backoff** | Guide: dead-letter queue, exponential backoff, deduplication on enqueue | Not implemented; `SyncQueueManager` only increments `retryCount + 1` in place on failure and appends unconditionally on `enqueue`; concurrent `flushQueue` unsupported (guarded by `UserProgressModel._syncing`) | `[src: lib/src/model/progress/sync_queue_manager.dart:SyncQueueManager]` `[test: test/unit/model/progress/sync_queue_manager_test.dart]` |
| **Connectivity & auto-sync** | SRS §3.2.6.2, §3.4.4, §4.1: connectivity detection and automatic sync on reconnect | Not implemented; `syncPendingProgress` is triggered manually via `'sync'` action (`Sync now` button); `DemoProgressSyncService` simulates failures via a counter | `[src: lib/src/model/progress/user_progress_model.dart:UserProgressModel.syncPendingProgress]` `[src: lib/src/data/demo/demo_progress_sync_service.dart:DemoProgressSyncService]` |
| **Persistence & Supabase upserts** | SRS §3.1.3, §3.4 & Guide: Supabase PostgreSQL persistence, upserts, local DB cache, offline tokens | Not implemented; `PontisSupabaseClient`, `ContentRepository`, `ProgressRepository`, `UserRepository` throw `UnimplementedError`; all progress, auth, onboarding, and FSRS `_reviews` are in-memory per app run | `[src: lib/src/data/supabase_client.dart:PontisSupabaseClient]` `[src: lib/src/data/progress_repository.dart:ProgressRepository]` `[src: lib/src/model/progress/user_progress_model.dart:UserProgressModel]` |
| **Auth state enum, SSO, MFA & settings** | Guide: explicit auth state enum; SRS §3.2.5.3: SSO, MFA, persistent Keychain/Keystore session, account settings screen | No auth state enum (state derived from `_currentUser`, `_currentSession`, `_busy`, `_pendingDeletion`, `_lastError`); `InMemoryDemoAuthService` only; no SSO, MFA, or persisted tokens; deletion UI unreachable in composed app (`O-H1`) | `[src: lib/src/model/auth/auth_session_model.dart:AuthSessionModel]` `[src: lib/src/data/demo/in_memory_demo_auth_service.dart:InMemoryDemoAuthService]` `[src: lib/src/view/app_flow_shell.dart:AppFlowShell]` |
| **Azure Edge Function score aggregation** | SRS §3.1.3, §3.1.4 & Guide: Azure Speech Pronunciation Assessment via Supabase Edge Function | Not implemented; `AzurePronunciationAssessor.assess` throws `UnimplementedError` and is injected into `SpeechEvaluationModel` (`unused_field`) without ever being called; scoring is local-only Levenshtein | `[src: lib/src/model/pronunciation/azure_pronunciation_assessor.dart:AzurePronunciationAssessor]` `[src: lib/src/model/pronunciation/speech_evaluation_model.dart:SpeechEvaluationModel]` `[test: test/unit/model/pronunciation/similarity_scoring_test.dart]` |
| **On-device speech engines & recorder** | SRS §3.1.3, §3.2.3: Vosk/Whisper on-device ASR and device mic recording | `VoskRecognizer.transcribe`, `WhisperRecognizer.transcribe`, `AudioRecorder`, and `SpeechService` throw `UnimplementedError`; composed app uses `DemoSpeechEngine` and `DemoAudioCapture` | `[src: lib/src/model/pronunciation/vosk_recognizer.dart:VoskRecognizer]` `[src: lib/src/model/pronunciation/whisper_recognizer.dart:WhisperRecognizer]` `[src: lib/src/data/demo/demo_speech_engine.dart:DemoSpeechEngine]` |
| **FSRS due-card queue & verification** | SRS §3.2.1.3: due-card queue, unlearned filtering, verified FSRS formula | `getDueCards` throws `UnimplementedError` in both `FSRSScheduler` and `FlashcardModel`; `FSRSScheduler` assumes on-time `r = 0.9` without elapsed-day decay; `_w` and formulas unverified against official FSRS reference (Open Issue 3) | `[src: lib/src/model/flashcard/fsrs_scheduler.dart:FSRSScheduler]` `[src: lib/src/model/flashcard/flashcard_model.dart:FlashcardModel.getDueCards]` |
| **Module test threshold & media** | Guide/assumed 80% threshold; SRS §3.2.4: Wikimedia images, audio clips, per-item `TestAttempt` logs | Pass threshold is each `Test`'s own `passingScore` (DEMO `demoModuleTest` uses `70`; SRS gives no number); image/audio questions show placeholders/disabled controls; `TestAttempt` stores aggregate score/passed only | `[src: lib/src/model/test/test_scoring_model.dart:TestScoringModel.finishTest]` `[src: lib/src/data/demo/demo_module_test.dart:demoModuleTest]` `[src: lib/src/view/test_scoring_view.dart:_TestScoringViewState._buildQuestionMedia]` |
| **Fill-in-blank explanation & punctuation** | SRS §3.2.2: Tatoeba dataset, sentence audio, dedicated grammar explanation, arbitrary punctuation | Uses 5 static DEMO exercises; audio button disabled; `FillInBlankView` renders `exercise.hint` as explanation; `split(' ')` requires space-delimited `___` tokens without attached punctuation | `[src: lib/src/view/fill_in_blank_view.dart:_FillInBlankViewState.build]` `[src: lib/src/data/demo/demo_fill_in_blank_set.dart:demoFillInBlankSet]` |
| **Curriculum hierarchy & removed stubs** | SRS §1.2 & Phase 2 UML: 3 modules/language from DB, `FlashcardClass`/`FillInBlankClass`/`PronunciationClass`/`ProgressReport` | `demoCurriculumOutline` defines 1 Spanish and 1 French module; the 4 unused skeleton classes were removed in Phase 8 (`reports/uml/final_model_drift.md`) and replaced by component models + controller bridges | `[src: lib/src/data/demo/demo_curriculum_outline.dart:demoCurriculumOutline]` `[src: lib/src/controller/flashcard_progress_bridge.dart:FlashcardProgressBridge]` |
| **Speech failure message display** | SRS §4.2-4: never expose raw error details to user | `SpeechEvaluationView._buildFailureBanner` renders raw `failureMessage` text under the localized failure title (`O-E2`) | `[src: lib/src/view/speech_evaluation_view.dart:_SpeechEvaluationViewState._buildFailureBanner]` |

---

## 5. Deferred and DEMO-only items

| Item | Status | Reason | Pointer (`docs/phase7_deferral_log.md` / code comment) |
|---|---|---|---|
| **Audio playback (`AudioPlayer`, reference & sentence audio)** | Deferred (3 stubs) | No player package; playback buttons disabled (`onPressed: null`) in `FillInBlankView`, `SpeechEvaluationView`, `TestScoringView` `[src: lib/src/audio/audio_player.dart:AudioPlayer]` | `docs/phase7_deferral_log.md` §1 stubs 1–3, §2c issue 27 |
| **Real microphone & speech engines (`AudioRecorder`, `SpeechService`, `VoskRecognizer`, `WhisperRecognizer`, `AzurePronunciationAssessor`)** | Deferred (7 stubs); DEMO wired | No native audio/ASR SDKs; local-only scoring ruling (PR1); composed app injects `DemoSpeechEngine`, `DemoAudioCapture`, and unused `AzurePronunciationAssessor` `[src: lib/src/model/pronunciation/vosk_recognizer.dart:VoskRecognizer]` `[src: lib/src/data/demo/demo_speech_engine.dart:DemoSpeechEngine]` | `docs/phase7_deferral_log.md` §1 stubs 4–7, 34–36; §2c issue 35; `speech_evaluation_model.dart` PR1 |
| **Supabase client & repositories (`PontisSupabaseClient`, `ContentRepository`, `ProgressRepository`, `UserRepository`)** | Deferred (13 stubs) | No Supabase project or credentials; no importer in composed app `[src: lib/src/data/supabase_client.dart:PontisSupabaseClient]` `[src: lib/src/data/progress_repository.dart:ProgressRepository]` | `docs/phase7_deferral_log.md` §1 stubs 8–20, §2b, §2c issue 25 |
| **FSRS `getDueCards` & official formula verification** | Deferred (2 stubs) | Requires persisted `CardReview` store and clock-driven query; Phase 5 reference fetch was blocked `[src: lib/src/model/flashcard/fsrs_scheduler.dart:FSRSScheduler.getDueCards]` `[src: lib/src/model/flashcard/flashcard_model.dart:FlashcardModel.getDueCards]` | `docs/phase7_deferral_log.md` §1 stubs 30–31, §2a P5-3; `fsrs_scheduler.dart` Open contract issues (1)–(3) |
| **In-memory auth, session expiry & unreachable deletion UI** | DEMO-only / Deferred | `InMemoryDemoAuthService` uses wall clock (`N-A1`) and resets every launch; deletion UI unreachable in composed app (`O-H1`); onboarding, FSRS `_reviews`, and `TestScoringModel._lastAttempt` survive deletion (`O-H2`–`O-H4`) `[src: lib/src/data/demo/in_memory_demo_auth_service.dart:InMemoryDemoAuthService]` | `docs/phase7_deferral_log.md` §2b, §3 N-A1, O-H1–O-H5 |
| **Per-run in-memory progress & onboarding** | Deferred | No local SQLite or cloud DB; every launch starts signed out (`S-J1`) with onboarding reset (`OV4`) `[src: lib/src/view/app_flow_shell.dart:AppFlowShell]` `[src: lib/src/model/onboarding/onboarding_model.dart:OnboardingModel]` | `docs/phase7_deferral_log.md` §2b OV4, §2c issue 26; `app_flow_shell.dart` OV4 |
| **Connectivity detection & auto-sync** | Deferred | Requires platform connectivity stream; manual `'Sync now'` works via `DemoProgressSyncService` `[src: lib/src/data/demo/demo_progress_sync_service.dart:DemoProgressSyncService]` | `docs/phase7_deferral_log.md` §3 N-B1 |
| **DEMO curriculum, deck, fill-in-blank, pronunciation, module test fixtures** | DEMO-only | No content repository; `_demoDeck`, `demoCurriculumOutline`, `demoFillInBlankSet` (issue 31), `demoPronunciationSet`, `demoModuleTest` (`passingScore: 70`, issue 43; image placeholders, issue 39) `[src: lib/src/entrypoint/pontis_app_main.dart:PontisAppMain.build]` | `docs/phase7_deferral_log.md` §2b, §2c issues 28, 29, 31, 32, 36, 38, 39, 43; `demo_fill_in_blank_set.dart` issues 29 & 31; `onboarding_view.dart` open issue #14 |
| **Unexposed / unguarded boundary cases** | Not exposed / Deferred | `CurriculumOutline` duplicate-id check (issue 21); `completedItems > itemCount` / `itemCount == 0` dedicated tests (issue 22); `TestScoringModel` open gate without injected `prerequisiteCheck` (issue 40); view-load timing guards (`33`, `41`, `42`) `[src: lib/src/model/progress/curriculum_outline.dart:CurriculumOutline]` | `docs/phase7_deferral_log.md` §0, §2c issues 21, 22, 33, 40–42 |

---

## 6. UML statecharts cross-reference

Expected statechart files under `reports/uml/statecharts/`:

1. `reports/uml/statecharts/curriculum_statechart.puml` and `reports/uml/statecharts/curriculum_statechart.mmd`
2. `reports/uml/statecharts/test_gating_statechart.puml` and `reports/uml/statecharts/test_gating_statechart.mmd`
3. `reports/uml/statecharts/auth_session_statechart.puml` and `reports/uml/statecharts/auth_session_statechart.mmd`
4. `reports/uml/statecharts/sync_queue_statechart.puml` and `reports/uml/statecharts/sync_queue_statechart.mmd`
