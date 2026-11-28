import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/fill_in_blank_controller.dart';
import 'package:pontis/src/data/demo/demo_fill_in_blank_set.dart';
import 'package:pontis/src/model/fillinblank/answer_checker.dart';
import 'package:pontis/src/model/fillinblank/fill_in_blank_model.dart';
import 'package:pontis/src/view/fill_in_blank_view.dart';

class SpyFillInBlankController extends FillInBlankController {
  final List<String> actions = <String>[];

  @override
  void operation(String action, [dynamic parameter]) {
    actions.add(action);
    super.operation(action, parameter);
  }
}

const WordTile _tCome = WordTile(id: 't-come', text: 'come');
const WordTile _tBebe = WordTile(id: 't-bebe', text: 'bebe');
const WordTile _tCanta = WordTile(
  id: 't-canta',
  text: 'canta',
  isDistractor: true,
);

const FillInBlankItem _itemA = (
  exercise: FillInBlankExercise(
    id: 'fib-a',
    prompt: 'Complete A',
    hint: 'Hint A',
    sentence: Sentence(
      text: 'La niña ___ pan y ___ leche',
      translation: 'The girl eats bread and drinks milk',
      languageCode: 'es',
      blanks: <Blank>[
        Blank(
          position: 2,
          correctAnswer: 'come',
          acceptedAlternatives: <String>['devora'],
        ),
        Blank(position: 5, correctAnswer: 'bebe'),
      ],
    ),
  ),
  wordBank: <WordTile>[_tCome, _tBebe, _tCanta],
);

const WordTile _tBebo = WordTile(id: 't-bebo', text: 'bebo');
const WordTile _tVivo = WordTile(
  id: 't-vivo',
  text: 'vivo',
  isDistractor: true,
);

const FillInBlankItem _itemB = (
  exercise: FillInBlankExercise(
    id: 'fib-b',
    prompt: 'Complete B',
    hint: 'Hint B',
    sentence: Sentence(
      text: 'Yo ___ agua',
      translation: 'I drink water',
      languageCode: 'es',
      blanks: <Blank>[
        Blank(position: 1, correctAnswer: 'bebo'),
      ],
    ),
  ),
  wordBank: <WordTile>[_tBebo, _tVivo],
);

Future<({FillInBlankModel model, SpyFillInBlankController controller})>
    _pumpView(WidgetTester tester) async {
  final FillInBlankModel model = FillInBlankModel(
    AnswerChecker(),
    random: Random(1),
  );
  final SpyFillInBlankController spy = SpyFillInBlankController()
    ..setModel(model);

  await tester.pumpWidget(
    MaterialApp(
      home: FillInBlankView(
        controller: spy,
        model: model,
        exercises: <FillInBlankItem>[_itemA, _itemB],
      ),
    ),
  );
  await tester.pump();

  return (model: model, controller: spy);
}

Future<void> _tapTile(WidgetTester tester, String id) async {
  final Finder finder = find.byKey(Key('fib_tile_$id'));
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pump();
}

Future<void> _tapKey(WidgetTester tester, String keyName) async {
  final Finder finder = find.byKey(Key(keyName));
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pump();
}

