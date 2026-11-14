import 'model_event.dart';

/// Root interface for the Model role in the MVC architecture.
abstract interface class Model {
  /// Dispatches [event] to all registered listeners.
  void notifyChanged(ModelEvent event);
}
