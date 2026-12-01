import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/entrypoint/pontis_app_main.dart';

import 'fake_progress_sync_service.dart';

const String scenarioEmail = 'scenario.a@pontis.test';
const String scenarioPassword = 'secret123';

Future<void> pumpFrames(WidgetTester tester, [int n = 2]) async {
  for (int i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> pumpUntil(
  WidgetTester tester,
  Finder finder, {
  int maxFrames = 200,
}) async {
  for (int i = 0; i < maxFrames; i++) {
    await tester.pump(const Duration(milliseconds: 50));
    if (finder.evaluate().isNotEmpty) {
      return;
    }
  }
  fail('pumpUntil: $finder not found after $maxFrames frames');
}

Future<void> tapKey(
  WidgetTester tester,
  Key key, {
  int frames = 2,
}) async {
  final Finder finder = find.byKey(key);
  expect(finder, findsOneWidget);
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await pumpFrames(tester, frames);
}

String textOf(WidgetTester tester, Key key) {
  return tester.widget<Text>(find.byKey(key)).data ?? '';
}

Future<String> scrollTextOf(WidgetTester tester, Key key) async {
  final Finder finder = find.byKey(key);
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(finder, 200);
  }
  return textOf(tester, key);
}

bool isEnabled(WidgetTester tester, Key key) {
  final ButtonStyleButton button = tester.widget<ButtonStyleButton>(
    find.byKey(key),
  );
  return button.onPressed != null;
}

Future<({PontisAppWiring wiring, FakeProgressSyncService sync})> buildApp(
  WidgetTester tester,
) async {
  final FakeProgressSyncService sync = FakeProgressSyncService();
  final PontisAppWiring wiring = PontisAppMain.build(
    PontisAppConfig(
      authDelay: Duration.zero,
      speechLatency: Duration.zero,
      denyFirstMicStartAtPhraseIndex: null,
      progressSyncService: sync,
    ),
  );
  await tester.pumpWidget(wiring.app);
  await pumpUntil(tester, find.byKey(const Key('field_email')));
  return (wiring: wiring, sync: sync);
}

Future<void> signUpAndOnboard(WidgetTester tester) async {
  expect(find.byKey(const Key('btn_sign_in')), findsOneWidget);
  expect(find.byKey(const Key('btn_sign_up')), findsOneWidget);
  expect(find.byKey(const Key('btn_forgot_password')), findsOneWidget);

  await tester.enterText(find.byKey(const Key('field_email')), scenarioEmail);
  await tester.enterText(
    find.byKey(const Key('field_password')),
    scenarioPassword,
  );
  await pumpFrames(tester);

  expect(isEnabled(tester, const Key('btn_sign_up')), isTrue);
  await tapKey(tester, const Key('btn_sign_up'));
  await pumpUntil(tester, find.byKey(const Key('onboarding_step')));
  expect(textOf(tester, const Key('onboarding_step')), 'Step 1 of 3');

  await tapKey(tester, const Key('lang_es'));
  expect(isEnabled(tester, const Key('btn_next')), isTrue);
  await tapKey(tester, const Key('btn_next'));
  await pumpUntil(tester, find.text('Step 2 of 3'));

  await tapKey(tester, const Key('exp_complete_beginner'));
  await tapKey(tester, const Key('btn_next'));
  await pumpUntil(
    tester,
    find.byKey(const Key('onboarding_curriculum_intro')),
  );
  expect(textOf(tester, const Key('onboarding_step')), 'Step 3 of 3');

  await tapKey(tester, const Key('btn_finish'));
  await pumpUntil(tester, find.byKey(const Key('nav_progress')));
}

Future<void> completeFlashcards(WidgetTester tester) async {
  const List<({String front, String back, int remaining})> deck =
      <({String front, String back, int remaining})>[
    (front: 'Hola', back: 'Hello', remaining: 3),
    (front: 'Gracias', back: 'Thank you', remaining: 2),
    (front: 'Por favor', back: 'Please', remaining: 1),
  ];
  final Key goodRatingKey = Key('btn_rate_${Rating.good.name}');

  for (final ({String front, String back, int remaining}) card in deck) {
    final String expectedRemaining =
        '${card.remaining} ${card.remaining == 1 ? 'card' : 'cards'} remaining';
    expect(textOf(tester, const Key('flashcard_remaining')), expectedRemaining);
    expect(find.text(card.front), findsOneWidget);

    await tapKey(tester, const Key('flashcard_card_gesture'));
    await pumpUntil(tester, find.byKey(goodRatingKey));
    expect(find.text(card.back), findsOneWidget);

    await tapKey(tester, goodRatingKey);
  }

  await pumpUntil(tester, find.byKey(const Key('flashcard_session_complete')));
}

Future<void> completeFillInBlank(WidgetTester tester) async {
  await tapKey(tester, const Key('nav_fill_in_blank'));
  await pumpUntil(tester, find.byKey(const Key('fib_counter')));
  await pumpFrames(tester, 8);

  const List<List<String>> tileIdsPerExercise = <List<String>>[
    <String>['fib-es-2-1-bebo'],
    <String>['fib-es-2-2-vive'],
    <String>['fib-es-2-3-hablamos'],
    <String>['fib-es-2-4-bebe'],
    <String>['fib-es-2-5-come', 'fib-es-2-5-compra'],
  ];

  for (int i = 1; i <= tileIdsPerExercise.length; i++) {
    expect(textOf(tester, const Key('fib_counter')), 'Exercise $i of 5');
    final List<String> tileIds = tileIdsPerExercise[i - 1];
    for (final String id in tileIds) {
      await tapKey(tester, Key('fib_tile_$id'));
    }

    expect(isEnabled(tester, const Key('btn_fib_submit')), isTrue);
    await tapKey(tester, const Key('btn_fib_submit'));
    await pumpUntil(tester, find.byKey(const Key('fib_feedback')));
    expect(textOf(tester, const Key('fib_feedback')), 'Correct!');
    expect(find.byKey(const Key('fib_slot_0_correct')), findsOneWidget);
    if (i == 5) {
      expect(find.byKey(const Key('fib_slot_1_correct')), findsOneWidget);
    }
    expect(find.byKey(const Key('fib_correct_sentence')), findsNothing);

    if (i < 5) {
      await tapKey(tester, const Key('btn_fib_next'));
      await pumpUntil(tester, find.text('Exercise ${i + 1} of 5'));
    } else {
      await pumpUntil(tester, find.byKey(const Key('fib_set_complete')));
      expect(find.byKey(const Key('btn_fib_next')), findsNothing);
    }
  }

  await tester.pageBack();
  await pumpFrames(tester, 8);
  await pumpUntil(tester, find.byKey(const Key('nav_progress')));
}

Future<void> _recordAndStop(WidgetTester tester, Key resultKey) async {
  await tapKey(tester, const Key('btn_mic'));
  await pumpUntil(tester, find.text('Stop'));
  await tapKey(tester, const Key('btn_mic'));
  await pumpUntil(tester, find.byKey(resultKey));
}

Future<void> completePronunciation(WidgetTester tester) async {
  await tapKey(tester, const Key('nav_pronunciation'));
  await pumpUntil(tester, find.byKey(const Key('spe_prompt')));
  await pumpFrames(tester, 8);

  const List<String> phrases = <String>[
    'hola',
    'buenos días',
    'gracias',
    'por favor',
  ];

  for (int i = 1; i <= phrases.length; i++) {
    expect(textOf(tester, const Key('spe_counter')), 'Phrase $i of 4');
    expect(textOf(tester, const Key('spe_prompt')), phrases[i - 1]);

    await _recordAndStop(tester, const Key('spe_result_fail'));
    expect(isEnabled(tester, const Key('btn_next')), isFalse);
    if (i == 1) {
      expect(textOf(tester, const Key('spe_score')), 'Score: 50%');
      expect(textOf(tester, const Key('spe_heard')), 'We heard: ho');
    }

    await _recordAndStop(tester, const Key('spe_result_pass'));
    expect(textOf(tester, const Key('spe_score')), 'Score: 100%');
    expect(isEnabled(tester, const Key('btn_next')), isTrue);

    await tapKey(tester, const Key('btn_next'));
    if (i < 4) {
      await pumpUntil(tester, find.text('Phrase ${i + 1} of 4'));
    } else {
      await pumpUntil(tester, find.byKey(const Key('spe_set_complete')));
      expect(find.text('4 of 4 phrases done'), findsOneWidget);
    }
  }

  await tester.pageBack();
  await pumpFrames(tester, 8);
  await pumpUntil(tester, find.byKey(const Key('nav_progress')));
}

Future<void> openProgress(WidgetTester tester) async {
  await tapKey(tester, const Key('nav_progress'));
  await pumpUntil(tester, find.byKey(const Key('progress_overall_percent')));
  await pumpFrames(tester, 8);
}
