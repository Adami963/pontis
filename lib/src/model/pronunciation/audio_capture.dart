/// Microphone capture seam for pronunciation practice (rulings PR2, PR14e).
///
/// Platform- and engine-neutral: any recorder implementation is injected into
/// the speech evaluation model at the composition root (main.dart).
abstract interface class AudioCapture {
  /// Starts capturing microphone audio.
  ///
  /// Throws `AudioHardwareException` if the microphone is unavailable or
  /// permission is denied.
  Future<void> start();

  /// Stops capturing and returns the recorded audio payload.
  ///
  /// Throws `AudioHardwareException` if capture fails.
  Future<Object> stop();
}
