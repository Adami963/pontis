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
