# Pontis Phase 7 deferral log (Step 21, open-issues sweep)

Written 2026-12-01 at HEAD c8c2a0e (GREEN, tree clean). Rulings: R11, S-K1..S-K8 (approved 2026-12-01). The master copy is `claude/phase7_deferral_log.md` in the project docs; `docs/phase7_deferral_log.md` in the repo is a byte-identical copy (compare sha256). Supabase project and keys still do not exist: every item that needs them is deferred here and no endpoint or key was invented.

## 0. Summary
- Fixed in Phase 7: issue 34 (RED 606667d, GREEN c8c2a0e); issue 23 closed by design (S-F1; sync idempotency tests c77cbe8); PontisAppMain.main implemented (978ae2a); O-F3 closed (ee9fc1a).
- Not exposed in the composed app, deferred with evidence: 33, 41, 42.
- Stubs: 36 `throw UnimplementedError` in 16 files, all deferred (section 1). Nothing was deleted or implemented in this step.
- Everything else is deferred with a reason and a revisit trigger (sections 2 to 5).

## 1. Stub register (issue 44; 36 stubs)
Categories: SUP = depends on Supabase; SEAM = unused seam kept open (audio, speech engines); FUT = future feature. Dead code: 0. "Class refs" in the discovery output decide each row: no stub class is constructed anywhere in lib/ except those noted; generic member names (stop, start, isComplete, update, delete, play, recordAttempt, evaluate, generate, transcribe) inflate member counts and were ignored.

