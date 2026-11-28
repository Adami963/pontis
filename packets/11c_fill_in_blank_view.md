# PACKET 11C: FillInBlankView, DEMO ONLY Exercise Set & Widget Smoke Tests

### CRITICAL REQUIREMENTS ###
You are an expert Flutter engineer operating on Fedora Linux.
Strictly adhere to the policies in AGENTS.md.
You may touch EXACTLY THREE files:
  1. REWRITE `lib/src/view/fill_in_blank_view.dart` (content given in Step 1).
  2. CREATE `lib/src/data/demo/demo_fill_in_blank_set.dart` (content given in Step 2).
  3. CREATE `test/widget/fill_in_blank_view_smoke_test.dart` (spec in Step 3).
Do NOT modify any other file: nothing else under lib/ (no main.dart, no app_flow_shell.dart, no model, controller or contract), scripts/, packages/, or any existing test.
The view must NEVER call a model mutator; every user action goes through the single `_dispatch` -> `controller.operation(...)`.
Requirement IDs are DERIVED and do NOT appear in the SRS text: do NOT grep the SRS for them.
Do NOT run git add, git commit, scripts/freeze_tests.sh or scripts/run_verify.sh.
### CRITICAL REQUIREMENTS ###

## Step 0: Read (read-only)
- `lib/src/view/flashcard_view.dart` and `test/widget/flashcard_view_smoke_test.dart` (reference patterns).
- `lib/src/controller/fill_in_blank_controller.dart`, `lib/src/model/fillinblank/fill_in_blank_model.dart`, `lib/src/model/fillinblank/answer_checker.dart`, `lib/src/contract/domain_contract.dart`.

