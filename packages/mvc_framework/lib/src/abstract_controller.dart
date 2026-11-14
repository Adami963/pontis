import 'controller.dart';
import 'model.dart';
import 'view.dart';

/// Abstract base implementation of [Controller] managing model/view references
/// and providing standard command dispatching.
abstract class AbstractController implements Controller {
  Model? _model;
  View? _view;

  @override
  void setModel(Model model) {
    _model = model;
  }

  @override
  Model? getModel() => _model;

  @override
  void setView(View view) {
    _view = view;
  }

  @override
  View? getView() => _view;

  /// Central operation dispatcher (matching the course requirement).
  /// Maps action strings (from buttons/inputs) to model updates.
  void operation(String action, [dynamic parameter]);
}
