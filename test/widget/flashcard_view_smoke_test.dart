import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/flashcard_controller.dart';
import 'package:pontis/src/model/flashcard/flashcard_model.dart';
import 'package:pontis/src/model/flashcard/fsrs_scheduler.dart';
import 'package:pontis/src/view/flashcard_view.dart';

class SpyFlashcardController extends FlashcardController {
  final List<String> actions = <String>[];

  @override
  void operation(String action, [dynamic parameter]) {
    actions.add(action);
    super.operation(action, parameter);
  }
}

const List<Flashcard> _testCards = <Flashcard>[
  Flashcard(id: 'c1', frontText: 'Hola', backText: 'Hello', audioUrl: ''),
  Flashcard(id: 'c2', frontText: 'Gracias', backText: 'Thank you', audioUrl: ''),
  Flashcard(id: 'c3', frontText: 'Por favor', backText: 'Please', audioUrl: ''),
];

Future<({FlashcardModel model, SpyFlashcardController controller})> _pumpView(
  WidgetTester tester,
) async {
  final FlashcardModel model = FlashcardModel(
    FSRSScheduler(),
    clock: () => DateTime.utc(2026, 1, 1, 9),
  );
  final SpyFlashcardController controller = SpyFlashcardController()
    ..setModel(model);
  controller.operation('load', _testCards);
  controller.actions.clear();

  await tester.pumpWidget(
    MaterialApp(
      home: FlashcardView(controller: controller, model: model),
    ),
  );

  return (model: model, controller: controller);
}

void _expectNoRatingButtons() {
  for (final Rating rating in Rating.values) {
    expect(find.byKey(Key('btn_rate_${rating.name}')), findsNothing);
  }
}

void main() {
  testWidgets(
    'SRS-3.2.1.3-CCMD-1: shows front text only, hides rating buttons, and displays remaining count',
    (WidgetTester tester) async {
      await _pumpView(tester);

      expect(find.text('Hola'), findsOneWidget);
      expect(find.text('Hello'), findsNothing);
      _expectNoRatingButtons();
      expect(find.text('3 cards remaining'), findsOneWidget);
    },
  );

  testWidgets(
    'SRS-3.2.1.3-FGI-1: tapping card flips to back text and shows all rating buttons',
    (WidgetTester tester) async {
      final ({FlashcardModel model, SpyFlashcardController controller}) harness =
          await _pumpView(tester);

      await tester.tap(find.byKey(const Key('flashcard_card_gesture')));
      await tester.pump();

      expect(find.text('Hello'), findsOneWidget);
      expect(find.byKey(const Key('btn_rate_again')), findsOneWidget);
      expect(find.byKey(const Key('btn_rate_hard')), findsOneWidget);
      expect(find.byKey(const Key('btn_rate_good')), findsOneWidget);
      expect(find.byKey(const Key('btn_rate_easy')), findsOneWidget);
      expect(harness.controller.actions, <String>['flip']);
    },
  );

  testWidgets(
    'SRS-3.2.1.2-SR-3: flipping and rating good advances to next card unflipped',
    (WidgetTester tester) async {
      final ({FlashcardModel model, SpyFlashcardController controller}) harness =
          await _pumpView(tester);

      await tester.tap(find.byKey(const Key('flashcard_card_gesture')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('btn_rate_good')));
      await tester.pump();

      expect(find.text('Gracias'), findsOneWidget);
      expect(find.text('2 cards remaining'), findsOneWidget);
      _expectNoRatingButtons();
      expect(harness.controller.actions, <String>['flip', 'rate']);
    },
  );

  testWidgets(
    'SRS-3.2.1.2-SR-3: flipping and rating good three times completes the session',
    (WidgetTester tester) async {
      await _pumpView(tester);

      for (int i = 0; i < 3; i++) {
        await tester.tap(find.byKey(const Key('flashcard_card_gesture')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('btn_rate_good')));
        await tester.pump();
      }

      expect(find.text('Session complete'), findsOneWidget);
      expect(find.byKey(const Key('flashcard_card_gesture')), findsNothing);
    },
  );

  testWidgets(
    'SRS-3.2.1.3-OR-1: tapping shuffle preserves remaining count and displays one front text',
    (WidgetTester tester) async {
      final ({FlashcardModel model, SpyFlashcardController controller}) harness =
          await _pumpView(tester);

      await tester.tap(find.byKey(const Key('btn_shuffle')));
      await tester.pump();

      expect(find.text('3 cards remaining'), findsOneWidget);
      final int visibleFronts = <String>['Hola', 'Gracias', 'Por favor']
          .where((String text) => find.text(text).evaluate().isNotEmpty)
          .length;
      expect(visibleFronts, 1);
      expect(harness.controller.actions, <String>['shuffle']);
    },
  );

  testWidgets(
    'CONTRACT-ViewDispose: replacing view unsubscribes listener cleanly on model mutation',
    (WidgetTester tester) async {
      final ({FlashcardModel model, SpyFlashcardController controller}) harness =
          await _pumpView(tester);

      await tester.pumpWidget(const SizedBox());
      harness.controller.operation('flip');

      expect(tester.takeException(), isNull);
    },
  );

  test(
    'CONTRACT-ViewInjection: setModel and setController throw UnsupportedError',
    () {
      final FlashcardModel model = FlashcardModel(
        FSRSScheduler(),
        clock: () => DateTime.utc(2026, 1, 1, 9),
      );
      final SpyFlashcardController controller = SpyFlashcardController()
        ..setModel(model);
      final FlashcardView view = FlashcardView(
        controller: controller,
        model: model,
      );

      expect(() => view.setModel(model), throwsUnsupportedError);
      expect(() => view.setController(controller), throwsUnsupportedError);
    },
  );
}
