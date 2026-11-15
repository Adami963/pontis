import 'package:mvc_framework/mvc_framework.dart';

/// MVC View observing onboarding flow progress and presenting setup screens.
class OnboardingView implements View, ModelListener {
  /// Controller associated with this view.
  Controller? _controller;

  /// Model observed by this view.
  Model? _model;

  /// Creates an [OnboardingView].
  OnboardingView();

  @override
  Controller? getController() => _controller;

  @override
  void setController(Controller controller) {
    _controller = controller;
  }

  @override
  Model? getModel() => _model;

  @override
  void setModel(Model model) {
    _model = model;
  }

  @override
  void modelChanged(ModelEvent event) {
    throw UnimplementedError('Pending implementation.');
  }
}
