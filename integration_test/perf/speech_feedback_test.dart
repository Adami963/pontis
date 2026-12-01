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