## Step 1: Replace the whole content of `lib/src/view/fill_in_blank_view.dart` with:
```dart
import 'package:flutter/material.dart' hide View;
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/fill_in_blank_controller.dart';
import 'package:pontis/src/model/fillinblank/fill_in_blank_model.dart';

/// One exercise plus its word bank; the payload shape of the controller's
/// 'load' action (ruling FB8).
typedef FillInBlankItem = ({
  FillInBlankExercise exercise,
  List<WordTile> wordBank,
});

/// MVC View presenting fill-in-the-blank sentence exercises (SRS 3.2.2).
///
/// The controller, model and exercise set are injected through the
/// constructor because Flutter widgets are immutable; [setController] and
/// [setModel] therefore throw. The widget's [State] is the [ModelListener]:
/// it subscribes in initState, unsubscribes in dispose, and rebuilds on every
/// [ModelEvent]. Every user action is dispatched through
/// [FillInBlankController.operation].
class FillInBlankView extends StatefulWidget implements View {
  final FillInBlankController _controller;
  final FillInBlankModel _model;
  final List<FillInBlankItem> _exercises;

  /// Creates a [FillInBlankView] bound to [controller], [model] and the
  /// ordered [exercises] set (FV0, FV2).
  const FillInBlankView({
    super.key,
    required FillInBlankController controller,
    required FillInBlankModel model,
    required List<FillInBlankItem> exercises,
  })  : _controller = controller,
        _model = model,
        _exercises = exercises;

  @override
  FillInBlankController getController() => _controller;

  @override
  void setController(Controller controller) {
    throw UnsupportedError(
      'FillInBlankView: the controller is injected via the constructor.',
    );
  }

  @override
  FillInBlankModel getModel() => _model;

  @override
  void setModel(Model model) {
    throw UnsupportedError(
      'FillInBlankView: the model is injected via the constructor.',
    );
  }

  /// The ordered exercise set shown by this view.
  List<FillInBlankItem> getExercises() => _exercises;

  @override
  State<FillInBlankView> createState() => _FillInBlankViewState();
}

class _FillInBlankViewState extends State<FillInBlankView>
    implements ModelListener {
  /// Index of the current item in the injected set (UI state only, FV2).
  int _index = 0;

  @override
  void initState() {
    super.initState();
    final List<FillInBlankItem> items = widget.getExercises();
    final FillInBlankExercise? loaded = widget.getModel().getExercise();
    if (loaded == null) {
      if (items.isNotEmpty) {
        // FV1: dispatch before subscribing so no setState runs in initState.
        _dispatch('load', items[0]);
      }
    } else {
      final int found =
          items.indexWhere((FillInBlankItem i) => i.exercise.id == loaded.id);
      _index = found < 0 ? 0 : found;
    }
    widget.getModel().addModelListener(this);
  }

  @override
  void didUpdateWidget(covariant FillInBlankView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.getModel(), widget.getModel())) {
      oldWidget.getModel().removeModelListener(this);
      widget.getModel().addModelListener(this);
    }
  }

  @override
  void dispose() {
    widget.getModel().removeModelListener(this);
    super.dispose();
  }

  @override
  void modelChanged(ModelEvent event) {
    if (mounted) {
      setState(() {});
    }
  }

  /// The ONLY path from user input to the MVC system.
  void _dispatch(String action, [Object? payload]) {
    widget.getController().operation(action, payload);
  }

  void _goToNext() {
    final int next = _index + 1;
    setState(() {
      _index = next;
    });
    _dispatch('load', widget.getExercises()[next]);
  }

  Widget _buildSlot(
    int slot,
    Map<int, WordTile> placed,
    Map<int, bool> results,
    bool evaluated,
  ) {
    final WordTile? tile = placed[slot];
    final bool? ok = evaluated ? results[slot] : null;
    final Color? color = ok == null ? null : (ok ? Colors.green : Colors.red);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        OutlinedButton(
          key: Key('fib_slot_$slot'),
          style: color == null
              ? null
              : OutlinedButton.styleFrom(
                  foregroundColor: color,
                  disabledForegroundColor: color,
                  side: BorderSide(color: color, width: 2),
                ),
          onPressed: (tile == null || evaluated)
              ? null
              : () => _dispatch('remove', slot),
          child: Text(tile?.text ?? '___'),
        ),
        if (ok == true)
          Icon(
            Icons.check_circle,
            key: Key('fib_slot_${slot}_correct'),
            color: Colors.green,
          ),
        if (ok == false)
          Icon(
            Icons.cancel,
            key: Key('fib_slot_${slot}_wrong'),
            color: Colors.red,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final FillInBlankModel model = widget.getModel();
    final FillInBlankExercise? exercise = model.getExercise();

    if (exercise == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Fill in the Blank')),
        body: const Center(
          child: Text('No exercises available', key: Key('fib_empty')),
        ),
      );
    }

    final List<Blank> blanks = exercise.sentence.blanks;
    final Map<int, WordTile> placed = model.getPlacedTiles();
    final List<WordTile> available = model.getAvailableTiles();
    final bool evaluated = model.isEvaluated();
    final bool correct = model.isCorrect();
    final Map<int, bool> results = model.getSlotResults();
    final String? correctSentence = model.getCorrectSentence();
    final bool allFilled = placed.length == blanks.length;
    final List<FillInBlankItem> items = widget.getExercises();
    final bool isLast = _index >= items.length - 1;
    final List<String> tokens = exercise.sentence.text.split(' ');
    final Map<int, int> slotByPosition = <int, int>{
      for (int i = 0; i < blanks.length; i++) blanks[i].position: i,
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Fill in the Blank'),
        actions: <Widget>[
          const IconButton(
            key: Key('btn_sentence_audio'),
            tooltip: 'Audio not available yet',
            icon: Icon(Icons.volume_up),
            onPressed: null,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Exercise ${_index + 1} of ${items.length}',
              key: const Key('fib_counter'),
            ),
            const SizedBox(height: 8),
            Text(
              exercise.prompt,
              key: const Key('fib_prompt'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Wrap(
              key: const Key('fib_sentence'),
              spacing: 6,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                for (int t = 0; t < tokens.length; t++)
                  if (slotByPosition.containsKey(t))
                    _buildSlot(slotByPosition[t]!, placed, results, evaluated)
                  else
                    Text(tokens[t], style: const TextStyle(fontSize: 20)),
              ],
            ),
            const SizedBox(height: 24),
            Wrap(
              key: const Key('fib_bank'),
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final WordTile tile in available)
                  ActionChip(
                    key: Key('fib_tile_${tile.id}'),
                    label: Text(tile.text),
                    onPressed: (evaluated || allFilled)
                        ? null
                        : () => _dispatch('place', tile),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Wrap(
              spacing: 8,
              children: <Widget>[
                ElevatedButton(
                  key: const Key('btn_fib_submit'),
                  onPressed: (!evaluated && allFilled)
                      ? () => _dispatch('submit')
                      : null,
                  child: const Text('Submit'),
                ),
                OutlinedButton(
                  key: const Key('btn_fib_reset'),
                  onPressed: (placed.isEmpty && !evaluated)
                      ? null
                      : () => _dispatch('reset'),
                  child: const Text('Reset'),
                ),
              ],
            ),
            if (evaluated) ...<Widget>[
              const SizedBox(height: 24),
              Text(
                correct ? 'Correct!' : 'Try again',
                key: const Key('fib_feedback'),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: correct ? Colors.green : Colors.red,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                exercise.sentence.translation,
                key: const Key('fib_translation'),
              ),
              if (!correct && correctSentence != null) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  'Correct answer: $correctSentence',
                  key: const Key('fib_correct_sentence'),
                ),
                Text(exercise.hint, key: const Key('fib_explanation')),
              ],
              const SizedBox(height: 16),
              if (!isLast)
                ElevatedButton(
                  key: const Key('btn_fib_next'),
                  onPressed: _goToNext,
                  child: const Text('Next exercise'),
                )
              else
                const Text('Set complete', key: Key('fib_set_complete')),
            ],
          ],
        ),
      ),
    );
  }
}
```