void main() {
  testWidgets(
    'SRS-3.2.2.2-SR-1: first render dispatches load and shows the prompt, two empty slots and all three bank tiles',
    (WidgetTester tester) async {
      final ({
        FillInBlankModel model,
        SpyFillInBlankController controller
      }) harness = await _pumpView(tester);

      expect(harness.controller.actions, <String>['load']);
      expect(find.text('Complete A'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('fib_slot_0')),
          matching: find.text('___'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('fib_slot_1')),
          matching: find.text('___'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('fib_tile_t-come')), findsOneWidget);
      expect(find.byKey(const Key('fib_tile_t-bebe')), findsOneWidget);
      expect(find.byKey(const Key('fib_tile_t-canta')), findsOneWidget);
      expect(find.text('Exercise 1 of 2'), findsOneWidget);
    },
  );

  testWidgets(
    'SRS-3.2.2.2-SR-2: tapping a bank tile dispatches place, fills slot 0 and removes the tile from the bank',
    (WidgetTester tester) async {
      final ({
        FillInBlankModel model,
        SpyFillInBlankController controller
      }) harness = await _pumpView(tester);

      await _tapTile(tester, 't-come');

      expect(harness.controller.actions.last, 'place');
      expect(
        find.descendant(
          of: find.byKey(const Key('fib_slot_0')),
          matching: find.text('come'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('fib_tile_t-come')), findsNothing);
    },
  );

  testWidgets(
    'SRS-3.2.2.2-SR-3: tapping a filled slot dispatches remove and returns the tile to the bank',
    (WidgetTester tester) async {
      final ({
        FillInBlankModel model,
        SpyFillInBlankController controller
      }) harness = await _pumpView(tester);

      await _tapTile(tester, 't-come');
      await _tapKey(tester, 'fib_slot_0');

      expect(harness.controller.actions.last, 'remove');
      expect(find.byKey(const Key('fib_tile_t-come')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('fib_slot_0')),
          matching: find.text('___'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'SRS-3.2.2.3-RE-1: submit is disabled until every slot is filled, then dispatches submit',
    (WidgetTester tester) async {
      final ({
        FillInBlankModel model,
        SpyFillInBlankController controller
      }) harness = await _pumpView(tester);

      expect(
        tester
            .widget<ElevatedButton>(find.byKey(const Key('btn_fib_submit')))
            .onPressed,
        isNull,
      );

      await _tapTile(tester, 't-come');
      expect(
        tester
            .widget<ElevatedButton>(find.byKey(const Key('btn_fib_submit')))
            .onPressed,
        isNull,
      );

      await _tapTile(tester, 't-bebe');
      expect(
        tester
            .widget<ElevatedButton>(find.byKey(const Key('btn_fib_submit')))
            .onPressed,
        isNotNull,
      );

      await _tapKey(tester, 'btn_fib_submit');
      expect(harness.controller.actions.last, 'submit');
    },
  );

  testWidgets(
    'SRS-3.2.2.3-RE-2: a correct submission shows Correct!, a correct icon on every slot and the translation',
    (WidgetTester tester) async {
      await _pumpView(tester);

      await _tapTile(tester, 't-come');
      await _tapTile(tester, 't-bebe');
      await _tapKey(tester, 'btn_fib_submit');

      expect(find.text('Correct!'), findsOneWidget);
      expect(find.byKey(const Key('fib_slot_0_correct')), findsOneWidget);
      expect(find.byKey(const Key('fib_slot_1_correct')), findsOneWidget);
      expect(
        find.text('The girl eats bread and drinks milk'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('fib_correct_sentence')), findsNothing);
    },
  );

  testWidgets(
    'SRS-3.2.2.3-RSD-1: a wrong submission shows Try again, per-slot icons, the correct sentence and the hint as explanation',
    (WidgetTester tester) async {
      await _pumpView(tester);

      await _tapTile(tester, 't-canta');
      await _tapTile(tester, 't-bebe');
      await _tapKey(tester, 'btn_fib_submit');

      expect(find.text('Try again'), findsOneWidget);
      expect(find.byKey(const Key('fib_slot_0_wrong')), findsOneWidget);
      expect(find.byKey(const Key('fib_slot_1_correct')), findsOneWidget);
      expect(
        find.text('Correct answer: La niña come pan y bebe leche'),
        findsOneWidget,
      );
      expect(find.text('Hint A'), findsOneWidget);
    },
  );

  testWidgets(
    'CONTRACT-FB4: reset dispatches reset, empties the slots, clears feedback and restores the bank',
    (WidgetTester tester) async {
      final ({
        FillInBlankModel model,
        SpyFillInBlankController controller
      }) harness = await _pumpView(tester);

      await _tapTile(tester, 't-canta');
      await _tapTile(tester, 't-bebe');
      await _tapKey(tester, 'btn_fib_submit');
      await _tapKey(tester, 'btn_fib_reset');

      expect(harness.controller.actions.last, 'reset');
      expect(find.byKey(const Key('fib_feedback')), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const Key('fib_slot_0')),
          matching: find.text('___'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('fib_slot_1')),
          matching: find.text('___'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('fib_tile_t-come')), findsOneWidget);
      expect(find.byKey(const Key('fib_tile_t-bebe')), findsOneWidget);
      expect(find.byKey(const Key('fib_tile_t-canta')), findsOneWidget);
    },
  );

  testWidgets(
    'CONTRACT-FB9: after evaluation Next exercise loads item B and after item B is evaluated Set complete shows',
    (WidgetTester tester) async {
      final ({
        FillInBlankModel model,
        SpyFillInBlankController controller
      }) harness = await _pumpView(tester);

      await _tapTile(tester, 't-come');
      await _tapTile(tester, 't-bebe');
      await _tapKey(tester, 'btn_fib_submit');
      await _tapKey(tester, 'btn_fib_next');

      expect(find.text('Complete B'), findsOneWidget);
      expect(find.text('Exercise 2 of 2'), findsOneWidget);
      expect(harness.controller.actions.last, 'load');

      await _tapTile(tester, 't-bebo');
      await _tapKey(tester, 'btn_fib_submit');

      expect(find.byKey(const Key('fib_set_complete')), findsOneWidget);
      expect(find.byKey(const Key('btn_fib_next')), findsNothing);
    },
  );

  testWidgets(
    'SRS-3.2.2.3-SAP-1: the sentence audio button is disabled with the tooltip Audio not available yet',
    (WidgetTester tester) async {
      await _pumpView(tester);

      final IconButton audioButton = tester.widget<IconButton>(
        find.byKey(const Key('btn_sentence_audio')),
      );
      expect(audioButton.onPressed, isNull);
      expect(audioButton.tooltip, 'Audio not available yet');
    },
  );

  testWidgets(
    'CONTRACT-FV7: DEMO ONLY set has 5 valid c-es-2 exercises',
    (WidgetTester tester) async {
      expect(demoFillInBlankClassId, 'c-es-2');
      final List<FillInBlankItem> items = demoFillInBlankSet();
      expect(items.length, 5);

      final Set<String> exerciseIds = <String>{};
      final Set<String> tileIds = <String>{};
      int totalTiles = 0;

      for (final FillInBlankItem item in items) {
        exerciseIds.add(item.exercise.id);
        final List<String> tokens = item.exercise.sentence.text.split(' ');
        final List<Blank> blanks = item.exercise.sentence.blanks;
        expect(
          tokens.where((String t) => t == '___').length,
          blanks.length,
        );
        for (final Blank blank in blanks) {
          expect(tokens[blank.position], '___');
          expect(
            item.wordBank.any(
              (WordTile tile) =>
                  !tile.isDistractor && tile.text == blank.correctAnswer,
            ),
            isTrue,
          );
        }
        for (final WordTile tile in item.wordBank) {
          totalTiles++;
          tileIds.add(tile.id);
        }
      }

      expect(exerciseIds.length, items.length);
      expect(tileIds.length, totalTiles);
    },
  );
}