| # | file:line | Class.member | Cat | Reason | Revisit |
|---|---|---|---|---|---|
| 1 | lib/src/audio/audio_player.dart:8 | AudioPlayer.play | SEAM | no player package; audio playback deferred (issue 27) | audio work |
| 2 | lib/src/audio/audio_player.dart:13 | AudioPlayer.pause | SEAM | same | audio work |
| 3 | lib/src/audio/audio_player.dart:18 | AudioPlayer.stop | SEAM | same | audio work |
| 4 | lib/src/audio/audio_recorder.dart:12 | AudioRecorder.startRecording | SEAM | real recorder deferred (issue 35); the model uses the AudioCapture seam with DEMO capture | real recorder |
| 5 | lib/src/audio/audio_recorder.dart:17 | AudioRecorder.stopRecording | SEAM | same | real recorder |
| 6 | lib/src/audio/audio_recorder.dart:22 | AudioRecorder.hasMicPermission | SEAM | same | real recorder |
| 7 | lib/src/audio/speech_service.dart:20 | SpeechService.evaluate | SEAM | no importer; superseded by SpeechEvaluationModel | audio work |
| 8 | lib/src/data/content_repository.dart:15 | ContentRepository.getLanguages | SUP | no Supabase; no importer | Supabase integration |
| 9 | lib/src/data/content_repository.dart:21 | ContentRepository.getModules | SUP | same | Supabase integration |
| 10 | lib/src/data/content_repository.dart:27 | ContentRepository.getLessons | SUP | same | Supabase integration |
| 11 | lib/src/data/progress_repository.dart:15 | ProgressRepository.saveCompletion | SUP | no Supabase; progress is in memory per run (issue 26) | Supabase integration |
| 12 | lib/src/data/progress_repository.dart:21 | ProgressRepository.getProgress | SUP | same | Supabase integration |
| 13 | lib/src/data/progress_repository.dart:27 | ProgressRepository.saveReview | SUP | same; CardReview persistence | Supabase integration |
| 14 | lib/src/data/supabase_client.dart:10 | PontisSupabaseClient.query | SUP | no project or keys | Supabase integration |
| 15 | lib/src/data/supabase_client.dart:15 | PontisSupabaseClient.insert | SUP | same | Supabase integration |
| 16 | lib/src/data/supabase_client.dart:20 | PontisSupabaseClient.update | SUP | same | Supabase integration |
| 17 | lib/src/data/supabase_client.dart:25 | PontisSupabaseClient.delete | SUP | same | Supabase integration |
| 18 | lib/src/data/user_repository.dart:15 | UserRepository.getUser | SUP | no Supabase; auth uses the DEMO in-memory service | Supabase integration |
| 19 | lib/src/data/user_repository.dart:21 | UserRepository.savePreferences | SUP | same | Supabase integration |
| 20 | lib/src/data/user_repository.dart:27 | UserRepository.deleteUser | SUP | same; server-side account purge | Supabase integration |
| 21 | lib/src/model/curriculum/fill_in_blank_class.dart:17 | FillInBlankClass.submitAnswer | FUT | issue 25 (D1 to D8); the component models and bridges do this job | Phase 8 removal candidate |
| 22 | lib/src/model/curriculum/fill_in_blank_class.dart:22 | FillInBlankClass.start | FUT | same | Phase 8 |
| 23 | lib/src/model/curriculum/fill_in_blank_class.dart:27 | FillInBlankClass.isComplete | FUT | same | Phase 8 |
| 24 | lib/src/model/curriculum/flashcard_class.dart:17 | FlashcardClass.rateCard | FUT | same | Phase 8 |
| 25 | lib/src/model/curriculum/flashcard_class.dart:22 | FlashcardClass.start | FUT | same | Phase 8 |
| 26 | lib/src/model/curriculum/flashcard_class.dart:27 | FlashcardClass.isComplete | FUT | same | Phase 8 |
| 27 | lib/src/model/curriculum/pronunciation_class.dart:17 | PronunciationClass.recordAttempt | FUT | same | Phase 8 |
| 28 | lib/src/model/curriculum/pronunciation_class.dart:22 | PronunciationClass.start | FUT | same | Phase 8 |
| 29 | lib/src/model/curriculum/pronunciation_class.dart:27 | PronunciationClass.isComplete | FUT | same | Phase 8 |
| 30 | lib/src/model/flashcard/flashcard_model.dart:92 | FlashcardModel.getDueCards | FUT | issue 3: due-card queue needs persisted CardReview data and a clock-driven query; nothing calls it | persistence / FSRS queue |
| 31 | lib/src/model/flashcard/fsrs_scheduler.dart:132 | FSRSScheduler.getDueCards | FUT | same; only caller is stub 30 | persistence / FSRS queue |
| 32 | lib/src/model/progress/progress_report.dart:8 | ProgressReport.generate | FUT | issue 25 (ProgressReport); barrel export only | Phase 8 removal candidate |
| 33 | lib/src/model/progress/progress_report.dart:13 | ProgressReport.getSummary | FUT | same | Phase 8 |
| 34 | lib/src/model/pronunciation/azure_pronunciation_assessor.dart:14 | AzurePronunciationAssessor.assess | SEAM | ruling PR1: injected, never called; cloud scoring would need an SRS change | only if the SRS changes |
| 35 | lib/src/model/pronunciation/vosk_recognizer.dart:18 | VoskRecognizer.transcribe | SEAM | ruling G1: engine seam kept open | real recognizer |
| 36 | lib/src/model/pronunciation/whisper_recognizer.dart:18 | WhisperRecognizer.transcribe | SEAM | same | real recognizer |

Totals: SUP 13, SEAM 10, FUT 13, dead 0. Removing the curriculum `*Class` and `ProgressReport` files (11 stubs) changes the `lib/pontis.dart` barrel and the UML, so it belongs with the Phase 8 UML regeneration (R11).

## 2. Issue register
### 2a. Phase 5 issues
| P5 | Issue | Status |
|---|---|---|
| 1 | prerequisite gating | Closed (Phase 6, C4) |
| 2 | Azure vs local-only | Resolved (ruling PR1) |
| 3 | FSRS: no clock, getDueCards stub, formulas to verify | Deferred. Caller-stamped reviewedAt kept. getDueCards = stubs 30 and 31. FSRS formulas and default weights were never checked against the official source (that fetch was blocked in Phase 5); verify before shipping. O-H3: FSRS reviews survive account deletion (in-memory) |
| 4 | word bank / getAvailableTiles | Resolved (DEMO set); content source still DEMO (issue 31) |
| 5 | speech feedback / recording stubs | Resolved (PR2, PR3) |
| 6 | out-of-queue stubs | Partly: 63 -> 37 -> 36 (issue 44) |
| 7 | untested edge cases | Closed (C4) |