## Step 2: Create `lib/src/data/demo/demo_fill_in_blank_set.dart` with:
```dart
/// DEMO ONLY: fill-in-the-blank exercise set for class c-es-2 (ruling FV7).
///
/// Temporary demonstration data until a Tatoeba content source exists
/// (open issues 29 and 31). Every blank is a standalone `___` token with no
/// attached punctuation. Never used by model or controller tests.
library;

import 'package:pontis/src/contract/domain_contract.dart';

/// Curriculum class id this demo set belongs to (DEMO outline: itemCount 5).
const String demoFillInBlankClassId = 'c-es-2';

/// Returns the five DEMO ONLY exercises with their word banks.
List<({FillInBlankExercise exercise, List<WordTile> wordBank})>
    demoFillInBlankSet() => _demoSet;

const List<({FillInBlankExercise exercise, List<WordTile> wordBank})>
    _demoSet = <({FillInBlankExercise exercise, List<WordTile> wordBank})>[
  (
    exercise: FillInBlankExercise(
      id: 'fib-es-2-1',
      prompt: 'Complete the sentence',
      hint: 'beber, 1st person singular',
      sentence: Sentence(
        text: 'Yo ___ agua',
        translation: 'I drink water',
        languageCode: 'es',
        blanks: <Blank>[Blank(position: 1, correctAnswer: 'bebo')],
      ),
    ),
    wordBank: <WordTile>[
      WordTile(id: 'fib-es-2-1-bebo', text: 'bebo'),
      WordTile(id: 'fib-es-2-1-como', text: 'como', isDistractor: true),
      WordTile(id: 'fib-es-2-1-vivo', text: 'vivo', isDistractor: true),
    ],
  ),
  (
    exercise: FillInBlankExercise(
      id: 'fib-es-2-2',
      prompt: 'Complete the sentence',
      hint: 'vivir, 3rd person singular',
      sentence: Sentence(
        text: 'Ella ___ en Madrid',
        translation: 'She lives in Madrid',
        languageCode: 'es',
        blanks: <Blank>[Blank(position: 1, correctAnswer: 'vive')],
      ),
    ),
    wordBank: <WordTile>[
      WordTile(id: 'fib-es-2-2-vive', text: 'vive'),
      WordTile(id: 'fib-es-2-2-come', text: 'come', isDistractor: true),
      WordTile(id: 'fib-es-2-2-habla', text: 'habla', isDistractor: true),
    ],
  ),
  (
    exercise: FillInBlankExercise(
      id: 'fib-es-2-3',
      prompt: 'Complete the sentence',
      hint: 'hablar, 1st person plural',
      sentence: Sentence(
        text: 'Nosotros ___ español',
        translation: 'We speak Spanish',
        languageCode: 'es',
        blanks: <Blank>[Blank(position: 1, correctAnswer: 'hablamos')],
      ),
    ),
    wordBank: <WordTile>[
      WordTile(id: 'fib-es-2-3-hablamos', text: 'hablamos'),
      WordTile(id: 'fib-es-2-3-comemos', text: 'comemos', isDistractor: true),
      WordTile(id: 'fib-es-2-3-vivimos', text: 'vivimos', isDistractor: true),
    ],
  ),
  (
    exercise: FillInBlankExercise(
      id: 'fib-es-2-4',
      prompt: 'Complete the sentence',
      hint: 'beber, 3rd person singular',
      sentence: Sentence(
        text: 'El gato ___ leche',
        translation: 'The cat drinks milk',
        languageCode: 'es',
        blanks: <Blank>[Blank(position: 2, correctAnswer: 'bebe')],
      ),
    ),
    wordBank: <WordTile>[
      WordTile(id: 'fib-es-2-4-bebe', text: 'bebe'),
      WordTile(id: 'fib-es-2-4-duerme', text: 'duerme', isDistractor: true),
      WordTile(id: 'fib-es-2-4-canta', text: 'canta', isDistractor: true),
    ],
  ),
  (
    exercise: FillInBlankExercise(
      id: 'fib-es-2-5',
      prompt: 'Complete the sentence',
      hint: 'comer and comprar, 3rd person singular',
      sentence: Sentence(
        text: 'Mi hermano ___ pan y ___ queso',
        translation: 'My brother eats bread and buys cheese',
        languageCode: 'es',
        blanks: <Blank>[
          Blank(position: 2, correctAnswer: 'come'),
          Blank(position: 5, correctAnswer: 'compra'),
        ],
      ),
    ),
    wordBank: <WordTile>[
      WordTile(id: 'fib-es-2-5-come', text: 'come'),
      WordTile(id: 'fib-es-2-5-compra', text: 'compra'),
      WordTile(id: 'fib-es-2-5-bebe', text: 'bebe', isDistractor: true),
      WordTile(id: 'fib-es-2-5-canta', text: 'canta', isDistractor: true),
    ],
  ),
];
```

