import 'package:flutter/material.dart' hide View;
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/test_scoring_controller.dart';
import 'package:pontis/src/model/test/test_scoring_model.dart';

/// MVC View observing module test scoring state and presenting assessment questions.
///
/// The controller, model, test and user-id provider are injected through the
/// constructor because Flutter widgets are immutable; [setController] and
/// [setModel] therefore throw. All user input flows through [_dispatch] to
/// [TestScoringController.operation].
class TestScoringView extends StatefulWidget implements View {
  final TestScoringController _controller;
  final TestScoringModel _model;

  /// The module test presented by this view.
  final Test test;

  /// Supplies the active learner id when starting or retaking [test].
  final String Function() userIdProvider;

  /// Creates a [TestScoringView] bound to [controller], [model], [test], and
  /// [userIdProvider].
  const TestScoringView({
    super.key,
    required TestScoringController controller,
    required TestScoringModel model,
    required this.test,
    required this.userIdProvider,
  })  : _controller = controller,
        _model = model;

  @override
  TestScoringController getController() => _controller;

  @override
  void setController(Controller controller) {
    throw UnsupportedError(
      'TestScoringView: the controller is injected via the constructor.',
    );
  }

  @override
  TestScoringModel getModel() => _model;

  @override
  void setModel(Model model) {
    throw UnsupportedError(
      'TestScoringView: the model is injected via the constructor.',
    );
  }

  @override
  State<TestScoringView> createState() => _TestScoringViewState();
}

class _TestScoringViewState extends State<TestScoringView>
    implements ModelListener {
  @override
  void initState() {
    super.initState();
    widget.getModel().addModelListener(this);
  }

  @override
  void didUpdateWidget(covariant TestScoringView oldWidget) {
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

  String _imageFileName(String imageUrl) {
    final List<String> segments = Uri.parse(imageUrl).pathSegments;
    final String last = segments.isNotEmpty ? segments.last : '';
    return last.isNotEmpty ? last : imageUrl;
  }

  Widget _buildIntro(TestScoringModel model, String userId) {
    final PrerequisiteNotMetException? lock =
        model.getPrerequisiteLock(widget.test.id);
    final bool hasUser = userId.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          widget.test.title,
          key: const Key('mt_title'),
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          '${widget.test.questions.length} questions · passing score ${widget.test.passingScore}%',
          key: const Key('mt_info'),
        ),
        const SizedBox(height: 16),
        if (lock != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                'Test locked: complete ${lock.uncompletedItem}',
                key: const Key('mt_lock'),
              ),
            ),
          )
        else ...<Widget>[
          ElevatedButton(
            key: const Key('btn_start'),
            onPressed: hasUser
                ? () => _dispatch('start', (test: widget.test, userId: userId))
                : null,
            child: const Text('Start test'),
          ),
          if (!hasUser) ...<Widget>[
            const SizedBox(height: 8),
            const Text(
              'Sign in to take this test',
              key: Key('mt_no_user'),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildFinished(TestScoringModel model, String userId) {
    final TestAttempt? attempt = model.getLastAttempt();
    final int score = attempt?.score ?? model.getScore();
    final bool passed =
        attempt?.passed ?? (score >= widget.test.passingScore);
    final PrerequisiteNotMetException? lock =
        model.getPrerequisiteLock(widget.test.id);
    final bool hasUser = userId.trim().isNotEmpty;

    return Card(
      key: const Key('mt_summary'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Score: $score%',
              key: const Key('mt_final_score'),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              passed ? 'Passed' : 'Failed',
              key: const Key('mt_outcome'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: passed ? Colors.green : Colors.red,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Passing score: ${widget.test.passingScore}%',
              key: const Key('mt_summary_passing'),
            ),
            if (lock == null) ...<Widget>[
              const SizedBox(height: 16),
              ElevatedButton(
                key: const Key('btn_retake'),
                onPressed: hasUser
                    ? () => _dispatch(
                          'start',
                          (test: widget.test, userId: userId),
                        )
                    : null,
                child: const Text('Retake test'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionMedia(Question question) {
    return switch (question) {
      SimulationQuestion() => Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              question.scenarioText,
              key: const Key('mt_scenario'),
            ),
          ),
        ),
      ImageQuestion() => Container(
          key: const Key('mt_image_placeholder'),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade400),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: <Widget>[
              const Icon(Icons.image),
              const SizedBox(width: 8),
              Expanded(
                child: Text('Image: ${_imageFileName(question.imageUrl)}'),
              ),
            ],
          ),
        ),
      AudioQuestion() => const Tooltip(
          message: 'Audio playback not available yet',
          child: IconButton(
            key: Key('btn_play_audio'),
            icon: Icon(Icons.play_arrow),
            onPressed: null,
          ),
        ),
      _ => const SizedBox.shrink(),
    };
  }

  Widget _buildQuestion(TestScoringModel model, Question question) {
    final int index = model.getCurrentQuestionIndex();
    final int count = model.getQuestionCount();
    final AnswerOption? selectedOption = model.getSelectedOption();
    final bool? currentResult = model.getCurrentResult();
    final bool submitted = currentResult != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(
              'Question ${index + 1} of $count',
              key: const Key('mt_counter'),
            ),
            Text(
              'Score: ${model.getScore()}%',
              key: const Key('mt_score'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          question.prompt,
          key: const Key('mt_prompt'),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        _buildQuestionMedia(question),
        const SizedBox(height: 12),
        for (int i = 0; i < question.options.length; i++)
          ListTile(
            key: Key('mt_option_$i'),
            leading: Icon(
              identical(selectedOption, question.options[i])
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
            ),
            title: Text(question.options[i].text),
            onTap: submitted
                ? null
                : () => _dispatch('select', question.options[i]),
            trailing: (submitted && question.options[i].isCorrect)
                ? Icon(Icons.check, key: Key('mt_correct_$i'))
                : null,
          ),
        if (currentResult != null) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            currentResult ? 'Correct' : 'Incorrect',
            key: Key(
              currentResult ? 'mt_result_correct' : 'mt_result_incorrect',
            ),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: currentResult ? Colors.green : Colors.red,
            ),
          ),
        ],
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            ElevatedButton(
              key: const Key('btn_submit'),
              onPressed: (selectedOption != null && !submitted)
                  ? () => _dispatch('submit')
                  : null,
              child: const Text('Submit'),
            ),
            if (index < count - 1)
              ElevatedButton(
                key: const Key('btn_next'),
                onPressed: submitted ? () => _dispatch('next') : null,
                child: const Text('Next'),
              )
            else if (index == count - 1)
              ElevatedButton(
                key: const Key('btn_finish'),
                onPressed: submitted ? () => _dispatch('finish') : null,
                child: const Text('Finish'),
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final TestScoringModel model = widget.getModel();
    final bool started = identical(model.getTest(), widget.test);
    final String userId = widget.userIdProvider();

    Widget content;
    if (!started) {
      content = _buildIntro(model, userId);
    } else if (model.isFinished()) {
      content = _buildFinished(model, userId);
    } else if (model.isAtEnd()) {
      content = ElevatedButton(
        key: const Key('btn_finish'),
        onPressed: () => _dispatch('finish'),
        child: const Text('Finish'),
      );
    } else {
      final Question? question = model.getCurrentQuestion();
      content = question != null
          ? _buildQuestion(model, question)
          : const SizedBox.shrink();
    }

    return Scaffold(
      appBar: AppBar(title: Text(widget.test.title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: content,
      ),
    );
  }
}
