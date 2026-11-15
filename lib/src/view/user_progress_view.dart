import 'package:mvc_framework/mvc_framework.dart';

/// MVC View observing progress state changes and displaying progress dashboards.
class UserProgressView implements View, ModelListener {
  /// Controller associated with this view.
  Controller? _controller;

  /// Model observed by this view.
  Model? _model;

  /// Creates a [UserProgressView].
  UserProgressView();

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
