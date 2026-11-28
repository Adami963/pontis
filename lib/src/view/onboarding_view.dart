import 'package:flutter/material.dart' hide View;
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/onboarding_controller.dart';
import 'package:pontis/src/model/onboarding/onboarding_model.dart';

/// MVC View for SRS 3.2.5 post-signup onboarding (TLS-1, TLS-2, CSI-1);
/// [State] is the [ModelListener]; all input via [OnboardingController.operation].
///
/// The controller and model are injected through the constructor because
/// Flutter widgets are immutable; [setController] and [setModel] therefore
/// throw.
class OnboardingView extends StatefulWidget implements View {
  final OnboardingController _controller;
  final OnboardingModel _model;

  /// Creates an [OnboardingView] bound to [controller] and [model].
  const OnboardingView({
    super.key,
    required OnboardingController controller,
    required OnboardingModel model,
  })  : _controller = controller,
        _model = model;

  @override
  OnboardingController getController() => _controller;

  @override
  void setController(Controller controller) {
    throw UnsupportedError(
      'OnboardingView: the controller is injected via the constructor.',
    );
  }

  @override
  OnboardingModel getModel() => _model;

  @override
  void setModel(Model model) {
    throw UnsupportedError(
      'OnboardingView: the model is injected via the constructor.',
    );
  }

  @override
  State<OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends State<OnboardingView>
    implements ModelListener {
  static const int _stepCount = 3;

  // Provisional display names (open issue #14); unknown codes render verbatim.
  static const Map<String, String> _languageNames = <String, String>{
    'es': 'Spanish',
    'fr': 'French',
    'de': 'German',
  };

  static const List<({String value, String label})> _experienceOptions =
      <({String value, String label})>[
    (value: 'complete_beginner', label: 'Complete Beginner'),
    (value: 'some_prior_exposure', label: 'Some Prior Exposure'),
  ];

  @override
  void initState() {
    super.initState();
    widget.getModel().addModelListener(this);
  }

  @override
  void didUpdateWidget(covariant OnboardingView oldWidget) {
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

  List<Widget> _buildLanguageStep(
    ThemeData theme,
    List<String> codes,
    String selectedCode,
  ) {
    return <Widget>[
      Text(
        'Choose your target language',
        style: theme.textTheme.headlineSmall,
      ),
      const SizedBox(height: 12),
      for (final String code in codes)
        ListTile(
          key: Key('lang_$code'),
          leading: Icon(
            code == selectedCode
                ? Icons.radio_button_checked
                : Icons.radio_button_unchecked,
          ),
          title: Text(_languageNames[code] ?? code),
          selected: code == selectedCode,
          onTap: () => _dispatch('selectLanguage', code),
        ),
    ];
  }

  List<Widget> _buildExperienceStep(ThemeData theme, String selectedLevel) {
    return <Widget>[
      Text(
        'How much experience do you have?',
        style: theme.textTheme.headlineSmall,
      ),
      const SizedBox(height: 4),
      const Text('(optional)'),
      const SizedBox(height: 12),
      for (final ({String value, String label}) option in _experienceOptions)
        ListTile(
          key: Key('exp_${option.value}'),
          leading: Icon(
            option.value == selectedLevel
                ? Icons.radio_button_checked
                : Icons.radio_button_unchecked,
          ),
          title: Text(option.label),
          selected: option.value == selectedLevel,
          onTap: () => _dispatch('setExperience', option.value),
        ),
    ];
  }

  List<Widget> _buildCurriculumStep(ThemeData theme) {
    return <Widget>[
      Text(
        'How your crash course works',
        style: theme.textTheme.headlineSmall,
      ),
      const SizedBox(height: 12),
      const Column(
        key: Key('onboarding_curriculum_intro'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Introduction module'),
          SizedBox(height: 8),
          Text('Navigation module'),
          SizedBox(height: 8),
          Text('Business module'),
          SizedBox(height: 8),
          Text('Each module ends with a Module Test.'),
        ],
      ),
    ];
  }

  Widget _buildNavigationRow(int step, bool hasLanguage) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        TextButton(
          key: const Key('btn_back'),
          onPressed: step > 0 ? () => _dispatch('back') : null,
          child: const Text('Back'),
        ),
        if (step < 2)
          ElevatedButton(
            key: const Key('btn_next'),
            onPressed:
                (step != 0 || hasLanguage) ? () => _dispatch('next') : null,
            child: const Text('Next'),
          ),
        if (step == 2)
          ElevatedButton(
            key: const Key('btn_finish'),
            onPressed: hasLanguage ? () => _dispatch('complete') : null,
            child: const Text('Finish'),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final OnboardingModel model = widget.getModel();
    final int step = model.getCurrentStep();
    final UserPreferences prefs = model.getPreferences();
    final bool hasLanguage = prefs.selectedLanguageCode.isNotEmpty;
    final List<String> codes = model.getSupportedLanguageCodes().toList()
      ..sort();
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Welcome to Pontis')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: model.isCompleted()
                  ? const <Widget>[
                      Text(
                        'Onboarding complete',
                        key: Key('onboarding_complete'),
                      ),
                    ]
                  : <Widget>[
                      Text(
                        'Step ${step + 1} of $_stepCount',
                        key: const Key('onboarding_step'),
                        style: theme.textTheme.labelLarge,
                      ),
                      const SizedBox(height: 16),
                      if (step == 0)
                        ..._buildLanguageStep(
                          theme,
                          codes,
                          prefs.selectedLanguageCode,
                        )
                      else if (step == 1)
                        ..._buildExperienceStep(theme, prefs.experienceLevel)
                      else
                        ..._buildCurriculumStep(theme),
                      const SizedBox(height: 24),
                      _buildNavigationRow(step, hasLanguage),
                    ],
            ),
          ),
        ),
      ),
    );
  }
}