### 2b. Issues 1 to 19 (carried from the Phase 6 hand-off)
The per-number text of 1 to 19 is not in the available project docs, so they are listed by name with their Phase 7 status. The numbering is not restated.
| Item | Phase 7 status |
|---|---|
| NM-1 navigation | Carried. AppFlowShell routes by pushed routes; no change in Phase 7 |
| FDR-1 / FDR-2 | Carried, unchanged |
| CardReview persistence | Deferred: stub 13 and issue 26 (in-memory); Supabase integration |
| flashcard audio / grammar | Deferred: issue 27 (no player package) |
| PontisAppMain.main stub | Closed by 978ae2a (composition root) |
| gate "no PASSED line" | Deferred, cosmetic: run_verify [5/7] still prints only violations |
| Android application id | Deferred to release prep: `com.example.pontis` (namespace and applicationId) |
| main.dart demo deck temporary | Carried: the DEMO deck and deck-to-class mapping now live in the composition root `lib/src/entrypoint/pontis_app_main.dart`; still DEMO (see O-K1) |
| no Supabase keys | Open by design; everything needing them is deferred |
| sync data layer | Deferred: only DemoProgressSyncService exists; stubs 14 to 20 |
| UML regeneration | Moved to Phase 8 (R11) |
| O2 provisional languages | Carried, unchanged |
| C5 deferrals; account settings screen | Carried, unchanged |
| DEMO ONLY auth backend | Carried: InMemoryDemoAuthService (N-A1, O-H1, O-H2) |
| OV4 onboarding per run | Carried (O-H2) |

### 2c. Issues 20 to 44
| # | Issue | Status | Evidence / reason | Revisit |
|---|---|---|---|---|
| 20 | C5 demo on-screen unconfirmed | Not re-asked (standing instruction) | | |
| 21 | CurriculumOutline duplicate-id validation | Deferred | no duplicate-id check exists in lib/src/model; the outline is static DEMO data | outline from a content source |
| 22 | completedItems over itemCount / itemCount 0 untested | Deferred | UserProgressModel.recordClassProgress has range handling (lines 97 to 117) but no dedicated test was added | with outline validation |
| 23 | concurrent flushQueue / no enqueue dedupe | Closed by design (S-F1) | flush is identity-based; sync idempotency tests (c77cbe8) | |
| 24 | C6 demo on-screen unconfirmed | Not re-asked | | |
| 25 | ProgressRepository, ProgressReport, curriculum *Class stubs, PAW-1, DIR-1, auto-reconnect, local DB, attempt-history list | Deferred | stubs 11 to 13, 21 to 29, 32 and 33; N-B1; O-C1 | Supabase / Phase 8 |
| 26 | progress is per app run (in memory) | Deferred | no persistence layer; every launch starts signed out (S-J1) | Supabase / local DB |
| 27 | audio playback deferred everywhere | Deferred | stubs 1 to 3; APILB-1/-2 not measured | audio work |
| 28 | FB14 hint used as explanation | Deferred | the domain contract has no explanation field and is human-ratified | contract change by humans |
| 29 | FB14 `___` with attached punctuation | Deferred | edge case | content work |
| 30 | multiple-choice only | Closed (MI1) | | |
| 31 | word bank / Tatoeba content DEMO only | Deferred | no content source | Supabase |
| 32 | duplicate tile ids in a supplied word bank | Deferred | DEMO data is clean | content source |
| 33 | progress loading after the last submit loses the count | Not exposed | AppFlowShell loads progress once authenticated and onboarded (_maybeLoadProgress) and shows the home screen with nav buttons only after that, so every bridge runs with progress loaded | if a view is reachable before load |
| 34 | Next disabled after a pass then a failed retry | **Fixed** c8c2a0e | RED 606667d (CONTRACT-P7-J1/J2); view-only change, no API change | |
| 35 | leaving pronunciation mid-recording; real recorder and engines | Deferred | stubs 4 to 6, 35, 36; mic denial covered by c229c3b, leaving mid-recording is not | real recorder |
| 36 | pronunciation progress keyed by phrase text | Deferred | contract has no exercise id | contract change |
| 37 | C3 demo on-screen unconfirmed | Not re-asked | | |
| 38 | per-question test responses not persisted | Deferred | TestAttempt has no item-response field | contract change |
| 39 | ImageQuestion images not loaded | Deferred | DEMO uses placeholder icons | content source |
| 40 | TestScoringModel without prerequisiteCheck is an open gate | Deferred | only the composition root injects it (pontis_app_main.dart line 307) | if another entry point is added |
| 41 | test screen reads the lock when built | Not exposed | TestScoringView is a pushed route read in build (lines 101 and 154); no activity can change progress while it is open, and reopening always shows the current lock | if progress can change while open |
| 42 | test finished while progress not loaded is never recorded | Not exposed | same evidence as 33 | |
| 43 | DEMO module test data; no numeric HCR-5 threshold | Deferred | pass mark is the test's own passingScore (DEMO 70) | content source |
| 44 | remaining stubs | Partly closed 63 -> 37 -> 36 | all deferred (section 1) | |

