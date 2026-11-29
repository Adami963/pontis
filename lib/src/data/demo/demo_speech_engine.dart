/// DEMO ONLY: scripted speech engine and microphone for the Linux demo (rulings PR7, PR7b, WR3). Not a real recognizer; never used by model or controller tests.
library;

import 'package:pontis/src/contract/domain_contract.dart';
import 'package:pontis/src/model/pronunciation/audio_capture.dart';
import 'package:pontis/src/model/pronunciation/speech_recognizer.dart';
import 'package:pontis/src/model/pronunciation/speech_transcriber.dart';

/// DEMO ONLY: scripted [SpeechRecognizer] and [SpeechTranscriber] that fails
/// each phrase on odd attempts and matches on even attempts (ruling PR7).
class DemoSpeechEngine implements SpeechRecognizer, SpeechTranscriber {
  /// Creates a [DemoSpeechEngine] reading the active phrase from [currentPhrase]
  /// and waiting [latency] in [transcribeAsync] when positive.
  DemoSpeechEngine({
    required String Function() currentPhrase,
    Duration latency = Duration.zero,
  })  : _currentPhrase = currentPhrase,
        _latency = latency;

  final String Function() _currentPhrase;
  final Duration _latency;
  final Map<String, int> _attempts = <String, int>{};

  @override
  String transcribe(Object audio) {
    final String phrase = _currentPhrase();
    final int n = (_attempts[phrase] ?? 0) + 1;
    _attempts[phrase] = n;
    return n.isOdd ? phrase.substring(0, phrase.length ~/ 2) : phrase;
  }

  @override
  Future<String> transcribeAsync(Object audio) async {
    if (_latency > Duration.zero) {
      await Future<void>.delayed(_latency);
    }
    return transcribe(audio);
  }
}

/// DEMO ONLY: scripted [AudioCapture] that optionally denies the first
/// [start] call for [denyFirstStartForPhrase] (ruling PR7b).
class DemoAudioCapture implements AudioCapture {
  /// Creates a [DemoAudioCapture] reading the active phrase from [currentPhrase].
  DemoAudioCapture({
    required String Function() currentPhrase,
    String? denyFirstStartForPhrase,
  })  : _currentPhrase = currentPhrase,
        _denyFirstStartForPhrase = denyFirstStartForPhrase;

  final String Function() _currentPhrase;
  final String? _denyFirstStartForPhrase;
  bool _denied = false;

  @override
  Future<void> start() async {
    if (!_denied &&
        _denyFirstStartForPhrase != null &&
        _currentPhrase() == _denyFirstStartForPhrase) {
      _denied = true;
      throw const AudioHardwareException(
        'Microphone permission denied (DEMO)',
      );
    }
  }

  @override
  Future<Object> stop() async => const _DemoAudio();
}

class _DemoAudio {
  const _DemoAudio();
}
