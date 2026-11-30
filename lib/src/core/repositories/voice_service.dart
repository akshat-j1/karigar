import '../contracts/contracts.dart';

/// Microphone permission state reported by the speech capture boundary.
enum MicrophonePermissionStatus {
  granted,
  denied,
  permanentlyDenied,
  unavailable,
  unavailableNoHardware,
  insecureContextWeb,
  busyOtherApp,
  unknown,
}

/// Runtime availability metadata for an interchangeable speech provider.
class SpeechProviderStatus {
  const SpeechProviderStatus({
    required this.providerId,
    required this.isConfigured,
    required this.isAvailable,
    this.disabledReason,
  });

  final SpeechProviderId providerId;
  final bool isConfigured;
  final bool isAvailable;
  final String? disabledReason;
}

/// Normalized transcript result returned by remote or local STT providers.
class SpeechTranscriptionResult {
  const SpeechTranscriptionResult({
    required this.transcript,
    required this.languageCode,
    required this.providerId,
    this.latencyMs,
    this.confidence,
  });

  final String transcript;
  final String languageCode;
  final SpeechProviderId providerId;
  final int? latencyMs;
  final double? confidence;
}

/// Boundary for device or cloud audio-to-text capture.
abstract class SpeechCaptureService {
  SpeechProviderId get providerId;
  Future<SpeechProviderStatus> providerStatus();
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

/// Marks a recorder whose completed transcript is safe to auto-submit.
abstract interface class FinalTranscriptCapture {
  bool get canAutoSubmitTranscript;
}

/// Optional capability for speech services that can actively prompt for mic permission.
abstract interface class MicrophonePermissionRequester {
  Future<MicrophonePermissionStatus> requestPermission();
}

/// Uploads recorded audio clips for transcription by the configured provider.
abstract class AudioTranscriptionService {
  SpeechProviderId get providerId;
  Future<SpeechProviderStatus> providerStatus();

  Future<SpeechTranscriptionResult> transcribeAudio({
    required List<int> audioBytes,
    required String mimeType,
    required String languageCode,
  });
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

  /// Executes or rejects a previously issued [VoiceConfirmation].
  Future<VoiceResponse> submitConfirmation({
    required String pendingActionId,
    required bool confirmed,
    String? conversationToken,
  });
}

/// Boundary for spoken replies and user-initiated playback.
abstract class TextToSpeechService {
  bool get isAvailable;
  Future<void> speak(
    String text, {
    required String languageCode,
    bool fromUserGesture = false,
    void Function(String)? onProgress,
  });
  Future<void> stop();
}

/// Optional capability to prime browser audio playback on a user tap/hold.
abstract interface class TtsGestureUnlocker {
  void unlockOnUserGesture();
}

/// Browser speech needs a fresh user gesture to start playback.
class SpeechPlaybackBlocked implements Exception {
  const SpeechPlaybackBlocked(this.reason);

  final String reason;

  @override
  String toString() => reason;
}