## 3. Observations (N- and O- items)
| Item | Description | Reason / revisit |
|---|---|---|
| N-A1 | DEMO auth expiry uses the wall clock | DEMO only; real auth |
| O-A2 | pronunciation phrase set restarts on re-entry | acceptable DEMO behaviour; with persistence |
| N-B1 | no connectivity detection or auto-sync | needs a connectivity source; manual sync works (Scenario B) |
| O-C1 | no per-attempt history list | issue 25 |
| O-E1 | Skip counts as complete | by ruling; revisit if the SRS requires pass-only |
| O-E2 | raw exception text shown under the speech failure title | polish |
| O-E3 | mic denial happens once per app run (DEMO) | DEMO behaviour |
| O-F1 | ids derived from the clock | acceptable; real ids with Supabase |
| O-F2 | fixed short pumps after pageBack in the harness | harness only |
| O-F3 | pumpUntil ceiling | **Closed** (ee9fc1a) |
| O-G1 | the security gate scans source files, not built bundles | release process |
| O-G2 | the Azure guard script skips missing roots | script hardening |
| O-H1 | deletion UI unreachable in the composed app | UI hook-up with real auth |
| O-H2 | onboarding survives deletion | with persistence |
| O-H3 | FSRS reviews survive deletion | with persistence |
| O-H4 | TestScoringModel keeps its last attempt after purge | with persistence |
| O-H5 | an in-flight push after erase is not cancelled | real sync service |
| O-H6 | last sync error after purge; stale AccountDeletionService doc | doc fix in Phase 8 |
| O-J1 | on Linux, `flutter run --trace-startup` leaves the app running (tooling) | revisit on a Flutter upgrade |
| **O-K1** | doc comment in lib/src/controller/flashcard_progress_bridge.dart (lines 10 and 11) still points at `lib/main.dart` for the DEMO mapping, which now lives in the composition root | comment-only fix in Phase 8 docs cleanup |

## 4. Deferred verifications
- Performance (Step 19 and 20): APILB-1 and APILB-2 (audio playback and pre-buffer; issue 27); ILCDS-1 (lesson download; no Supabase); on-device (iOS or Android) UITRT-1 and PSPL-1; real recognizer latency for PSPL-1; on-device, release-mode and disk-cold ACSL-1; ACSL-1 with a real Supabase session restore. NIOEE-1 is covered by guard_offline_purity plus Scenario B.
- Security: row-level security and Edge Function key insulation (no Supabase); server-side account purge (the local in-memory purge, ADE-4, is done in 882116b); keychain storage (SRS 4.3-2); TLS (4.3-3).
- Edge cases: resumable downloads (SRS 4.1-2); crash recovery (4.2-6).

## 5. Invariants at sign-off (re-confirmed at Step 22)
| Item | Value |
|---|---|
| Tests (JSON reporter, test/) | 739 success |
| Manifest | 61 files; verify_frozen exit 0 |
| MVC guard mutators | 49 |
| Stubs | 36 |
| run_verify | exit 0, [1/7] to [7/7], 5 guards |
| Client-side isolation gate | 276 files scanned at c8c2a0e; 277 once this log is committed; 1 allow-listed |
| run_acceptance | 19 integration tests (5 files; perf/ excluded) |
| run_benchmarks | 3 perf tests, 27 timed samples within threshold |
