import 'package:mvc_framework/mvc_framework.dart';
import 'package:pontis/src/model/onboarding/onboarding_model.dart';

/// MVC Controller processing user interactions in the onboarding flow.
///
/// Actions: 'next', 'back', 'selectLanguage' (payload `String` code),
/// 'setExperience' (payload `String` level), 'complete'. Allowed codes and
/// levels are validated by the model (rulings O2, O3); model exceptions
/// propagate unchanged.
class OnboardingController extends AbstractController {
  /// Creates an [OnboardingController].
  OnboardingController();

  @override
  void operation(String action, [dynamic parameter]) {
    final model = getModel();
    if (model is! OnboardingModel) {
      throw StateError(
          'OnboardingController: an OnboardingModel must be injected before operation("$action").');
    }

    switch (action) {
      case 'next':
        model.nextStep();
      case 'back':
        model.previousStep();
      case 'selectLanguage':
        model.selectLanguage(_nonBlankString(action, parameter));
      case 'setExperience':
        model.setExperienceLevel(_nonBlankString(action, parameter));
      case 'complete':
        model.completeOnboarding();
      default:
        throw UnsupportedError(
            'OnboardingController: unknown action "$action".');
    }
  }

  /// Returns [parameter] if it is a non-blank String; otherwise throws
  /// [ArgumentError] naming [action].
  static String _nonBlankString(String action, Object? parameter) {
    if (parameter is! String || parameter.trim().isEmpty) {
      throw ArgumentError.value(parameter, 'parameter',
          'Action "$action" requires a non-blank String.');
    }
    return parameter;
  }
}
