import '../../../core/repositories/repositories.dart';

/// Placeholder [TextToSpeechService] until Sarvam or Azure TTS is integrated.
class NoopTextToSpeechService implements TextToSpeechService {
  const NoopTextToSpeechService();

  @override
  bool get isAvailable => false;

  @override
  Future<void> speak(String text, {required String languageCode}) async {}

  @override
  Future<void> stop() async {}
}
