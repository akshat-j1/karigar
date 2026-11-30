import '../../../core/repositories/voice_service.dart';

class FallbackTextToSpeech implements TextToSpeechService {
  FallbackTextToSpeech({required this.device, this.primary});

  final TextToSpeechService device;
  final TextToSpeechService? primary;
  TextToSpeechService? _active;
  int _generation = 0;

  @override
  bool get isAvailable => device.isAvailable || primary != null;

  @override
  Future<void> speak(
    String text, {
    required String languageCode,
    bool fromUserGesture = false,
    void Function(String)? onProgress,
  }) async {
    final generation = ++_generation;
    void report(String message) {
      if (generation == _generation) onProgress?.call(message);
    }

    final previous = _active;
    if (previous != null) await previous.stop();
    if (generation != _generation) return;
    try {
      final provider = primary;
      if (!fromUserGesture && provider != null) {
        _active = provider;
        try {
          await provider.speak(
            text,
            languageCode: languageCode,
            onProgress: report,
          );
          return;
        } catch (error) {
          if (generation != _generation) return;
          report('Cloud TTS error: $error');
        }
      }
      _active = device;
      // A manual retry reaches the browser's speak() directly from the tap.
      await device.speak(text, languageCode: languageCode, onProgress: report);
    } finally {
      if (generation == _generation) _active = null;
    }
  }

  @override
  Future<void> stop() async {
    ++_generation;
    final active = _active;
    _active = null;
    await active?.stop();
  }
}
