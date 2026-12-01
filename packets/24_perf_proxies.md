# PACKET 24: Performance proxies UITRT-1 and PSPL-1 (Phase 7 Step 19b)

### CRITICAL REQUIREMENTS ###
- Non-RED test packet (rulings R7, R8, S-I1..S-I12). Read AGENTS.md first and obey it.
- Create EXACTLY the three files below, byte for byte, from the three dart code blocks in order (File 1, File 2, File 3). Do not reformat, reorder, rename, add or remove anything. Do not run `dart format`.
- Do NOT create, modify or delete any other file. In particular: nothing under lib/, test/, scripts/, packets/ (other than reading this file), integration_test/scenarios/, integration_test/edge/, and no existing file under integration_test/support/ (those are frozen).
- Never modify lib/src/contract/domain_contract.dart.
- Do NOT run git (any subcommand), scripts/freeze_tests.sh, scripts/run_verify.sh, scripts/run_acceptance.sh or scripts/benchmarks/run_benchmarks.sh.
- Do not grep the SRS for requirement IDs; the IDs in the code are final.
- If analyze or a test run reports any problem, STOP and report it verbatim. Do not edit the files to fix it; the human rules on any change.
### CRITICAL REQUIREMENTS ###

## Context (read only)
- These are performance proxies on the Linux desktop device (debug mode). Each sample prints one `PONTIS_BENCH ...` line; scripts/benchmarks/run_benchmarks.sh (human-run) re-checks them.
- integration_test/perf/ is excluded from run_acceptance.sh (ruling S-I9).
- The single `// ignore: avoid_print` in File 1 is intentional (ruling S-I7): sample lines must reach the JSON reporter as print events.

## File 1: integration_test/support/perf_driver.dart (new)
```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pontis/src/entrypoint/pontis_app_main.dart';

import 'fake_progress_sync_service.dart';
import 'scenario_driver.dart';

/// Speech latency of the shipping DEMO configuration (PontisAppConfig default).
const Duration demoSpeechLatency = Duration(milliseconds: 400);

/// Builds the composed app for the performance proxies (S-I5): DEMO auth
/// without delay, no microphone denial, a fake sync service and
/// [speechLatency] for the DEMO speech engine.
Future<({PontisAppWiring wiring, FakeProgressSyncService sync})> buildPerfApp(
  WidgetTester tester, {
  Duration speechLatency = Duration.zero,
}) async {
  final FakeProgressSyncService sync = FakeProgressSyncService();
  final PontisAppWiring wiring = PontisAppMain.build(
    PontisAppConfig(
      authDelay: Duration.zero,
      speechLatency: speechLatency,
      denyFirstMicStartAtPhraseIndex: null,
      progressSyncService: sync,
    ),
  );
  await tester.pumpWidget(wiring.app);
  await pumpUntil(tester, find.byKey(const Key('field_email')));
  return (wiring: wiring, sync: sync);
}

/// Finds [label] inside the microphone button.
Finder perfMicLabel(String label) => find.descendant(
      of: find.byKey(const Key('btn_mic')),
      matching: find.text(label),
    );

/// Taps [target] and returns the milliseconds until the first frame in which
/// every finder in [doneWhen] matches (S-I3). Setup (ensureVisible and one
/// frame) happens before the stopwatch starts. Each loop step pumps exactly
/// one real frame; the wait is bounded by 10x [thresholdMs] of wall-clock
/// time, after which the test fails with the elapsed time.
Future<double> measureTapUntil(
  WidgetTester tester,
  Finder target,
  List<Finder> doneWhen, {
  required int thresholdMs,
}) async {
  expect(target, findsOneWidget);
  await tester.ensureVisible(target);
  await tester.pump();
  expect(
    doneWhen.every((Finder f) => f.evaluate().isNotEmpty),
    isFalse,
    reason: 'measureTapUntil: target state already present before the tap',
  );
  final Duration deadline = Duration(milliseconds: thresholdMs * 10);
  final Stopwatch stopwatch = Stopwatch()..start();
  await tester.tap(target);
  while (true) {
    await tester.pump();
    if (doneWhen.every((Finder f) => f.evaluate().isNotEmpty)) {
      break;
    }
    if (stopwatch.elapsed > deadline) {
      stopwatch.stop();
      fail(
        'measureTapUntil: state not rendered within '
        '${deadline.inMilliseconds} ms '
        '(${stopwatch.elapsedMilliseconds} ms elapsed)',
      );
    }
  }
  stopwatch.stop();
  return stopwatch.elapsedMicroseconds / 1000;
}

/// Prints one PONTIS_BENCH sample line (S-I7) for run_benchmarks.sh.
void reportSample({
  required String id,
  required String kind,
  required int sample,
  required bool warmup,
  required double ms,
  required int thresholdMs,
}) {
  // ignore: avoid_print
  print(
    'PONTIS_BENCH id=$id kind=$kind sample=$sample '
    'warmup=${warmup ? 1 : 0} ms=${ms.toStringAsFixed(3)} '
    'threshold_ms=$thresholdMs',
  );
}

/// Asserts that every timed (non-warm-up) sample is within [thresholdMs].
void expectWithinThreshold(
  String id,
  String kind,
  List<double> timed,
  int thresholdMs,
) {
  expect(timed, isNotEmpty, reason: '$id $kind: no timed samples');
  final List<double> over =
      timed.where((double ms) => ms > thresholdMs).toList();
  expect(over, isEmpty, reason: '$id $kind samples over $thresholdMs ms: $over');
}
```

