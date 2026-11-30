import '../../../core/repositories/repositories.dart';

/// Used by stores constructed without a playback adapter.
class NoopTextToSpeechService implements TextToSpeechService {
  const NoopTextToSpeechService();

  @override
  bool get isAvailable => false;

  @override
  Future<void> speak(
    String text, {
    required String languageCode,
    bool fromUserGesture = false,
    void Function(String)? onProgress,
  }) async {}

  @override
  Future<void> stop() async {}
}
