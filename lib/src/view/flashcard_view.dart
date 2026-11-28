import 'package:flutter/material.dart' hide View;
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