## File 2: integration_test/perf/touch_response_test.dart (new)
```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pontis/src/contract/domain_contract.dart';

import '../support/perf_driver.dart';
import '../support/scenario_driver.dart';

const String uitrtId = 'SRS-3.3-UITRT-1';
const int uitrtThresholdMs = 100;
const int timedSamples = 10;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Performance proxies touch response', () {
    testWidgets(
      'SRS-3.3-UITRT-1: flashcard flip renders within 100 ms of the tap (Linux debug proxy)',
      (WidgetTester tester) async {
        await buildPerfApp(tester);
        await signUpAndOnboard(tester);
        expect(find.text('Hola'), findsOneWidget);

        final Finder card = find.byKey(const Key('flashcard_card_gesture'));
        final Finder back = find.text('Hello');
        final Finder front = find.text('Hola');
        final Finder goodRating = find.byKey(Key('btn_rate_${Rating.good.name}'));
        final List<double> timed = <double>[];
        for (int n = 1; n <= timedSamples + 1; n++) {
          final List<Finder> done =
              n.isOdd ? <Finder>[back, goodRating] : <Finder>[front];
          final double ms = await measureTapUntil(
            tester,
            card,
            done,
            thresholdMs: uitrtThresholdMs,
          );
          reportSample(
            id: uitrtId,
            kind: 'flip',
            sample: n,
            warmup: n == 1,
            ms: ms,
            thresholdMs: uitrtThresholdMs,
          );
          if (n > 1) {
            timed.add(ms);
          }
          await pumpFrames(tester);
        }
        expect(timed.length, timedSamples);
        expectWithinThreshold(uitrtId, 'flip', timed, uitrtThresholdMs);
      },
    );

    testWidgets(
      'SRS-3.3-UITRT-1: word tile moves into its slot within 100 ms of the tap (Linux debug proxy)',
      (WidgetTester tester) async {
        await buildPerfApp(tester);
        await signUpAndOnboard(tester);
        await tapKey(tester, const Key('nav_fill_in_blank'));
        await pumpUntil(tester, find.byKey(const Key('fib_counter')));
        await pumpFrames(tester, 8);
        expect(textOf(tester, const Key('fib_counter')), 'Exercise 1 of 5');

        final Finder tile = find.byKey(const Key('fib_tile_fib-es-2-1-bebo'));
        final Finder slot = find.byKey(const Key('fib_slot_0'));
        expect(tile, findsOneWidget);
        final String word =
            (tester.widget<ActionChip>(tile).label as Text).data!;
        final Finder wordInSlot =
            find.descendant(of: slot, matching: find.text(word));
        final Finder emptySlot =
            find.descendant(of: slot, matching: find.text('___'));
        final List<double> timed = <double>[];
        for (int n = 1; n <= timedSamples + 1; n++) {
          expect(emptySlot, findsOneWidget);
          final double ms = await measureTapUntil(
            tester,
            tile,
            <Finder>[wordInSlot],
            thresholdMs: uitrtThresholdMs,
          );
          reportSample(
            id: uitrtId,
            kind: 'tile',
            sample: n,
            warmup: n == 1,
            ms: ms,
            thresholdMs: uitrtThresholdMs,
          );
          if (n > 1) {
            timed.add(ms);
          }
          await tapKey(tester, const Key('btn_fib_reset'));
          await pumpUntil(tester, emptySlot);
          await pumpUntil(tester, tile);
        }
        expect(timed.length, timedSamples);
        expectWithinThreshold(uitrtId, 'tile', timed, uitrtThresholdMs);
      },
    );
  });
}
```

