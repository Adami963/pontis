# Pontis Agentic Engineering Rulebook

This repository implements "Pontis", an offline-first Flutter language learning application for travelers. All AI agents operating via Antigravity CLI (`agy`) are bound by the policies herein.

---

## 1. Architectural Foundation & MVC Structure
* **Architecture**: Strict Model-View-Controller (MVC) separation using a dedicated Dart `mvc_framework` package.
* **Component Core**:
  * `Model`: Extends `AbstractModel`, fires `ModelEvent` notifications via `ModelListener`. Contains ZERO Flutter UI dependencies (`dart:ui`, `package:flutter/...`). Pure Dart only.
  * `Controller`: Extends `AbstractController`, processes user intent, mutates model state.
  * `View`: Listens to `ModelListener`, renders UI, dispatches input events to the controller.
* **Domain Contract Authority**: `lib/src/contract/domain_contract.dart` is the single source of truth for domain models, interfaces, and enumerated types. AGENTS SHALL NEVER MODIFY, OVERWRITE, OR REDEFINE THIS FILE.

---

## 2. Mandated 13-Step Course Process
Agents must operate within the designated phase in strict order:
1. UML Class Diagram formulation (interfaces, events, models, exceptions).
2. Skeleton generation (`lib/src/model/` first, declarations + throwing stubs).
3. Continuous compilability (`flutter analyze` returns zero errors).
4. API Documentation (`dartdoc` comments with formal `/// Throws [Exception]`).
5. Reverse-engineer code to UML via `dcdg`.
6. Architectural analysis & human iteration review.
7. Unit tests FIRST (headless `flutter_test`).
8. Implementations SECOND (satisfying failing tests).
9. Full Model Package verification without Controller or View.
10. Incremental Controller/View integration.
11. Acceptance & scenario testing.
12. Final reverse-engineered UML diagrams.
13. Final documentation and deliverable archive.

---

## 3. Agentic TDD & Session Isolation Rules
Development strictly enforces the Red-Green-Refactor cycle across separate `agy` sessions:

### 🔴 RED Session Rules
* **Inputs Allowed**: Verbatim SRS requirements, `docs/srs/`, and `domain_contract.dart`.
* **Prohibited**: Seeing or modifying implementation files under `lib/src/model/`.
* **Objective**: Write comprehensive, deterministic unit tests under `test/`.
* **Requirement Citing**: Every test function name MUST explicitly cite its requirement ID:
  ```dart
  test('REQ-FLSH-01: FSRS scheduler calculates correct initial interval', () { ... });
  ```
* **Success Condition**: The test suite MUST execute and FAIL due to missing logic or throwing stubs (`UnimplementedError`). If a RED test passes immediately, the test is defective.

### 🟢 GREEN Session Rules
* **Inputs Allowed**: Failing test suite, `domain_contract.dart`, and skeleton files.
* **Prohibited**: MODIFYING, DELETING, OR COMMENTING OUT ANY TEST FILE UNDER `test/`.
* **Objective**: Write the minimal production code necessary to turn tests green.
* **Escalation Rule**: If a test cannot be satisfied without violating the contract or architecture, the agent MUST pause and escalate to the human supervisor. Never hack around a test.

---

## 4. Test Freeze & Verification Gate
* Unit tests are frozen between RED and GREEN sessions.
* The bash script `./scripts/run_verify.sh` executes `flutter analyze`, verifies test SHA-256 hashes against git HEAD (`verify_frozen.sh`), and runs `flutter test`.
* Commits are only performed by human supervisors at verified gates.

---

## 5. Permission & Security Policies
* **Permission Mode**: Default to ask-first permission mode for GREEN sessions. Default to read-only lean mode for analysis sessions.
* **Prohibited Flag**: NEVER run `agy` with `--dangerously-skip-permissions`.
* **Secrets Guard**:
  * Zero client-side Azure Speech API keys or credentials.
  * All Azure pronunciation assessment requests must route through Supabase Edge Function proxies.
  * Vosk speech recognition must be modular and access audio exclusively via standard interfaces.
* **Offline Guard**: No network requests during model execution. Storage and scheduling must run offline-first via local SQLite / persistent cache.

---

## 6. Architectural Decision Log (ADR)
| Date | Decision | Rationale | Approved By |
|---|---|---|---|
| 2026-11-10 | Dart MVC via AbstractModel/Controller | Match course requirements while preserving Flutter reactivity | Student Team |
| 2026-11-10 | Pure Dart Model layer | Enables instant headless unit testing without Flutter engine | Student Team |
| 2026-11-10 | Supabase Edge Function for Azure | Absolute defense against API key leakage in mobile binaries | Student Team |

---

## 7. Exception Declaration Convention (Dart has no `throws` clause)
Dart has no checked exceptions, so declared exceptions are enforced by convention in three places:
* **In the doc comment**: every method that can throw documents it in its `///` comment as `/// Throws [ExceptionClass] if <condition>.`
* **In the method body**: throw explicit domain exception classes (e.g. `throw CardSchedulingException(...)`), each implementing `Exception`.
* **On the UML class diagram**: annotate the operation signature with the exception, e.g. `+ reviewCard(cardId: String, rating: int): void <<throws CardSchedulingException>>`.
