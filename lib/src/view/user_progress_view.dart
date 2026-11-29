import 'package:flutter/material.dart' hide View;
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/user_progress_controller.dart';
import 'package:pontis/src/model/progress/curriculum_outline.dart';
import 'package:pontis/src/model/progress/user_progress_model.dart';

/// MVC View for SRS 3.2.6 user progress dashboard and offline sync status.
///
/// Each module section also displays the end-of-module test lock status badge.
/// The controller, model, and curriculum outline are injected through the
/// constructor because Flutter widgets are immutable; [setController] and
/// [setModel] therefore throw. The widget's [State] is the [ModelListener]:
/// it subscribes in initState, re-subscribes in didUpdateWidget, unsubscribes
/// in dispose, and rebuilds on every [ModelEvent]. Every user action is
/// dispatched through [UserProgressController.operation].
class UserProgressView extends StatefulWidget implements View {
  final UserProgressController _controller;
  final UserProgressModel _model;
  final CurriculumOutline _outline;

  /// Creates a [UserProgressView] bound to [controller], [model], and [outline].
  const UserProgressView({
    super.key,
    required UserProgressController controller,
    required UserProgressModel model,
    required CurriculumOutline outline,
  })  : _controller = controller,
        _model = model,
        _outline = outline;

  @override
  UserProgressController getController() => _controller;

  @override
  void setController(Controller controller) {
    throw UnsupportedError(
      'UserProgressView: the controller is injected via the constructor.',
    );
  }

  @override
  UserProgressModel getModel() => _model;

  @override
  void setModel(Model model) {
    throw UnsupportedError(
      'UserProgressView: the model is injected via the constructor.',
    );
  }

  @override
  State<UserProgressView> createState() => _UserProgressViewState();
}

