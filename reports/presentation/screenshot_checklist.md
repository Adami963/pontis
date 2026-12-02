# Acceptance screenshot checklist (course deliverable 2)

Run the DEMO app on Linux desktop from the repo root: `flutter run -d linux` (no Supabase; every backend is a DEMO service). Capture the window only: **Alt+PrtSc** (GNOME), which saves to `~/Pictures/Screenshots/`. Copy each image into `reports/presentation/screenshots/` under the filename below, from a terminal (`cp`), not from VS Code. A human commits the images.

State what each image proves in the deck; do not caption a screen with behaviour it does not show.

## A. Terminal evidence (capture the end of each run, full window)

| File | Command | What must be visible |
|---|---|---|
| A01_run_verify.png | `./scripts/run_verify.sh` | steps [1/7] to [7/7] and the exit 0 line |
| A02_run_acceptance.png | `./scripts/run_acceptance.sh 19` | 19 integration tests, all passed |
| A03_run_benchmarks.png | `./scripts/benchmarks/run_benchmarks.sh` | 3 perf tests, 27 timed samples within threshold |
| A04_traceability_gate.png | `./scripts/gen_traceability.sh` | gate PASSED line with covered, deferred and gap counts |
| A05_git_log_graph.png | `git log --graph --oneline --decorate -n 30` | RED (`test(...)`) and GREEN (`feat(...)`, `fix(...)`) commits alternating |

## B. App windows and pop-ups (DEMO app)

| File | Screen and state | How to reach it | Visible evidence |
|---|---|---|---|
| B01_auth_signed_out.png | Pontis sign-in form | app start | email and password fields, Sign in, Sign up, Forgot password |
| B02_auth_error.png | sign-in rejected | submit credentials the DEMO service rejects | the error message under the form (key `auth_error`) |
| B03_auth_signed_in.png | signed-in panel | sign in with a DEMO account | signed-in email and Sign out (keys `auth_signed_in_email`, `btn_sign_out`) |
| B04_onboarding_language.png | Welcome to Pontis, language step | first sign-in of a new account | language choices |
| B05_onboarding_experience.png | experience survey step | next step of onboarding | the two experience options |
| B06_onboarding_intro.png | curriculum structure introduction | next step | crash-course module overview (key `onboarding_curriculum_intro`) |
| B07_home.png | home screen after onboarding | finish onboarding | the navigation buttons (keys `nav_fill_in_blank`, `nav_pronunciation`, `nav_module_test`, `nav_progress`) |
| B08_flashcard_front.png | Flashcard Review, front face | open flashcards the same way as in the Phase 6 demo | card front and remaining counter (key `flashcard_remaining`) |
| B09_flashcard_back.png | card flipped | tap the card | reverse face and rating choices |
| B10_flashcard_complete.png | flashcard session complete | rate every card | completion message (key `flashcard_session_complete`) |
| B11_fib_prompt.png | Fill in the Blank, prompt | Fill in the Blank from home | sentence with blanks and the word-tile bank |
| B12_fib_correct.png | correct answer feedback | fill the blanks correctly and submit | green feedback with an icon or label (not colour alone) |
| B13_fib_incorrect.png | incorrect answer feedback | submit a wrong order | red feedback, correct sentence and explanation (keys `fib_correct_sentence`, `fib_explanation`) |
| B14_fib_complete.png | set complete | finish the set | completion message (key `fib_set_complete`) |
| B15_speech_denied.png | microphone denied fallback | first Pronunciation entry of an app run (the DEMO denies once per run) | failure title, Retry and Skip (keys `spe_failure`, `btn_failure_retry`, `btn_skip`) |
| B16_speech_prompt.png | Pronunciation prompt | press Retry after B15 | target phrase, reference audio button, mic button |
| B17_speech_pass.png | pass result | record a phrase the DEMO engine accepts | score and Pass indicator (keys `spe_score`, `spe_status`) |
| B18_speech_fail.png | fail result | record a phrase it rejects | score and Fail indicator, retry available |
| B19_speech_complete.png | set complete | finish or skip every phrase | completion message (key `spe_set_complete`) |
| B20_progress.png | My Progress | My Progress from home | completion bars and the pending-sync count (keys `progress_overall_bar`, `progress_pending_count`) |
| B21_progress_synced.png | after sync | press the sync button | pending count back to 0 (key `progress_sync_button`) |
| B22_test_locked.png | module test locked | Module Test from home before finishing the module | lock message (key `mt_lock`) |

Optional, only if you complete every class in the DEMO module (Scenario C already proves this path automatically):
B23_test_question.png (a multiple-choice question), B24_test_summary.png (score summary, key `mt_summary`).

## C. Known limits (say these in the deck, do not hide them)

- The Delete Account dialog is not reachable in the composed app (open item O-H1), so it cannot be photographed. Its confirmation and local purge are covered by tests that cite `SRS-3.2.5.3-ADE-2` and `SRS-3.2.5.3-ADE-4`.
- Audio playback buttons exist but play nothing (audio deferred, issue 27). The microphone and speech engine are DEMO seams (issue 35).
- The flashcard entry point and button text were not confirmed by the discovery output; use the route from your Phase 6 demo, and keep the image name above.
- The repository has no remote and a single branch, so a hosting-site Network graph is not available. A05 is the RED/GREEN evidence; `reports/git_audit.md` lists the commit pairs.