## Step 3: Create `test/widget/fill_in_blank_view_smoke_test.dart`
Patterns: copy the flashcard smoke test style. Imports: `dart:math`, `package:flutter/material.dart`, `package:flutter_test/flutter_test.dart`, the contract, controller, model, `answer_checker.dart`, the view, and the demo set (only for test 10). No `DateTime.now(`, no network, NEVER `pumpAndSettle` (use `await tester.pump()`; call `await tester.ensureVisible(finder)` before tapping anything below the bank).
Fixtures (test-local, NOT the demo set):
- itemA: text 'La niña ___ pan y ___ leche', translation 'The girl eats bread and drinks milk', blanks position 2 'come' (acceptedAlternatives ['devora']) and position 5 'bebe'; exercise id 'fib-a', prompt 'Complete A', hint 'Hint A'; bank tCome('t-come','come'), tBebe('t-bebe','bebe'), tCanta('t-canta','canta', distractor).
- itemB: text 'Yo ___ agua', translation 'I drink water', blank position 1 'bebo'; id 'fib-b', prompt 'Complete B', hint 'Hint B'; bank tBebo('t-bebo','bebo'), tVivo('t-vivo','vivo', distractor).
- `class SpyFillInBlankController extends FillInBlankController` recording action names in `actions` then calling super.
- `_pumpView(tester)`: `FillInBlankModel(AnswerChecker(), random: Random(1))`, spy `..setModel(model)`, pump `MaterialApp(home: FillInBlankView(controller: spy, model: model, exercises: <FillInBlankItem>[itemA, itemB]))`, then `await tester.pump()`; return (model, controller). Do NOT clear actions (test 1 asserts the initial load).
- Find tiles ONLY by key `fib_tile_<id>` (bank order is shuffled). Tapping a bank tile fills the first empty slot.
Write EXACTLY these 10 `testWidgets`, names starting with the ID then a colon:
1. `SRS-3.2.2.2-SR-1: first render dispatches load and shows the prompt, two empty slots and all three bank tiles` (actions == ['load']; 'Complete A'; keys fib_slot_0, fib_slot_1 with text '___'; three fib_tile_ keys; 'Exercise 1 of 2')
2. `SRS-3.2.2.2-SR-2: tapping a bank tile dispatches place, fills slot 0 and removes the tile from the bank` (tap fib_tile_t-come; actions end with 'place'; slot 0 shows 'come'; fib_tile_t-come findsNothing)
3. `SRS-3.2.2.2-SR-3: tapping a filled slot dispatches remove and returns the tile to the bank` (place t-come, tap fib_slot_0; last action 'remove'; fib_tile_t-come findsOneWidget; slot 0 shows '___')
4. `SRS-3.2.2.3-RE-1: submit is disabled until every slot is filled, then dispatches submit` (check `tester.widget<ElevatedButton>(...).onPressed` is null with 0 and 1 tiles placed, non-null with 2; tap it; last action 'submit')
5. `SRS-3.2.2.3-RE-2: a correct submission shows Correct!, a correct icon on every slot and the translation` (tap t-come then t-bebe, submit; 'Correct!'; fib_slot_0_correct and fib_slot_1_correct; 'The girl eats bread and drinks milk'; no fib_correct_sentence)
6. `SRS-3.2.2.3-RSD-1: a wrong submission shows Try again, per-slot icons, the correct sentence and the hint as explanation` (tap t-canta then t-bebe, submit; 'Try again'; fib_slot_0_wrong, fib_slot_1_correct; text 'Correct answer: La niña come pan y bebe leche'; 'Hint A')
7. `CONTRACT-FB4: reset dispatches reset, empties the slots, clears feedback and restores the bank` (after a wrong submit tap btn_fib_reset; last action 'reset'; no fib_feedback; both slots '___'; three fib_tile_ keys)
8. `CONTRACT-FB9: after evaluation Next exercise loads item B and after item B is evaluated Set complete shows` (correct submit A; tap btn_fib_next; 'Complete B', 'Exercise 2 of 2', last action 'load'; place t-bebo, submit; fib_set_complete present; btn_fib_next absent)
9. `SRS-3.2.2.3-SAP-1: the sentence audio button is disabled with the tooltip Audio not available yet` (`tester.widget<IconButton>(find.byKey(const Key('btn_sentence_audio')))`: onPressed null, tooltip equals the text)
10. `CONTRACT-FV7: DEMO ONLY set has 5 valid c-es-2 exercises` (no widget pump needed, still `testWidgets` or `test`: demoFillInBlankClassId == 'c-es-2'; 5 items; for each item: count of '___' tokens in `text.split(' ')` == blanks.length; token at each blank.position == '___'; every correctAnswer equals the text of a non-distractor tile in that bank; all exercise ids unique; all tile ids unique across the set)
No loops that generate tests (loops inside test 10 are fine).

## Step 4: Verification (only these commands)
```bash
dart format lib/src/view/fill_in_blank_view.dart lib/src/data/demo/demo_fill_in_blank_set.dart test/widget/fill_in_blank_view_smoke_test.dart
flutter analyze lib/src/view/fill_in_blank_view.dart lib/src/data/demo/demo_fill_in_blank_set.dart test/widget/fill_in_blank_view_smoke_test.dart
flutter test test/widget/fill_in_blank_view_smoke_test.dart
bash scripts/guards/guard_mvc_boundaries.sh "$PWD"
```
Analyze clean; 10/10 smoke tests pass; guard passes. If a smoke test fails because of the view, you may fix the VIEW ONLY while keeping the keys, the single `_dispatch`, ModelListener on the State and no model mutator calls; report every change you made to the given view code.

### CRITICAL REQUIREMENTS ###
Touch only the three files. Never call model mutators from the view. Do NOT run run_verify.sh, freeze_tests.sh, git add or git commit.
Report: "VIEW PACKET COMPLETE: FillInBlankView + DEMO set + 10/10 smoke tests pass; MVC guard passed. Awaiting human gate."
### CRITICAL REQUIREMENTS ###
