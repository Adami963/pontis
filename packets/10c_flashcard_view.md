# PACKET 10C: Flashcard View, Widget Smoke Test, and Demo Wiring

### CRITICAL REQUIREMENTS ###
You are an expert Flutter engineer operating on Fedora Linux.
Strictly adhere to the policies in AGENTS.md.
You may READ: AGENTS.md, lib/src/contract/domain_contract.dart, packages/mvc_framework/lib/,
lib/src/controller/flashcard_controller.dart, lib/src/model/flashcard/flashcard_model.dart,
lib/src/model/flashcard/fsrs_scheduler.dart, lib/src/view/flashcard_view.dart, lib/main.dart.
You may WRITE EXACTLY THREE files:
  - lib/src/view/flashcard_view.dart (replace the stub)
  - test/widget/flashcard_view_smoke_test.dart (new)
  - lib/main.dart (replace the demo shell)
Do NOT modify model, controller, contract, entrypoint (lib/src/entrypoint/), scripts/, packages/,
existing tests, or test/.test_manifest.sha256.
The view MUST implement View; its State MUST implement ModelListener and call setState in modelChanged.
The view MUST NEVER call a model mutator; every user action goes through controller.operation().
The view may READ model state only via getCurrentCard(), isFlipped(), getRemainingCount().
Do NOT run scripts/run_verify.sh (verify_frozen fails on the unfrozen smoke test by design).
Do NOT run git add, git commit, or scripts/freeze_tests.sh.
### CRITICAL REQUIREMENTS ###

## Step 1: Implement the view
Replace `lib/src/view/flashcard_view.dart` with:
```dart
import 'package:flutter/material.dart';
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/flashcard_controller.dart';
import 'package:pontis/src/model/flashcard/flashcard_model.dart';

/// MVC View presenting a flashcard review session (SRS 3.2.1).
///
/// The controller and model are injected through the constructor because
/// Flutter widgets are immutable; [setController] and [setModel] therefore
/// throw. The widget's [State] is the [ModelListener]: it subscribes in
/// initState, unsubscribes in dispose, and rebuilds on every [ModelEvent].
/// Every user action is dispatched through [FlashcardController.operation].
class FlashcardView extends StatefulWidget implements View {
  final FlashcardController _controller;
  final FlashcardModel _model;

  /// Creates a [FlashcardView] bound to [controller] and [model].
  const FlashcardView({
    super.key,
    required FlashcardController controller,
    required FlashcardModel model,
  })  : _controller = controller,
        _model = model;

  @override
  FlashcardController getController() => _controller;

  @override
  void setController(Controller controller) {
    throw UnsupportedError('FlashcardView: the controller is injected via the constructor.');
  }

  @override
  FlashcardModel getModel() => _model;

  @override
  void setModel(Model model) {
    throw UnsupportedError('FlashcardView: the model is injected via the constructor.');
  }

  @override
  State<FlashcardView> createState() => _FlashcardViewState();
}

class _FlashcardViewState extends State<FlashcardView> implements ModelListener {
  @override
  void initState() {
    super.initState();
    widget.getModel().addModelListener(this);
  }

  @override
  void didUpdateWidget(covariant FlashcardView oldWidget) {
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

  String _label(Rating rating) =>
      rating.name[0].toUpperCase() + rating.name.substring(1);

  @override
  Widget build(BuildContext context) {
    final FlashcardModel model = widget.getModel();
    final Flashcard? card = model.getCurrentCard();
    final bool flipped = model.isFlipped();
    final int remaining = model.getRemainingCount();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Flashcard Review'),
        actions: <Widget>[
          IconButton(
            key: const Key('btn_shuffle'),
            tooltip: 'Shuffle',
            icon: const Icon(Icons.shuffle),
            onPressed: card == null ? null : () => _dispatch('shuffle'),
          ),
        ],
      ),
      body: Center(
        child: card == null
            ? const Text(
                'Session complete',
                key: Key('flashcard_session_complete'),
                style: TextStyle(fontSize: 24),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Text(
                    '$remaining ${remaining == 1 ? 'card' : 'cards'} remaining',
                    key: const Key('flashcard_remaining'),
                  ),
                  const SizedBox(height: 16),
                  GestureDetector(
                    key: const Key('flashcard_card_gesture'),
                    onTap: () => _dispatch('flip'),
                    child: Card(
                      elevation: 4,
                      child: Container(
                        width: 300,
                        height: 200,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          flipped ? card.backText : card.frontText,
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  if (flipped)
                    Wrap(
                      spacing: 8,
                      children: <Widget>[
                        for (final Rating rating in Rating.values)
                          ElevatedButton(
                            key: Key('btn_rate_${rating.name}'),
                            onPressed: () => _dispatch('rate', rating),
                            child: Text(_label(rating)),
                          ),
                      ],
                    ),
                ],
              ),
      ),
    );
  }
}
```

