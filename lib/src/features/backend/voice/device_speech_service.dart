import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../../core/contracts/contracts.dart';
import '../../../core/repositories/repositories.dart';
import 'browser_mic_permission.dart';
import 'mic_permission_classifier.dart';

/// On-device Android and browser Web Speech capture powered by `speech_to_text`.
///
/// Uses device/browser speech recognition only; does not integrate cloud AI STT.
class DeviceSpeechService
    implements SpeechCaptureService, MicrophonePermissionRequester {
  DeviceSpeechService({
    SpeechToText? speech,
    this.isWeb = kIsWeb,
    Future<MicrophonePermissionStatus> Function()? checkBrowserPermission,
    Future<MicrophonePermissionStatus> Function()? requestBrowserPermission,
    Future<MicrophonePermissionStatus?> Function()? checkNativePermission,
    Future<MicrophonePermissionStatus?> Function()? requestNativePermission,
  }) : _speech = speech ?? SpeechToText(),
       _checkBrowserPermission =
           checkBrowserPermission ?? checkBrowserMicPermission,
       _requestBrowserPermission =
           requestBrowserPermission ?? requestBrowserMicPermission,
       _checkNativePermission =
           checkNativePermission ?? nativeCheckMicrophonePermission,
       _requestNativePermission =
           requestNativePermission ?? nativeRequestMicrophonePermission;

  final SpeechToText _speech;
  final bool isWeb;
  final Future<MicrophonePermissionStatus> Function() _checkBrowserPermission;
  final Future<MicrophonePermissionStatus> Function() _requestBrowserPermission;
  final Future<MicrophonePermissionStatus?> Function() _checkNativePermission;
  final Future<MicrophonePermissionStatus?> Function() _requestNativePermission;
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
    if (isWeb) {
      return _checkBrowserPermission();
    }
    final nativeStatus = await _checkNativePermission();
    if (nativeStatus != null) return nativeStatus;
    try {
      final hasPermission = await _speech.hasPermission;
      if (hasPermission) return MicrophonePermissionStatus.granted;
      return MicrophonePermissionStatus.denied;
    } catch (error, stackTrace) {
      return classifyMicrophoneException(
        error,
        stackTrace,
        source: 'DeviceSpeechService.checkPermission',
        isWeb: false,
      );
    }
  }

  @override
  Future<MicrophonePermissionStatus> requestPermission() async {
    if (isWeb) {
      final browserStatus = await _requestBrowserPermission();
      if (browserStatus != MicrophonePermissionStatus.granted) {
        return browserStatus;
      }
      try {
        final ready = await _speech.initialize(
          options: [SpeechToText.androidNoBluetooth],
        );
        return ready
            ? MicrophonePermissionStatus.granted
            : MicrophonePermissionStatus.unavailableNoHardware;
      } catch (error, stackTrace) {
        return classifyMicrophoneException(
          error,
          stackTrace,
          source: 'DeviceSpeechService.requestPermission.webInit',
          isWeb: true,
          isSecureContext: isBrowserSecureContext,
        );
      }
    }
    final nativeStatus = await _requestNativePermission();
    if (nativeStatus != null &&
        nativeStatus != MicrophonePermissionStatus.granted) {
      return nativeStatus;
    }
    try {
      final ready = await _speech.initialize(
        options: [SpeechToText.androidNoBluetooth],
      );
      if (ready && await _speech.hasPermission) {
        return MicrophonePermissionStatus.granted;
      }
      return nativeStatus ?? MicrophonePermissionStatus.denied;
    } catch (error, stackTrace) {
      return classifyMicrophoneException(
        error,
        stackTrace,
        source: 'DeviceSpeechService.requestPermission',
        isWeb: false,
      );
    }
  }

  String? _selectLocaleId(List<LocaleName> locales, String languageCode) {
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
    if (selected != null) return selected.localeId;
    // speech_to_text_web returns an empty list before listen() sets lang.
    if (isWeb && locales.isEmpty) {
      return switch (prefix) {
        'hi' => 'hi-IN',
        'en' => 'en-IN',
        _ => null,
      };
    }
    return null;
  }

  @override
  Future<bool> supportsLanguage(String languageCode) async {
    try {
      final ready = await _speech.initialize(
        options: [SpeechToText.androidNoBluetooth],
      );
      if (!ready) return false;
      final locales = await _speech.locales();
      return _selectLocaleId(locales, languageCode) != null;
    } catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint(
          '[DeviceSpeechService.supportsLanguage] ${error.runtimeType}: $error\n$stackTrace',
        );
      }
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

    if (isWeb) {
      var permission = await _checkBrowserPermission();
      if (permission != MicrophonePermissionStatus.granted &&
          permission != MicrophonePermissionStatus.insecureContextWeb) {
        permission = await _requestBrowserPermission();
      }
      if (permission != MicrophonePermissionStatus.granted) {
        _onError?.call(
          micErrorCodeForStatus(permission) ?? 'permission_denied',
        );
        return;
      }
    }

    try {
      final ready = await _speech.initialize(
        options: [SpeechToText.androidNoBluetooth],
        onStatus: (status) => _onListeningChanged?.call(status == 'listening'),
        onError: (reason) {
          if (kDebugMode) {
            debugPrint(
              '[DeviceSpeechService.onError] ${reason.errorMsg} (permanent=${reason.permanent})',
            );
          }
          _onError?.call(mapSpeechRecognitionErrorCode(reason.errorMsg));
        },
      );
      if (!ready) {
        _onError?.call('unavailable_no_hardware');
        return;
      }

      final locales = await _speech.locales();
      final localeId = _selectLocaleId(locales, languageCode);
      if (localeId == null) {
        _onError?.call('locale_unavailable');
        return;
      }

      await _speech.listen(
        listenOptions: SpeechListenOptions(
          localeId: localeId,
          listenFor: const Duration(seconds: 20),
        ),
        onResult: (result) => onTranscript(result.recognizedWords),
      );
    } catch (error, stackTrace) {
      final classified = classifyMicrophoneException(
        error,
        stackTrace,
        source: 'DeviceSpeechService.startListening',
        isWeb: isWeb,
        isSecureContext: isBrowserSecureContext,
      );
      _onError?.call(micErrorCodeForStatus(classified));
    }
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
