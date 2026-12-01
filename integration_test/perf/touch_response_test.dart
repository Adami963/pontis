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
