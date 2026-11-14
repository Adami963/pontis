import 'model_event.dart';

/// Interface implemented by any component (typically a View or presenter)
/// that observes state changes in a [Model].
abstract interface class ModelListener {
  /// Invoked when the observed [Model] mutates its internal state.
  void modelChanged(ModelEvent event);
}