## File 3: integration_test/perf/speech_feedback_test.dart (new)
```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../support/perf_driver.dart';
import '../support/scenario_driver.dart';

const String psplId = 'SRS-3.3-PSPL-1';
const int psplThresholdMs = 2000;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Performance proxies speech feedback', () {
    testWidgets(
      'SRS-3.3-PSPL-1: pronunciation pass/fail feedback renders within 2.0 s of stopping the recording (Linux debug proxy, DEMO 400 ms latency)',
      (WidgetTester tester) async {
        await buildPerfApp(tester, speechLatency: demoSpeechLatency);
        await signUpAndOnboard(tester);
        await tapKey(tester, const Key('nav_pronunciation'));
        await pumpUntil(tester, find.byKey(const Key('spe_prompt')));
        await pumpFrames(tester, 8);

        final Finder mic = find.byKey(const Key('btn_mic'));
        final List<double> timed = <double>[];
        int n = 0;
        for (int phrase = 1; phrase <= 4; phrase++) {
          expect(
            textOf(tester, const Key('spe_counter')),
            'Phrase $phrase of 4',
          );
          for (final String resultKey in <String>[
            'spe_result_fail',
            'spe_result_pass',
          ]) {
            await tapKey(tester, const Key('btn_mic'));
            await pumpUntil(tester, perfMicLabel('Stop'));
            n++;
            final double ms = await measureTapUntil(
              tester,
              mic,
              <Finder>[find.byKey(Key(resultKey)), perfMicLabel('Record')],
              thresholdMs: psplThresholdMs,
            );
            reportSample(
              id: psplId,
              kind: 'speech',
              sample: n,
              warmup: n == 1,
              ms: ms,
              thresholdMs: psplThresholdMs,
            );
            if (n > 1) {
              timed.add(ms);
            }
          }
          expect(isEnabled(tester, const Key('btn_next')), isTrue);
          await tapKey(tester, const Key('btn_next'));
          if (phrase < 4) {
            await pumpUntil(tester, find.text('Phrase ${phrase + 1} of 4'));
          } else {
            await pumpUntil(tester, find.byKey(const Key('spe_set_complete')));
          }
        }
        expect(n, 8);
        expect(timed.length, 7);
        expectWithinThreshold(psplId, 'speech', timed, psplThresholdMs);
      },
    );
  });
}
```

## Allowed commands (ask before each)
1. `flutter analyze --no-pub integration_test/support/perf_driver.dart integration_test/perf/touch_response_test.dart integration_test/perf/speech_feedback_test.dart`
2. `flutter test --no-pub integration_test/perf/touch_response_test.dart -d linux`
3. `flutter test --no-pub integration_test/perf/speech_feedback_test.dart -d linux`

## Report
- The three paths created and their line counts (106, 104, 71).
- The full output of commands 1–3 (analyze must say "No issues found!"; test runs must end with "All tests passed!" and show the PONTIS_BENCH lines).
- Then STOP and wait for the human review gate. Do not commit.
