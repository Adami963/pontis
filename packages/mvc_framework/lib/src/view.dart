import 'controller.dart';
import 'model.dart';

/// Root interface for the View role in the MVC architecture.
abstract interface class View {
  /// Gets the controller associated with this view.
  Controller? getController();

  /// Sets the controller associated with this view.
  void setController(Controller controller);

  /// Gets the model observed by this view.
  Model? getModel();

  /// Sets the model observed by this view and registers as a listener.
  void setModel(Model model);
}
