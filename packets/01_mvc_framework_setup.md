# PACKET 01: MVC Framework Package Creation

### CRITICAL REQUIREMENTS ###
You are an expert Dart software engineer operating under Fedora Linux.
Strictly adhere to the policies in AGENTS.md.
Do NOT modify any files under lib/src/contract/.
Do NOT import package:flutter into packages/mvc_framework.
Do NOT touch any files outside packages/mvc_framework/.
Do NOT run git add or git commit.

Scope of this packet:
1. Create the internal pure-Dart package `packages/mvc_framework`.
2. Write the pubspec, analysis options, seven source files, and barrel export EXACTLY as given below. Copy the code verbatim: do not rename, add, or remove any member, and do not reword any comment.
3. Verify with `dart analyze`.
### CRITICAL REQUIREMENTS ###

## Step 1: Directory Setup
```bash
mkdir -p packages/mvc_framework/lib/src
```

## Step 2: Package Configuration
Create `packages/mvc_framework/pubspec.yaml`:
```yaml
name: mvc_framework
description: "Classical MVC framework for Dart models and controllers"
version: 1.0.0
environment:
  sdk: ">=3.3.0 <4.0.0"

dev_dependencies:
  lints: ^6.1.0
  test: ^1.24.0
```

Create `packages/mvc_framework/analysis_options.yaml`:
```yaml
include: package:lints/recommended.yaml

linter:
  rules:
    - public_member_api_docs
```

## Step 3: Source Files
Create each file under `packages/mvc_framework/lib/src/` with exactly this content.

`model_event.dart`:
```dart
/// Represents a state-change notification dispatched by an [AbstractModel]
/// to registered [ModelListener] instances.
class ModelEvent {
  /// The model instance that generated this event.
  final Object source;

  /// A descriptive message or action tag identifying the change.
  final String message;

  /// Optional numeric or object payload (analogous to the course amount field).
  final dynamic payload;

  /// Creates an immutable [ModelEvent].
  const ModelEvent({
    required this.source,
    this.message = '',
    this.payload,
  });

  @override
  String toString() => 'ModelEvent(source: $source, message: $message, payload: $payload)';
}
```

`model_listener.dart`:
```dart
import 'model_event.dart';

/// Interface implemented by any component (typically a View or presenter)
/// that observes state changes in a [Model].
abstract interface class ModelListener {
  /// Invoked when the observed [Model] mutates its internal state.
  void modelChanged(ModelEvent event);
}
```

`model.dart`:
```dart
import 'model_event.dart';

/// Root interface for the Model role in the MVC architecture.
abstract interface class Model {
  /// Dispatches [event] to all registered listeners.
  void notifyChanged(ModelEvent event);
}
```

`view.dart`:
```dart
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
```

`controller.dart`:
```dart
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
```

`abstract_model.dart`:
```dart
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
```

`abstract_controller.dart`:
```dart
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
```

Create the barrel export `packages/mvc_framework/lib/mvc_framework.dart`:
```dart
export 'src/abstract_controller.dart';
export 'src/abstract_model.dart';
export 'src/controller.dart';
export 'src/model.dart';
export 'src/model_event.dart';
export 'src/model_listener.dart';
export 'src/view.dart';
```

## Step 4: Verification
Execute:
```bash
cd packages/mvc_framework && dart pub get && dart analyze
```
Confirm that analysis reports zero errors and zero warnings. If it reports any diagnostics (including info-level), list them verbatim in your final message. Do NOT edit the files from Step 3 to silence them; report them and stop.

### CRITICAL REQUIREMENTS ###
Do NOT touch any files outside packages/mvc_framework/.
Do NOT run git add or git commit.
Pause execution and wait for human review.
### CRITICAL REQUIREMENTS ###
