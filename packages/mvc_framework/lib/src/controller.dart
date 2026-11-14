import 'model.dart';
import 'view.dart';

/// Root interface for the Controller role in the MVC architecture.
abstract interface class Controller {
  /// Injects the model instance to be manipulated.
  void setModel(Model model);

  /// Retrieves the managed model instance.
  Model? getModel();

  /// Injects the view instance to be controlled.
  void setView(View view);

  /// Retrieves the managed view instance.
  View? getView();
}
