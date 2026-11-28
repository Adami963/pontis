import 'package:flutter_test/flutter_test.dart';
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/onboarding/onboarding_flow.dart';
import 'package:pontis/src/model/onboarding/onboarding_model.dart';

class RecordingListener implements ModelListener {
  final List<ModelEvent> events = <ModelEvent>[];

  @override
  void modelChanged(ModelEvent event) => events.add(event);
}

const UserPreferences emptyPrefs = UserPreferences(
  selectedLanguageCode: '',
  experienceLevel: '',
);

void main() {
  late OnboardingFlow flow;
  late OnboardingModel model;
  late RecordingListener listener;

  setUp(() {
    flow = OnboardingFlow();
    model = OnboardingModel(flow, emptyPrefs);
    listener = RecordingListener();
    model.addModelListener(listener);
  });

  void toFinalStep() {
    model.selectLanguage('es');
    model.nextStep();
    model.nextStep();
    listener.events.clear();
  }

  test(
    'CONTRACT-OnboardingInitialState: starts at step 0, not completed, with empty preferences',
    () {
      expect(model.getCurrentStep(), equals(0));
      expect(model.isCompleted(), isFalse);
      expect(model.getPreferences().selectedLanguageCode, equals(''));
      expect(model.getPreferences().experienceLevel, equals(''));
    },
  );

  test(
    'CONTRACT-SupportedLanguages: default supported language codes are es, fr, de',
    () {
      expect(
        model.getSupportedLanguageCodes(),
        equals(<String>{'es', 'fr', 'de'}),
      );
    },
  );

  test(
    'CONTRACT-SupportedLanguages: constructor copies the supported language codes set',
    () {
      final Set<String> input = <String>{'es', 'it'};
      final OnboardingModel m = OnboardingModel(
        OnboardingFlow(),
        emptyPrefs,
        supportedLanguageCodes: input,
      );
      input.add('pt');

      expect(m.getSupportedLanguageCodes(), equals(<String>{'es', 'it'}));
    },
  );

  test(
    'CONTRACT-SupportedLanguages: getSupportedLanguageCodes returns an unmodifiable set',
    () {
      final Set<String> codes = model.getSupportedLanguageCodes();

      expect(
        () => codes.add('pt'),
        throwsA(allOf(isA<UnsupportedError>(), isNot(isA<UnimplementedError>()))),
      );
      expect(
        model.getSupportedLanguageCodes(),
        equals(<String>{'es', 'fr', 'de'}),
      );
    },
  );

  test(
    'SRS-3.2.5.3-TLS-1: selectLanguage accepts supported code, preserves experienceLevel, and notifies',
    () {
      model.selectLanguage('es');

      expect(model.getPreferences().selectedLanguageCode, equals('es'));
      expect(model.getPreferences().experienceLevel, equals(''));
      expect(listener.events, hasLength(1));
      expect(listener.events.single.message, equals('selectLanguage'));
      expect(listener.events.single.source, same(model));
    },
  );

  test(
    'SRS-3.2.5.3-TLS-1: selectLanguage rejects unsupported code with ArgumentError and sends no event',
    () {
      expect(() => model.selectLanguage('it'), throwsA(isA<ArgumentError>()));
      expect(model.getPreferences().selectedLanguageCode, equals(''));
      expect(listener.events, isEmpty);
    },
  );

  test(
    'CONTRACT-LanguageCodeExact: selectLanguage rejects uppercase code ES with ArgumentError',
    () {
      expect(() => model.selectLanguage('ES'), throwsA(isA<ArgumentError>()));
      expect(model.getPreferences().selectedLanguageCode, equals(''));
      expect(listener.events, isEmpty);
    },
  );

  test(
    'CONTRACT-LanguageCodeExact: selectLanguage rejects padded code " es" with ArgumentError',
    () {
      expect(() => model.selectLanguage(' es'), throwsA(isA<ArgumentError>()));
      expect(model.getPreferences().selectedLanguageCode, equals(''));
      expect(listener.events, isEmpty);
    },
  );

  test(
    'CONTRACT-LanguageCodeExact: selectLanguage rejects empty code with ArgumentError',
    () {
      expect(() => model.selectLanguage(''), throwsA(isA<ArgumentError>()));
      expect(model.getPreferences().selectedLanguageCode, equals(''));
      expect(listener.events, isEmpty);
    },
  );

  test(
    'SRS-3.2.5.3-TLS-1: nextStep at step 0 without selected language throws StateError and sends no event',
    () {
      expect(() => model.nextStep(), throwsA(isA<StateError>()));
      expect(model.getCurrentStep(), equals(0));
      expect(listener.events, isEmpty);
    },
  );

  test(
    'SRS-3.2.5.2-SR-3: nextStep advances from step 0 to step 1 after language selection and notifies',
    () {
      model.selectLanguage('fr');
      listener.events.clear();

      model.nextStep();

      expect(model.getCurrentStep(), equals(1));
      expect(listener.events, hasLength(1));
      expect(listener.events.single.message, equals('nextStep'));
      expect(listener.events.single.source, same(model));
    },
  );

  test(
    'SRS-3.2.5.3-TLS-2: setExperienceLevel accepts complete_beginner, preserves language, and notifies',
    () {
      model.selectLanguage('fr');
      model.nextStep();
      listener.events.clear();

      model.setExperienceLevel('complete_beginner');

      expect(
        model.getPreferences().experienceLevel,
        equals('complete_beginner'),
      );
      expect(model.getPreferences().selectedLanguageCode, equals('fr'));
      expect(listener.events, hasLength(1));
      expect(listener.events.single.message, equals('setExperienceLevel'));
      expect(listener.events.single.source, same(model));
    },
  );

  test(
    'SRS-3.2.5.3-TLS-2: setExperienceLevel accepts some_prior_exposure and notifies',
    () {
      model.setExperienceLevel('some_prior_exposure');

      expect(
        model.getPreferences().experienceLevel,
        equals('some_prior_exposure'),
      );
      expect(listener.events, hasLength(1));
      expect(listener.events.single.message, equals('setExperienceLevel'));
    },
  );

  test(
    'SRS-3.2.5.3-TLS-2: setExperienceLevel rejects invalid level expert with ArgumentError',
    () {
      expect(
        () => model.setExperienceLevel('expert'),
        throwsA(isA<ArgumentError>()),
      );
      expect(model.getPreferences().experienceLevel, equals(''));
      expect(listener.events, isEmpty);
    },
  );

  test(
    'SRS-3.2.5.3-TLS-2: setExperienceLevel rejects empty level with ArgumentError',
    () {
      expect(
        () => model.setExperienceLevel(''),
        throwsA(isA<ArgumentError>()),
      );
      expect(model.getPreferences().experienceLevel, equals(''));
      expect(listener.events, isEmpty);
    },
  );

  test(
    'CONTRACT-SurveyOptional: skipping experience survey at step 1 leaves experienceLevel empty',
    () {
      model.selectLanguage('es');
      model.nextStep();
      model.nextStep();

      expect(model.getCurrentStep(), equals(2));
      expect(model.getPreferences().experienceLevel, equals(''));
    },
  );

  test(
    'SRS-3.2.5.3-CSI-1: completeOnboarding at step 2 with language marks completed and notifies',
    () {
      toFinalStep();

      model.completeOnboarding();

      expect(model.isCompleted(), isTrue);
      expect(model.getCurrentStep(), equals(2));
      expect(model.getPreferences().selectedLanguageCode, equals('es'));
      expect(listener.events, hasLength(1));
      expect(listener.events.single.message, equals('completeOnboarding'));
      expect(listener.events.single.source, same(model));
    },
  );

  test(
    'CONTRACT-StepBounds: nextStep at step 2 is a no-op with no event',
    () {
      toFinalStep();

      model.nextStep();

      expect(model.getCurrentStep(), equals(2));
      expect(listener.events, isEmpty);
    },
  );

  test(
    'CONTRACT-StepBounds: previousStep at step 0 is a no-op with no event',
    () {
      model.previousStep();

      expect(model.getCurrentStep(), equals(0));
      expect(listener.events, isEmpty);
    },
  );

  test(
    'CONTRACT-StepBounds: previousStep decrements from step 2 to 1 to 0 and notifies each step',
    () {
      toFinalStep();

      model.previousStep();
      expect(model.getCurrentStep(), equals(1));
      expect(listener.events, hasLength(1));
      expect(listener.events.single.message, equals('previousStep'));

      model.previousStep();
      expect(model.getCurrentStep(), equals(0));
      expect(listener.events, hasLength(2));
      expect(listener.events[1].message, equals('previousStep'));
    },
  );

  test(
    'CONTRACT-CompleteRequiresFinalStep: completeOnboarding at step 0 throws StateError and sends no event',
    () {
      model.selectLanguage('es');
      listener.events.clear();

      expect(() => model.completeOnboarding(), throwsA(isA<StateError>()));
      expect(model.isCompleted(), isFalse);
      expect(listener.events, isEmpty);
    },
  );

  test(
    'CONTRACT-CompleteRequiresFinalStep: completeOnboarding at step 1 throws StateError and sends no event',
    () {
      model.selectLanguage('es');
      model.nextStep();
      listener.events.clear();

      expect(() => model.completeOnboarding(), throwsA(isA<StateError>()));
      expect(model.isCompleted(), isFalse);
      expect(listener.events, isEmpty);
    },
  );

  test(
    'CONTRACT-CompleteRequiresLanguage: completeOnboarding at step 2 with empty language throws StateError',
    () {
      final OnboardingModel m = OnboardingModel(
        OnboardingFlow(currentStep: 2),
        emptyPrefs,
      );

      expect(() => m.completeOnboarding(), throwsA(isA<StateError>()));
      expect(m.isCompleted(), isFalse);
    },
  );

  test(
    'CONTRACT-AfterCompletion: calling completeOnboarding again after completion is a no-op with no event',
    () {
      toFinalStep();
      model.completeOnboarding();
      listener.events.clear();

      model.completeOnboarding();

      expect(model.isCompleted(), isTrue);
      expect(listener.events, isEmpty);
    },
  );

  test(
    'CONTRACT-AfterCompletion: all mutators after completion are no-ops with no events and unchanged state',
    () {
      toFinalStep();
      model.completeOnboarding();
      listener.events.clear();

      model.nextStep();
      model.previousStep();
      model.selectLanguage('de');
      model.setExperienceLevel('some_prior_exposure');

      expect(listener.events, isEmpty);
      expect(model.getCurrentStep(), equals(2));
      expect(model.getPreferences().selectedLanguageCode, equals('es'));
      expect(model.getPreferences().experienceLevel, equals(''));
    },
  );

  test(
    'CONTRACT-RepeatSelection: re-selecting the same language code notifies on each call',
    () {
      model.selectLanguage('es');
      model.selectLanguage('es');

      expect(model.getPreferences().selectedLanguageCode, equals('es'));
      expect(listener.events, hasLength(2));
    },
  );

  test(
    'CONTRACT-AnyStepPreferences: selectLanguage is allowed at step 2 before completion',
    () {
      toFinalStep();

      model.selectLanguage('de');

      expect(model.getPreferences().selectedLanguageCode, equals('de'));
      expect(model.getCurrentStep(), equals(2));
      expect(listener.events, hasLength(1));
    },
  );

  test(
    'CONTRACT-AnyStepPreferences: setExperienceLevel is allowed at step 0 before completion',
    () {
      model.setExperienceLevel('complete_beginner');

      expect(
        model.getPreferences().experienceLevel,
        equals('complete_beginner'),
      );
      expect(model.getCurrentStep(), equals(0));
      expect(listener.events, hasLength(1));
    },
  );

  test(
    'CONTRACT-FlowDelegation: injected OnboardingFlow reflects step 2 and completion',
    () {
      toFinalStep();
      model.completeOnboarding();

      expect(flow.currentStep, equals(2));
      expect(flow.isCompleted, isTrue);
    },
  );

  test(
    'CONTRACT-FlowDelegation: injected OnboardingFlow currentStep tracks nextStep and previousStep',
    () {
      model.selectLanguage('es');
      model.nextStep();
      expect(flow.currentStep, equals(1));

      model.previousStep();
      expect(flow.currentStep, equals(0));
    },
  );
}