class _UserProgressViewState extends State<UserProgressView>
    implements ModelListener {
  @override
  void initState() {
    super.initState();
    widget.getModel().addModelListener(this);
  }

  @override
  void didUpdateWidget(covariant UserProgressView oldWidget) {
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
  void _dispatch(String action, [Object? parameter]) {
    widget.getController().operation(action, parameter);
  }

  List<String> _distinctLanguageCodes() {
    final List<String> codes = <String>[];
    final Set<String> seen = <String>{};
    for (final OutlineModule module in widget._outline.modules) {
      if (seen.add(module.languageCode)) {
        codes.add(module.languageCode);
      }
    }
    return codes;
  }

  String _classTypeLabel(String classType) {
    return switch (classType) {
      'flashcard' => 'Flashcards',
      'fillInBlank' => 'Fill in the blank',
      'pronunciation' => 'Pronunciation',
      _ => classType,
    };
  }

  String _moduleBadgeText(
    OutlineModule module,
    ModuleCompletion? completion,
    UserProgressModel model,
  ) {
    if (completion?.testPassed ?? false) {
      return 'Complete';
    }
    final bool anyClassComplete = module.lessons.any(
      (OutlineLesson lesson) => lesson.classes.any(
        (OutlineClass studyClass) => model.isClassComplete(studyClass.id),
      ),
    );
    if (anyClassComplete || completion?.testResult != null) {
      return 'In progress';
    }
    return 'Not started';
  }

  String _lessonBadgeText(
    OutlineLesson lesson,
    LessonCompletion? completion,
    UserProgressModel model,
  ) {
    if (completion?.isComplete ?? false) {
      return 'Complete';
    }
    final bool anyClassComplete = lesson.classes.any(
      (OutlineClass studyClass) => model.isClassComplete(studyClass.id),
    );
    return anyClassComplete ? 'In progress' : 'Not started';
  }

  Widget _buildSyncArea(BuildContext context, UserProgressModel model) {
    final int pending = model.getPendingSyncCount();
    final bool syncing = model.isSyncing();
    final Exception? syncError = model.getLastSyncError();
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Pending sync: $pending',
                  key: const Key('progress_pending_count'),
                ),
              ),
              if (syncing) ...<Widget>[
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    key: Key('progress_sync_spinner'),
                    strokeWidth: 2,
                  ),
                ),
                const SizedBox(width: 12),
              ],
              FilledButton(
                key: const Key('progress_sync_button'),
                onPressed:
                    (syncing || pending == 0) ? null : () => _dispatch('sync'),
                child: const Text('Sync now'),
              ),
            ],
          ),
          if (syncError != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              syncError is SyncNetworkException
                  ? 'No internet connection. Your progress is saved on this device and will sync when you reconnect.'
                  : 'Sync failed. Your progress is saved on this device.',
              key: const Key('progress_sync_error'),
              style: TextStyle(color: colorScheme.error),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildModuleSection(
    BuildContext context,
    OutlineModule module,
    ModuleCompletion? completion,
    UserProgressModel model,
  ) {
    final double percentComplete = completion?.percentComplete ?? 0.0;
    final TestResult? testResult = completion?.testResult;
    final String testText = testResult == null
        ? 'Test: not taken'
        : 'Test: best ${testResult.bestScore}, ${testResult.attempts} attempts';
    final PrerequisiteNotMetException? lock = model.getTestLock(module.testId);
    final String lockText = lock == null
        ? 'Test unlocked'
        : 'Test locked: complete ${lock.uncompletedItem}';

    final Map<String, LessonCompletion> lessonsById =
        <String, LessonCompletion>{
      for (final LessonCompletion lc
          in completion?.lessons ?? const <LessonCompletion>[])
        lc.lessonId: lc,
    };

    final ThemeData theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  module.title,
                  key: Key('progress_module_${module.id}_title'),
                  style: theme.textTheme.titleMedium,
                ),
              ),
              Text(
                '${percentComplete.toStringAsFixed(0)}%',
                key: Key('progress_module_${module.id}_percent'),
              ),
              const SizedBox(width: 8),
              Text(
                _moduleBadgeText(module, completion, model),
                key: Key('progress_module_${module.id}_badge'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: (percentComplete / 100).clamp(0.0, 1.0),
          ),
          const SizedBox(height: 4),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  testText,
                  key: Key('progress_module_${module.id}_test'),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  lockText,
                  key: Key('progress_module_${module.id}_test_lock'),
                  textAlign: TextAlign.end,
                ),
              ),
            ],
          ),
          for (int i = 0; i < module.lessons.length; i++)
            ..._buildLessonItems(
              module.lessons[i],
              i,
              lessonsById[module.lessons[i].id],
              model,
            ),
        ],
      ),
    );
  }

  List<Widget> _buildLessonItems(
    OutlineLesson lesson,
    int index,
    LessonCompletion? completion,
    UserProgressModel model,
  ) {
    return <Widget>[
      Padding(
        padding: const EdgeInsets.only(left: 12, top: 6),
        child: Row(
          children: <Widget>[
            Expanded(child: Text('Lesson ${index + 1}')),
            Text(
              _lessonBadgeText(lesson, completion, model),
              key: Key('progress_lesson_${lesson.id}_badge'),
            ),
          ],
        ),
      ),
      for (final OutlineClass studyClass in lesson.classes)
        Padding(
          padding: const EdgeInsets.only(left: 24, top: 4),
          child: Row(
            children: <Widget>[
              Expanded(child: Text(_classTypeLabel(studyClass.classType))),
              Text(
                model.isClassComplete(studyClass.id)
                    ? 'Complete'
                    : 'Not started',
                key: Key('progress_class_${studyClass.id}_badge'),
              ),
            ],
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final UserProgressModel model = widget.getModel();
    final UserProgress? progress = model.getUserProgress();

    if (progress == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Progress')),
        body: Column(
          children: <Widget>[
            const Expanded(
              child: Center(
                child: Text(
                  'No progress loaded yet.',
                  key: Key('progress_empty'),
                ),
              ),
            ),
            const Divider(height: 1),
            _buildSyncArea(context, model),
          ],
        ),
      );
    }

    final double overallPct = model.getOverallPercent();
    final List<String> languageCodes = _distinctLanguageCodes();
    final Map<String, ModuleCompletion> modulesById =
        <String, ModuleCompletion>{
      for (final ModuleCompletion mc in progress.moduleCompletions)
        mc.moduleId: mc,
    };

    return Scaffold(
      appBar: AppBar(title: const Text('My Progress')),
      body: Column(
        children: <Widget>[
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: LinearProgressIndicator(
                        key: const Key('progress_overall_bar'),
                        value: (overallPct / 100).clamp(0.0, 1.0),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Overall: ${overallPct.toStringAsFixed(0)}%',
                      key: const Key('progress_overall_percent'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                for (final String code in languageCodes)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text(
                      '${code.toUpperCase()}: ${model.getLanguagePercent(code).toStringAsFixed(0)}%',
                      key: Key('progress_language_$code'),
                    ),
                  ),
                for (final OutlineModule module in widget._outline.modules)
                  _buildModuleSection(
                    context,
                    module,
                    modulesById[module.id],
                    model,
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          _buildSyncArea(context, model),
        ],
      ),
    );
  }
}