## Step 2: Write the widget smoke test (exactly 7 tests)
Create `test/widget/flashcard_view_smoke_test.dart`. Define inside it:
```dart
class SpyFlashcardController extends FlashcardController {
  final List<String> actions = <String>[];

  @override
  void operation(String action, [dynamic parameter]) {
    actions.add(action);
    super.operation(action, parameter);
  }
}
```
A helper builds `FlashcardModel(FSRSScheduler(), clock: () => DateTime.utc(2026, 1, 1, 9))`,
a `SpyFlashcardController()..setModel(model)`, loads three cards THROUGH THE CONTROLLER with
`controller.operation('load', cards)` (Hola/Hello, Gracias/Thank you, Por favor/Please;
audioUrl ''), then clears `controller.actions`, then pumps
`MaterialApp(home: FlashcardView(controller: controller, model: model))`.
Tests (name each with its SRS ID and a colon):
1. SRS-3.2.1.3-CCMD-1: shows 'Hola', not 'Hello', no btn_rate_* keys, and '3 cards remaining'.
2. SRS-3.2.1.3-FGI-1: tapping flashcard_card_gesture shows 'Hello' and all four keys
   btn_rate_again/hard/good/easy; actions == ['flip'].
3. SRS-3.2.1.2-SR-3: flip then tap btn_rate_good shows 'Gracias', '2 cards remaining',
   no btn_rate_* keys; actions == ['flip', 'rate'].
4. SRS-3.2.1.2-SR-3: flipping and rating Good three times shows 'Session complete' and no
   flashcard_card_gesture.
5. SRS-3.2.1.3-OR-1: tapping btn_shuffle keeps '3 cards remaining', shows exactly one of the
   three front texts, actions == ['shuffle'].
6. CONTRACT-ViewDispose: after pumping a plain `const SizedBox()` in place of the view,
   `controller.operation('flip')` completes and `tester.takeException()` is null.
7. CONTRACT-ViewInjection: calling setModel(model) and setController(controller) on the
   view each throw UnsupportedError.
Call `await tester.pump()` after every tap. Do not use `pumpAndSettle` with timeouts, real
timers, network, audio, or DateTime.now().

## Step 3: Demo wiring in lib/main.dart
Replace `lib/main.dart` with:
```dart
import 'package:flutter/material.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/flashcard_controller.dart';
import 'package:pontis/src/model/flashcard/flashcard_model.dart';
import 'package:pontis/src/model/flashcard/fsrs_scheduler.dart';
import 'package:pontis/src/view/flashcard_view.dart';

/// TEMPORARY demo deck (Phase 6, Component 1). Replace when a real content
/// source exists (getDueCards and Supabase loading are deferred).
const List<Flashcard> _demoDeck = <Flashcard>[
  Flashcard(id: 'demo-1', frontText: 'Hola', backText: 'Hello', audioUrl: ''),
  Flashcard(id: 'demo-2', frontText: 'Gracias', backText: 'Thank you', audioUrl: ''),
  Flashcard(id: 'demo-3', frontText: 'Por favor', backText: 'Please', audioUrl: ''),
];

void main() {
  // MVC wiring: model -> controller -> (load via controller) -> view.
  final FlashcardModel model = FlashcardModel(FSRSScheduler());
  final FlashcardController controller = FlashcardController()..setModel(model);
  controller.operation('load', _demoDeck);
  final FlashcardView view = FlashcardView(controller: controller, model: model);
  controller.setView(view);
  runApp(MaterialApp(title: 'Pontis', home: view));
}
```

## Step 4: Verification
Execute:
```bash
flutter analyze
flutter test test/widget/flashcard_view_smoke_test.dart
./scripts/guards/guard_mvc_boundaries.sh
git status --short
```
Confirm:
1. flutter analyze: "No issues found!" (fix any info/warning in the three files WITHOUT changing behaviour).
2. Smoke test: 7/7 pass.
3. MVC guard: "GUARD PASSED".
4. git status shows ONLY: M lib/main.dart, M lib/src/view/flashcard_view.dart, ?? test/widget/.

### CRITICAL REQUIREMENTS ###
Do NOT modify model, controller, contract, or entrypoint files.
Do NOT run run_verify.sh, freeze_tests.sh, git add, or git commit.
Report: "VIEW PACKET COMPLETE: 7/7 smoke tests passing, MVC guard passed. Awaiting human review and visual demo."
Pause execution and wait for human review.
### CRITICAL REQUIREMENTS ###
