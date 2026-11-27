import '../../../core/contracts/contracts.dart';
import '../../../core/repositories/repositories.dart';

/// Partner-gated Wispr Flow STT adapter stub.
///
/// Remains unconfigured and never fabricates transcripts until authorized
/// server-side Wispr Flow API access is enabled.
class WisprSpeechServiceStub implements AudioTranscriptionService {
  const WisprSpeechServiceStub({this.hasPartnerAccess = false});

  final bool hasPartnerAccess;

  @override
  SpeechProviderId get providerId => SpeechProviderId.wispr;

  @override
  Future<SpeechProviderStatus> providerStatus() async => SpeechProviderStatus(
    providerId: providerId,
    isConfigured: hasPartnerAccess,
    isAvailable: false,
    disabledReason: hasPartnerAccess
        ? 'Wispr transport not yet connected'
        : 'Wispr Flow requires partner API access',
  );

  @override
  Future<SpeechTranscriptionResult> transcribeAudio({
    required List<int> audioBytes,
    required String mimeType,
    required String languageCode,
  }) {
    throw StateError(
      'Wispr Flow STT is partner-gated and not operational in this baseline.',
    );
  }
}
