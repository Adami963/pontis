import 'model.dart';
import 'model_event.dart';
import 'model_listener.dart';

/// Abstract base implementation of [Model] providing observer
/// registration and event dispatch.
abstract class AbstractModel implements Model {
  /// Internal list of registered listeners.
  final List<ModelListener> _listeners = <ModelListener>[];

  /// Adds a [ModelListener] to receive state change events.
  void addModelListener(ModelListener listener) {
    if (!_listeners.contains(listener)) {
      _listeners.add(listener);
    }
  }

  /// Removes a [ModelListener] from the notification list.
  void removeModelListener(ModelListener listener) {
    _listeners.remove(listener);
  }

  /// Dispatches [event] to all registered listeners.
  /// Iterates over a copy of the list to prevent concurrent modification.
  @override
  void notifyChanged(ModelEvent event) {
    final List<ModelListener> targets = List<ModelListener>.from(_listeners);
    for (final ModelListener listener in targets) {
      listener.modelChanged(event);
    }
  }
}
