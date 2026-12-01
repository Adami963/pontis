import 'package:flutter/material.dart' hide View;
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/speech_evaluation_controller.dart';
import 'package:pontis/src/model/pronunciation/speech_evaluation_model.dart';
import 'package:pontis/src/model/pronunciation/speech_session_state.dart';

/// MVC View presenting pronunciation practice exercises (SRS 3.2.3).
///
/// The controller, model and phrase set are injected through the constructor
/// because Flutter widgets are immutable; [setController] and [setModel]
/// therefore throw. The widget's [State] is the [ModelListener]: it
/// subscribes in [initState], unsubscribes in [dispose], and rebuilds on every
/// [ModelEvent]. Every user action is dispatched through
/// [SpeechEvaluationController.operation].
class SpeechEvaluationView extends StatefulWidget implements View {
  final SpeechEvaluationController _controller;
  final SpeechEvaluationModel _model;
  final List<PronunciationExercise> _exercises;

  /// Creates a [SpeechEvaluationView] bound to [controller], [model] and the
  /// ordered [exercises] phrase set (SV0).
  const SpeechEvaluationView({
    super.key,
    required SpeechEvaluationController controller,
    required SpeechEvaluationModel model,
    required List<PronunciationExercise> exercises,
  })  : _controller = controller,
        _model = model,
        _exercises = exercises;

  @override
  SpeechEvaluationController getController() => _controller;

  @override
  void setController(Controller controller) {
    throw UnsupportedError(
      'SpeechEvaluationView: the controller is injected via the constructor.',
    );
  }

  @override
  SpeechEvaluationModel getModel() => _model;

  @override
  void setModel(Model model) {
    throw UnsupportedError(
      'SpeechEvaluationView: the model is injected via the constructor.',
    );
  }

  /// The ordered pronunciation phrase set shown by this view.
  List<PronunciationExercise> getExercises() => _exercises;

  @override
  State<SpeechEvaluationView> createState() => _SpeechEvaluationViewState();
}

class _SpeechEvaluationViewState extends State<SpeechEvaluationView>
    implements ModelListener {
  @override
  void initState() {
    super.initState();
    final List<PronunciationExercise> exercises = widget.getExercises();
    final SpeechEvaluationModel model = widget.getModel();
    if (exercises.isNotEmpty && model.getStatus() == SpeechSessionStatus.idle) {
      // SV1: dispatch before subscribing so no setState runs in initState.
      _dispatch('load', exercises);
    }
    model.addModelListener(this);
  }

  @override
  void didUpdateWidget(covariant SpeechEvaluationView oldWidget) {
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
  void _dispatch(String action, [dynamic payload]) {
    widget.getController().operation(action, payload);
  }

  Widget _buildMicButton(SpeechSessionStatus status) {
    return switch (status) {
      SpeechSessionStatus.idle => ElevatedButton.icon(
          key: const Key('btn_mic'),
          onPressed: () => _dispatch('startRecording'),
          icon: const Icon(Icons.mic),
          label: const Text('Record'),
        ),
      SpeechSessionStatus.recording => ElevatedButton.icon(
          key: const Key('btn_mic'),
          onPressed: () => _dispatch('stopRecording'),
          icon: const Icon(Icons.stop),
          label: const Text('Stop'),
        ),
      SpeechSessionStatus.evaluating => ElevatedButton.icon(
          key: const Key('btn_mic'),
          onPressed: null,
          icon: const Icon(Icons.hourglass_top),
          label: const Text('Checking…'),
        ),
    };
  }

  Widget _buildResultCard(PronunciationResult result) {
    final bool passed = result.passed;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  passed ? Icons.check_circle : Icons.cancel,
                  color: passed ? Colors.green : Colors.red,
                  key: Key(passed ? 'spe_result_pass' : 'spe_result_fail'),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    passed
                        ? 'Great pronunciation!'
                        : 'Not quite — try again',
                    key: const Key('spe_feedback'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: passed ? Colors.green : Colors.red,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Score: ${(result.score * 100).round()}%',
              key: const Key('spe_score'),
            ),
            const SizedBox(height: 4),
            Text(
              'We heard: ${result.recognizedText}',
              key: const Key('spe_heard'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFailureBanner(
    SpeechFailure failure,
    String? message,
    SpeechSessionStatus status,
  ) {
    final String title = switch (failure) {
      SpeechFailure.microphone => 'Microphone unavailable or permission denied.',
      SpeechFailure.recognizer => 'Speech engine failed to load.',
    };
    return Card(
      key: const Key('spe_failure'),
      color: Colors.red.shade50,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
            ),
            const SizedBox(height: 4),
            Text(message ?? ''),
            const SizedBox(height: 8),
            TextButton(
              key: const Key('btn_failure_retry'),
              onPressed: status == SpeechSessionStatus.idle
                  ? () => _dispatch('startRecording')
                  : null,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<PronunciationExercise> exercises = widget.getExercises();
    if (exercises.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Pronunciation')),
        body: const Center(
          child: Text('No phrases available.', key: Key('spe_empty')),
        ),
      );
    }

    final SpeechEvaluationModel model = widget.getModel();
    final SpeechSessionStatus status = model.getStatus();
    final bool setComplete = model.isSetComplete();
    final PronunciationExercise? exercise = model.getExercise();
    final int index = model.getCurrentIndex();
    final int count = model.getPhraseCount();
    final int completed = model.getCompletedCount();
    final PronunciationResult? result = model.getLastResult();
    final SpeechFailure? failure = model.getLastFailure();
    final String? failureMessage = model.getLastFailureMessage();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pronunciation'),
        actions: const <Widget>[
          IconButton(
            key: Key('btn_reference_audio'),
            icon: Icon(Icons.volume_up),
            onPressed: null,
            tooltip: 'Audio not available yet',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (setComplete) ...<Widget>[
              const Text(
                'Set complete!',
                key: Key('spe_set_complete'),
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text('$completed of $count phrases done'),
            ] else if (exercise != null) ...<Widget>[
              Text(
                'Phrase ${index + 1} of $count',
                key: const Key('spe_counter'),
              ),
              const SizedBox(height: 8),
              Text(
                exercise.phrase,
                key: const Key('spe_prompt'),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              if (failure != null) ...<Widget>[
                _buildFailureBanner(failure, failureMessage, status),
                const SizedBox(height: 16),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  _buildMicButton(status),
                  if (status == SpeechSessionStatus.recording)
                    const Text('Recording…', key: Key('spe_status'))
                  else if (status == SpeechSessionStatus.evaluating)
                    const Text('Checking…', key: Key('spe_status')),
                ],
              ),
              if (result != null) ...<Widget>[
                const SizedBox(height: 16),
                _buildResultCard(result),
              ],
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                children: <Widget>[
                  ElevatedButton(
                    key: const Key('btn_next'),
                    // Issue 34 (S-K4): keep Next enabled if already completed.
                    onPressed: (status == SpeechSessionStatus.idle &&
                            (result?.passed == true || completed > index))
                        ? () => _dispatch('next')
                        : null,
                    child: const Text('Next phrase'),
                  ),
                  OutlinedButton(
                    key: const Key('btn_skip'),
                    onPressed:
                        (status == SpeechSessionStatus.idle && !setComplete)
                            ? () => _dispatch('skip')
                            : null,
                    child: const Text('Skip'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
