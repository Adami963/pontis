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
