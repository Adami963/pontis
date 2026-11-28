import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/onboarding_controller.dart';
import 'package:pontis/src/model/onboarding/onboarding_flow.dart';
import 'package:pontis/src/model/onboarding/onboarding_model.dart';
import 'package:pontis/src/view/onboarding_view.dart';

class SpyOnboardingController extends OnboardingController {
  final List<String> actions = <String>[];

  @override
  void operation(String action, [dynamic parameter]) {
    actions.add(action);
    super.operation(action, parameter);
  }
}

Future<({OnboardingModel model, SpyOnboardingController controller})>
    _pumpView(WidgetTester tester) async {
  final OnboardingModel model = OnboardingModel(
    OnboardingFlow(),
    const UserPreferences(selectedLanguageCode: '', experienceLevel: ''),
  );
  final SpyOnboardingController controller = SpyOnboardingController()
    ..setModel(model);

  await tester.pumpWidget(
    MaterialApp(
      home: OnboardingView(controller: controller, model: model),
    ),
  );

  return (model: model, controller: controller);
}

bool _enabled(WidgetTester tester, String key) {
  return tester.widget<ButtonStyleButton>(find.byKey(Key(key))).onPressed !=
      null;
}

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pump();
}

void main() {
  testWidgets(
    'SRS-3.2.5.3-TLS-1: initial step shows Step 1 of 3, language tiles, and disabled Next and Back',
    (WidgetTester tester) async {
      await _pumpView(tester);

      expect(find.text('Step 1 of 3'), findsOneWidget);
      expect(find.text('Spanish'), findsOneWidget);
      expect(find.text('French'), findsOneWidget);
      expect(find.text('German'), findsOneWidget);
      expect(_enabled(tester, 'btn_next'), isFalse);
      expect(_enabled(tester, 'btn_back'), isFalse);
      expect(find.byKey(const Key('btn_finish')), findsNothing);
    },
  );

  testWidgets(
    'SRS-3.2.5.3-TLS-1: tapping Spanish dispatches selectLanguage, sets es preference, and enables Next',
    (WidgetTester tester) async {
      final harness = await _pumpView(tester);

      await _tap(tester, 'lang_es');

      expect(harness.controller.actions, <String>['selectLanguage']);
      expect(harness.model.getPreferences().selectedLanguageCode, 'es');
      expect(_enabled(tester, 'btn_next'), isTrue);
    },
  );

  testWidgets(
    'SRS-3.2.5.3-TLS-1: selecting language and tapping Next advances to Step 2 of 3 with experience options',
    (WidgetTester tester) async {
      await _pumpView(tester);

      await _tap(tester, 'lang_es');
      await _tap(tester, 'btn_next');

      expect(find.text('Step 2 of 3'), findsOneWidget);
      expect(find.byKey(const Key('exp_complete_beginner')), findsOneWidget);
      expect(find.byKey(const Key('exp_some_prior_exposure')), findsOneWidget);
      expect(_enabled(tester, 'btn_back'), isTrue);
    },
  );

  testWidgets(
    'SRS-3.2.5.3-TLS-2: Step 2 of 3 enables Next without experience selection and advances to Step 3 of 3',
    (WidgetTester tester) async {
      final harness = await _pumpView(tester);

      await _tap(tester, 'lang_es');
      await _tap(tester, 'btn_next');

      expect(_enabled(tester, 'btn_next'), isTrue);

      await _tap(tester, 'btn_next');

      expect(find.text('Step 3 of 3'), findsOneWidget);
      expect(harness.model.getPreferences().experienceLevel, '');
    },
  );

  testWidgets(
    'SRS-3.2.5.3-TLS-2: tapping Some Prior Exposure dispatches setExperience and updates preference',
    (WidgetTester tester) async {
      final harness = await _pumpView(tester);

      await _tap(tester, 'lang_es');
      await _tap(tester, 'btn_next');
      await _tap(tester, 'exp_some_prior_exposure');

      expect(harness.controller.actions.last, 'setExperience');
      expect(
        harness.model.getPreferences().experienceLevel,
        'some_prior_exposure',
      );
    },
  );

  testWidgets(
    'SRS-3.2.5.3-CSI-1: Step 3 of 3 shows curriculum introduction with Finish enabled and Next absent',
    (WidgetTester tester) async {
      await _pumpView(tester);

      await _tap(tester, 'lang_es');
      await _tap(tester, 'btn_next');
      await _tap(tester, 'btn_next');

      expect(
        find.byKey(const Key('onboarding_curriculum_intro')),
        findsOneWidget,
      );
      expect(find.text('Introduction module'), findsOneWidget);
      expect(find.text('Navigation module'), findsOneWidget);
      expect(find.text('Business module'), findsOneWidget);
      expect(
        find.text('Each module ends with a Module Test.'),
        findsOneWidget,
      );
      expect(_enabled(tester, 'btn_finish'), isTrue);
      expect(find.byKey(const Key('btn_next')), findsNothing);
    },
  );

  testWidgets(
    'SRS-3.2.5.2-SR-3: Back from Step 3 returns to Step 2 and Step 1 while preserving selected language',
    (WidgetTester tester) async {
      final harness = await _pumpView(tester);

      await _tap(tester, 'lang_es');
      await _tap(tester, 'btn_next');
      await _tap(tester, 'btn_next');

      await _tap(tester, 'btn_back');
      expect(find.text('Step 2 of 3'), findsOneWidget);

      await _tap(tester, 'btn_back');
      expect(find.text('Step 1 of 3'), findsOneWidget);
      expect(harness.model.getPreferences().selectedLanguageCode, 'es');
      expect(_enabled(tester, 'btn_next'), isTrue);
    },
  );

  testWidgets(
    'SRS-3.2.5.2-SR-3: Finish dispatches complete, marks model completed, and displays completion text',
    (WidgetTester tester) async {
      final harness = await _pumpView(tester);

      await _tap(tester, 'lang_es');
      await _tap(tester, 'btn_next');
      await _tap(tester, 'btn_next');
      await _tap(tester, 'btn_finish');

      expect(harness.controller.actions.last, 'complete');
      expect(harness.model.isCompleted(), isTrue);
      expect(find.byKey(const Key('onboarding_complete')), findsOneWidget);
      expect(find.byKey(const Key('onboarding_step')), findsNothing);
    },
  );
}
