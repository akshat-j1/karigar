import 'package:speech_to_text/speech_to_text.dart';

import '../../../core/contracts/contracts.dart';
import '../../../core/repositories/repositories.dart';

/// On-device Android speech capture powered by `speech_to_text`.
///
/// Uses device speech recognition only; does not integrate cloud AI STT.
class DeviceSpeechService
    implements SpeechCaptureService, MicrophonePermissionRequester {
  DeviceSpeechService({SpeechToText? speech})
    : _speech = speech ?? SpeechToText();

  final SpeechToText _speech;
  void Function(bool listening)? _onListeningChanged;
  void Function(String? reason)? _onError;

  @override
  SpeechProviderId get providerId => SpeechProviderId.device;

  @override
  Future<SpeechProviderStatus> providerStatus() async {
    final permission = await checkPermission();
    return SpeechProviderStatus(
      providerId: providerId,
      isConfigured: true,
      isAvailable: permission == MicrophonePermissionStatus.granted,
      disabledReason: permission == MicrophonePermissionStatus.granted
          ? null
          : 'Device microphone permission or speech service unavailable',
    );
  }

  @override
  Future<MicrophonePermissionStatus> checkPermission() async {
    try {
      final hasPermission = await _speech.hasPermission;
      if (hasPermission) return MicrophonePermissionStatus.granted;
      return MicrophonePermissionStatus.denied;
    } catch (_) {
      return MicrophonePermissionStatus.unavailable;
    }
  }

  @override
  Future<MicrophonePermissionStatus> requestPermission() async {
    try {
      final ready = await _speech.initialize(
        options: [SpeechToText.androidNoBluetooth],
      );
      if (ready && await _speech.hasPermission) {
        return MicrophonePermissionStatus.granted;
      }
      return MicrophonePermissionStatus.denied;
    } catch (_) {
      return MicrophonePermissionStatus.unavailable;
    }
  }

  @override
  Future<bool> supportsLanguage(String languageCode) async {
    try {
      final ready = await _speech.initialize(
        options: [SpeechToText.androidNoBluetooth],
      );
      if (!ready) return false;
      final locales = await _speech.locales();
      final prefix = languageCode.toLowerCase().split(RegExp(r'[-_]')).first;
      return locales.any(
        (locale) =>
            locale.localeId.toLowerCase().split(RegExp(r'[-_]')).first ==
            prefix,
      );
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> startListening({
    required String languageCode,
    required void Function(String transcript) onTranscript,
    required void Function(bool listening) onListeningChanged,
    required void Function(String? reason) onError,
  }) async {
    _onListeningChanged = onListeningChanged;
    _onError = onError;

    final ready = await _speech.initialize(
      options: [SpeechToText.androidNoBluetooth],
      onStatus: (status) => _onListeningChanged?.call(status == 'listening'),
      onError: (reason) => _onError?.call(reason.errorMsg),
    );
    if (!ready) {
      _onError?.call('speech_unavailable');
      return;
    }

    final locales = await _speech.locales();
    final prefix = languageCode.toLowerCase().split(RegExp(r'[-_]')).first;
    final matches = locales.where(
      (locale) =>
          locale.localeId.toLowerCase().split(RegExp(r'[-_]')).first == prefix,
    );
    final selected =
        matches
            .where((locale) => locale.localeId.toLowerCase().endsWith('in'))
            .firstOrNull ??
        matches.firstOrNull;
    if (selected == null) {
      _onError?.call('locale_unavailable');
      return;
    }

    await _speech.listen(
      listenOptions: SpeechListenOptions(
        localeId: selected.localeId,
        listenFor: const Duration(seconds: 20),
      ),
      onResult: (result) => onTranscript(result.recognizedWords),
    );
  }

  @override
  Future<void> stopListening() async {
    await _speech.stop();
  }

  @override
  Future<void> cancel() async {
    _onListeningChanged = null;
    _onError = null;
    await _speech.cancel();
  }
}
