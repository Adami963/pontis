# Final model drift: Phase 2 forward design vs final reverse-engineered diagram

Generated at a5f73fe by scripts run in Phase 8 (B2). Class names are compared, not members.

- Forward design: `reports/uml/pontis_domain_model.puml` (96 classes)
- Final reverse: `reports/uml/pontis_final_reverse.puml` (105 classes)
- In both: 81

## In the forward design only (not in the final code)

- AbstractController
- AbstractModel
- Controller
- Exception
- FillInBlankClass
- FlashcardClass
- Microphone
- Model
- ModelEvent
- ModelListener
- ProgressReport
- PronunciationClass
- Speaker
- SupabaseClient
- View

Known cause: FillInBlankClass, FlashcardClass, PronunciationClass and ProgressReport were skeleton stubs removed in Phase 8 (S-M3); the curriculum model is carried by the contract and DEMO data instead. Anything else listed above needs a human ruling before the deck claims it.

## In the final code only (added after the forward design)

- AccountPurgeBridge
- AppFlowShell
- AudioCapture
- CurriculumOutline
- DemoAudioCapture
- DemoProgressSyncService
- DemoSpeechEngine
- FillInBlankProgressBridge
- FlashcardProgressBridge
- InMemoryDemoAuthService
- OutlineClass
- OutlineLesson
- OutlineModule
- PontisAppConfig
- PontisAppWiring
- PontisDomainException
- PontisSupabaseClient
- ProgressSyncService
- PronunciationProgressBridge
- SpeechFailure
- SpeechSessionStatus
- SpeechTranscriber
- SyncRecognizerTranscriber
- TestProgressBridge

Phase 4 reverse diagrams (`pontis_model_reverse.puml`, `mvc_framework_reverse.puml`) are kept as history.
