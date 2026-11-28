import 'package:flutter_test/flutter_test.dart';
import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/controller/onboarding_controller.dart';
import 'package:pontis/src/model/onboarding/onboarding_flow.dart';
import 'package:pontis/src/model/onboarding/onboarding_model.dart';

void main() {
  late RecordingOnboardingModel model;
  late OnboardingController controller;

  setUp(() {
    model = RecordingOnboardingModel();
    controller = OnboardingController()..setModel(model);
  });

  group('REQ-CTRL-ONB-01', () {
    test("REQ-CTRL-ONB-01: action 'next' calls model.nextStep() once", () {
      controller.operation('next');

      expect(model.calls, hasLength(1));
      expect(model.calls.single.name, equals('nextStep'));
      expect(model.calls.single.args, isEmpty);
    });
  });

  group('REQ-CTRL-ONB-02', () {
    test("REQ-CTRL-ONB-02: action 'back' calls model.previousStep() once", () {
      controller.operation('back');

      expect(model.calls, hasLength(1));
      expect(model.calls.single.name, equals('previousStep'));
      expect(model.calls.single.args, isEmpty);
    });
  });

  group('REQ-CTRL-ONB-03', () {
    test(
        "REQ-CTRL-ONB-03: action 'selectLanguage' with String 'es' calls model.selectLanguage('es') once",
        () {
      controller.operation('selectLanguage', 'es');

      expect(model.calls, hasLength(1));
      expect(model.calls.single.name, equals('selectLanguage'));
      expect(model.calls.single.args, equals(<Object?>['es']));
    });
  });

  group('REQ-CTRL-ONB-04', () {
    final List<(String, Object?)> invalidLanguagePayloads = <(String, Object?)>[
      ('null', null),
      ('int 42', 42),
      ("empty String ''", ''),
      ("blank String '   '", '   '),
      (
        "Language(name: 'Spanish', code: 'es')",
        const Language(name: 'Spanish', code: 'es'),
      ),
    ];

    for (final (String label, Object? payload) in invalidLanguagePayloads) {
      test(
          "REQ-CTRL-ONB-04: action 'selectLanguage' with $label throws ArgumentError and makes zero model calls",
          () {
        expect(
          () => controller.operation('selectLanguage', payload),
          throwsA(isA<ArgumentError>()),
        );
        expect(model.calls, isEmpty);
      });
    }
  });

  group('REQ-CTRL-ONB-05', () {
    for (final String level in <String>[
      'complete_beginner',
      'some_prior_exposure',
    ]) {
      test(
          "REQ-CTRL-ONB-05: action 'setExperience' with '$level' calls model.setExperienceLevel('$level') once",
          () {
        controller.operation('setExperience', level);

        expect(model.calls, hasLength(1));
        expect(model.calls.single.name, equals('setExperienceLevel'));
        expect(model.calls.single.args, equals(<Object?>[level]));
      });
    }
  });

  group('REQ-CTRL-ONB-06', () {
    final List<(String, Object?)> invalidExperiencePayloads =
        <(String, Object?)>[
      ('null', null),
      ('bool true', true),
      ("empty String ''", ''),
      ("blank String '   '", '   '),
    ];

    for (final (String label, Object? payload) in invalidExperiencePayloads) {
      test(
          "REQ-CTRL-ONB-06: action 'setExperience' with $label throws ArgumentError and makes zero model calls",
          () {
        expect(
          () => controller.operation('setExperience', payload),
          throwsA(isA<ArgumentError>()),
        );
        expect(model.calls, isEmpty);
      });
    }
  });

  group('REQ-CTRL-ONB-07', () {
    test(
        "REQ-CTRL-ONB-07: action 'complete' calls model.completeOnboarding() once",
        () {
      controller.operation('complete');

      expect(model.calls, hasLength(1));
      expect(model.calls.single.name, equals('completeOnboarding'));
      expect(model.calls.single.args, isEmpty);
    });
  });

  group('REQ-CTRL-ONB-08', () {
    test(
        'REQ-CTRL-ONB-08: exception thrown by model propagates unchanged out of operation',
        () {
      final StateError error = StateError('no language selected');
      model.throwOnNextStep = error;

      expect(
        () => controller.operation('next'),
        throwsA(same(error)),
      );
      expect(model.calls, hasLength(1));
      expect(model.calls.single.name, equals('nextStep'));
    });
  });

  group('REQ-CTRL-ONB-09', () {
    for (final String action in <String>['setTargetLanguage', '']) {
      test(
          "REQ-CTRL-ONB-09: unknown action '$action' throws UnsupportedError (not UnimplementedError) with zero model calls",
          () {
        expect(
          () => controller.operation(action),
          throwsA(
            allOf(
              isA<UnsupportedError>(),
              isNot(isA<UnimplementedError>()),
            ),
          ),
        );
        expect(model.calls, isEmpty);
      });
    }
  });

  group('REQ-CTRL-ONB-10', () {
    test(
        "REQ-CTRL-ONB-10: operation('next') with no model injected throws StateError",
        () {
      final OnboardingController unattached = OnboardingController();

      expect(
        () => unattached.operation('next'),
        throwsA(isA<StateError>()),
      );
    });

    test(
        "REQ-CTRL-ONB-10: operation('next') with non-OnboardingModel throws StateError",
        () {
      final OnboardingController mismatched = OnboardingController()
        ..setModel(_OtherModel());

      expect(
        () => mismatched.operation('next'),
        throwsA(isA<StateError>()),
      );
    });
  });
}

/// Records mutator calls without calling super. These override signatures
/// are frozen with this file and must never change.
class RecordingOnboardingModel extends OnboardingModel {
  RecordingOnboardingModel()
      : super(
          OnboardingFlow(),
          const UserPreferences(selectedLanguageCode: '', experienceLevel: ''),
        );

  final List<({String name, List<Object?> args})> calls = [];

  /// When non-null, nextStep() records the call and then throws this object.
  Object? throwOnNextStep;

  @override
  void nextStep() {
    calls.add((name: 'nextStep', args: []));
    final error = throwOnNextStep;
    if (error != null) throw error;
  }

  @override
  void previousStep() => calls.add((name: 'previousStep', args: []));

  @override
  void selectLanguage(String code) =>
      calls.add((name: 'selectLanguage', args: [code]));

  @override
  void setExperienceLevel(String level) =>
      calls.add((name: 'setExperienceLevel', args: [level]));

  @override
  void completeOnboarding() =>
      calls.add((name: 'completeOnboarding', args: []));
}

class _OtherModel extends AbstractModel {}
