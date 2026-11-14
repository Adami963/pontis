import 'package:flutter_test/flutter_test.dart';
import 'package:mvc_framework/mvc_framework.dart';

class _TestModel extends AbstractModel {}

class _RecordingListener implements ModelListener {
  final List<ModelEvent> received = <ModelEvent>[];

  @override
  void modelChanged(ModelEvent event) => received.add(event);
}

class _SelfRemovingListener implements ModelListener {
  _SelfRemovingListener(this.model);

  final AbstractModel model;
  int calls = 0;

  @override
  void modelChanged(ModelEvent event) {
    calls++;
    model.removeModelListener(this);
  }
}

void main() {
  group('MVC-FW-01: AbstractModel observer dispatch', () {
    late _TestModel model;

    setUp(() {
      model = _TestModel();
    });

    test('MVC-FW-01a: registered listener receives the dispatched event', () {
      final listener = _RecordingListener();
      model.addModelListener(listener);

      final event = ModelEvent(source: model, message: 'changed', payload: 42);
      model.notifyChanged(event);

      expect(listener.received, hasLength(1));
      expect(listener.received.single, same(event));
    });

    test('MVC-FW-01b: registering the same listener twice notifies it once', () {
      final listener = _RecordingListener();
      model.addModelListener(listener);
      model.addModelListener(listener);

      model.notifyChanged(ModelEvent(source: model));

      expect(listener.received, hasLength(1));
    });

    test('MVC-FW-01c: removed listener no longer receives events', () {
      final listener = _RecordingListener();
      model.addModelListener(listener);
      model.removeModelListener(listener);

      model.notifyChanged(ModelEvent(source: model));

      expect(listener.received, isEmpty);
    });

    test('MVC-FW-01d: a listener may remove itself during dispatch', () {
      final selfRemoving = _SelfRemovingListener(model);
      final other = _RecordingListener();
      model.addModelListener(selfRemoving);
      model.addModelListener(other);

      expect(() => model.notifyChanged(ModelEvent(source: model)), returnsNormally);
      model.notifyChanged(ModelEvent(source: model));

      expect(selfRemoving.calls, 1);
      expect(other.received, hasLength(2));
    });
  });
}
