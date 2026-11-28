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
