/// Recording lifecycle of a speech evaluation session (ruling PR9).
enum SpeechSessionStatus {
  /// No recording or evaluation in progress.
  idle,

  /// Microphone capture is active.
  recording,

  /// Capture stopped; transcription and scoring in progress.
  evaluating,
}

/// Engine-neutral failure kinds for fallback handling
/// (SRS-3.2.3.3-PMFF-1/2; rulings PR9, PR14h).
enum SpeechFailure {
  /// Microphone unavailable or permission denied (`AudioHardwareException`).
  microphone,

  /// Speech model failed to initialize (`ModelInitializationException`).
  recognizer,
}
