# Pontis: Mobile Language Learning for Travelers

Pontis is a Flutter app that helps travelers pick up a language quickly. It was built for CS4398 (Advanced Software Engineering), Fall 2026, at Texas State University.

> **Status: course prototype.** The app runs on demo services and demo content. There is no live backend, real speech recognition or audio playback yet. See [Current limitations](#current-limitations).

## Features

| Component | What works in the demo |
|---|---|
| Onboarding and authentication | Create an account, then choose a language and experience level (in-memory demo auth) |
| Flashcards | Flip, rate and shuffle cards; ratings feed an FSRS scheduler |
| Fill in the blank | Place word tiles, submit and see the correct answer |
| Pronunciation practice | Record, stop and get pass/fail feedback from a **simulated** recognizer |
| Module tests | Multiple-choice test that unlocks after the module's classes are complete |
| Progress and sync | Class completion and a queue of pending items with manual sync (**simulated** service) |

## Architecture

Pontis follows a strict Model-View-Controller design:

- **Model:** pure Dart, testable without a UI
- **View:** Flutter widgets that never call model mutators (enforced by a guard script)
- **Controller:** turns user actions into model operations
- **Composition root:** `lib/src/entrypoint/pontis_app_main.dart` wires in the demo services

Key algorithms:

1. FSRS spaced repetition scheduling
2. Fill-in-the-blank evaluation (trimmed, case-insensitive)
3. Pronunciation similarity scoring (normalized Levenshtein, pass at 0.80 or higher)
4. Hierarchical completion rules with module test gating
5. Offline sync queue

Details are in [`docs/architecture/system_structure_and_algorithms.md`](docs/architecture/system_structure_and_algorithms.md). UML class diagrams and statecharts are in [`reports/uml/`](reports/uml/).

## Getting started

### Prerequisites

Developed on Fedora 43 with Flutter 3.47.9 and Dart 3.13.7. For the Linux desktop build on Fedora:

```bash
sudo dnf install -y git curl unzip xz zip clang cmake ninja-build gtk3-devel pkg-config libstdc++-devel mesa-libGLU-devel
```

An Android build also needs the Android SDK.

### Run

From the repository root:

```bash
flutter pub get
flutter run -d linux
```

To try the demo, create an account with `demo@pontis.test` and any password of 6 or more characters. Nothing is saved between runs.

## Testing

Close any running Pontis window first.

```bash
./scripts/run_verify.sh                  # 7-step verification, including guard scripts
flutter test test/                       # unit and widget tests
./scripts/run_acceptance.sh 19           # integration tests (19 expected)
./scripts/benchmarks/run_benchmarks.sh 3 # performance tests (3 expected)
./scripts/gen_traceability.sh            # requirement-to-test matrix
```

At the last full verification: 739 unit and widget tests, 19 integration tests and 3 performance tests passed.

Requirement traceability is **partial**. Of 176 register rows, 67 are tested, 58 are deferred with reasons and 51 have no citing test yet. See [`reports/traceability_matrix.md`](reports/traceability_matrix.md).

## Project layout

```
lib/                 Application source (contract, model, view, controller, entrypoint)
packages/            Local packages, including the MVC framework
test/                Unit and widget tests
integration_test/    Acceptance and performance tests
scripts/             Verification, guard, benchmark and packaging scripts
docs/                Architecture, traceability and project documents
reports/             UML, statecharts, audits and screenshots
packets/             Task prompts given to the coding agent
```

## Current limitations

- **Backend:** no Supabase project is connected. Authentication and sync are in-memory stand-ins.
- **Speech:** Vosk, Whisper and Azure are unimplemented seams. The demo recognizer does not listen to you.
- **Audio and images:** playback is a stub and test images are placeholders.
- **Persistence:** progress resets on every launch.
- **Sync:** manual only, with no connectivity detection, backoff or dead-letter queue.
- **Account deletion:** the dialog cannot be reached in the running app.
- **Scheduler:** FSRS formulas and default weights have not been checked against the official reference.
- **Platforms:** performance was measured on Linux desktop only, not on phone hardware.

Deferred work and the reasons for it are listed in [`docs/phase7_deferral_log.md`](docs/phase7_deferral_log.md).

## Development process

The project used test-first (RED then GREEN) increments. An AI coding agent (Antigravity CLI) wrote code from the task packets in `packets/`, Claude Code did read-only review, and humans reviewed, froze tests and committed.

## Team

- Adami Chavez-Angel
- Maria Velazquez
- Justin Nguyen
