# PACKET 16B-GREEN: PontisAppMain composition root implementation

### CRITICAL REQUIREMENTS ###
You are an expert Dart/Flutter engineer on Fedora Linux in a STRICT GREEN SESSION.
Strictly adhere to AGENTS.md and CLAUDE.md.
You may edit ONLY: lib/src/entrypoint/pontis_app_main.dart and lib/main.dart.
You are STRICTLY FORBIDDEN from editing, creating, deleting, formatting or commenting out anything under test/ or integration_test/, and from editing scripts/, packages/, packets/, pubspec.yaml, pubspec.lock, or any other lib/ file.
NEVER modify lib/src/contract/domain_contract.dart.
Do NOT change the public API of PontisAppConfig, PontisAppWiring or PontisAppMain: same classes, fields, constructor parameters, defaults and method signatures as the committed skeleton. Private helpers are allowed.
Do NOT run git add, git commit, git stash, git restore, git checkout, or freeze_tests.sh.
You may run: flutter analyze; flutter test --no-pub test/widget/pontis_app_main_test.dart; flutter test --no-pub; ./scripts/run_verify.sh
The task is finished ONLY when ./scripts/run_verify.sh exits 0.
Requirement IDs are DERIVED ruling IDs. They do NOT appear in the SRS. Do NOT grep the SRS for them.
Report: "GREEN COMPLETE: run_verify passed. Awaiting human review gate."
### CRITICAL REQUIREMENTS ###

## Inputs (read)
- test/widget/pontis_app_main_test.dart (frozen; CONTRACT-P7-A1..A9).
- lib/src/entrypoint/pontis_app_main.dart (skeleton: API and doc comments).
- lib/main.dart (the CURRENT Phase 6 wiring: the reference behaviour to move).
- Constructors of the classes main.dart uses (read signatures only).

## Rulings to implement
- A1: PontisAppMain.build([config]) returns PontisAppWiring(app, authModel, onboardingModel, flashcardModel, fillInBlankModel, speechModel, testModel, progressModel). PontisAppMain.main(args) calls runApp(build().app); args are ignored.
- A2: With default config, build() produces EXACTLY the app lib/main.dart builds today: same models, controllers, views, bridges, DEMO data, demo deck (move main.dart's private demo deck into pontis_app_main.dart as a private declaration), classId values, AzurePronunciationAssessor('https://assessor.invalid'), and app = MaterialApp(title: 'Pontis', home: AppFlowShell(...same arguments...)). Config mapping:
  - authDelay -> InMemoryDemoAuthService(delay: config.authDelay)
  - authService / deletionService -> used when non-null (G3: if only one is set, the other is the DEMO instance; when neither is set, ONE DEMO instance serves both)
  - progressSyncService -> used when non-null, else DemoProgressSyncService(failFirstPushes: config.syncFailFirstPushes)
  - speechLatency -> the DEMO speech engine latency
  - denyFirstMicStartAtPhraseIndex -> null: no denial; else denyFirstStartForPhrase: demoPronunciationSet()[index].phrase
  - clock (G2) -> when non-null, pass to every model constructor that has a clock parameter; when null, omit it
- Validation FIRST, before constructing anything: throw ArgumentError if syncFailFirstPushes < 0, or if denyFirstMicStartAtPhraseIndex is non-null and (< 0 or >= demoPronunciationSet().length).
- A3: lib/main.dart becomes EXACTLY these three lines (import, blank line, main):
  import 'package:pontis/src/entrypoint/pontis_app_main.dart';

  void main() => PontisAppMain.main(const <String>[]);
- A4/MVC: the composition root wires; it calls controller operations exactly as main.dart did (e.g. the deck 'load'). Add no new model mutator calls.
- G1: DEMO/engine classes are referenced only in their own files and the composition root (lib/main.dart + this file). After GREEN, lib/main.dart references none of them.
- Both throw UnimplementedError lines in pontis_app_main.dart are removed (stub count 38 -> 36).

## Steps
1. Read the inputs. Map every statement in lib/main.dart to its place in build().
2. Implement build() and main() in lib/src/entrypoint/pontis_app_main.dart.
3. Replace lib/main.dart with the three lines above.
4. Run flutter analyze (no issues), flutter test --no-pub test/widget/pontis_app_main_test.dart (9 pass), flutter test --no-pub (all pass), then ./scripts/run_verify.sh (exit 0).
5. If a frozen test cannot pass without an API change or a test edit, STOP and write the reason in your report. Do not work around it.

### CRITICAL REQUIREMENTS ###
Only lib/src/entrypoint/pontis_app_main.dart and lib/main.dart change. No test edits. Public API unchanged.
Report: "GREEN COMPLETE: run_verify passed. Awaiting human review gate."
### CRITICAL REQUIREMENTS ###
