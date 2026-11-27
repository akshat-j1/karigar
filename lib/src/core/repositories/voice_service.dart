import '../contracts/contracts.dart';

/// Microphone permission state reported by the speech capture boundary.
enum MicrophonePermissionStatus {
  granted,
  denied,
  permanentlyDenied,
  unavailable,
}

/// Boundary for device or cloud audio-to-text capture.
abstract class SpeechCaptureService {
  Future<MicrophonePermissionStatus> checkPermission();
  Future<bool> supportsLanguage(String languageCode);

  Future<void> startListening({
    required String languageCode,
    required void Function(String transcript) onTranscript,
    required void Function(bool listening) onListeningChanged,
    required void Function(String? reason) onError,
  });

  Future<void> stopListening();
  Future<void> cancel();
}

/// Boundary for deterministic or AI-backed command intent resolution.
abstract class VoiceAssistantService {
  /// Normalizes a buyer voice/text query for catalog search.
  String normalizeBuyerQuery(String input);

  /// Resolves a seller voice/text query into a typed [SellerIntent].
  SellerIntent parseSellerIntent(String input);

  /// Validates a structured [VoiceCommand] before execution.
  bool validateCommand(VoiceCommand command);

  /// Processes a [VoiceCommand] and returns a localized [VoiceResponse].
  Future<VoiceResponse> processCommand(
    VoiceCommand command, {
    int todayOrderCount = 0,
  });
}

/// Boundary for optional spoken playback (Sarvam / Azure TTS in future).
abstract class TextToSpeechService {
  bool get isAvailable;
  Future<void> speak(String text, {required String languageCode});
  Future<void> stop();
}
