import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/repositories/repositories.dart';

/// Logs [error] in debug builds only and classifies it into a distinct
/// [MicrophonePermissionStatus] without leaking raw exceptions to users.
MicrophonePermissionStatus classifyMicrophoneException(
  Object error,
  StackTrace stackTrace, {
  required String source,
  bool isWeb = kIsWeb,
  bool isSecureContext = true,
}) {
  if (kDebugMode) {
    debugPrint('[$source] mic error (${error.runtimeType}): $error');
    debugPrint('$stackTrace');
  }
  if (isWeb && !isSecureContext) {
    return MicrophonePermissionStatus.insecureContextWeb;
  }
  final msg = error.toString().toLowerCase();
  if (msg.contains('secure context') ||
      msg.contains('only secure origins') ||
      msg.contains('mediadevices is undefined')) {
    return MicrophonePermissionStatus.insecureContextWeb;
  }
  if (msg.contains('notfounderror') ||
      msg.contains('requested device not found') ||
      msg.contains('no audio input') ||
      msg.contains('no microphone') ||
      msg.contains('audio-capture') ||
      msg.contains('speech_unavailable')) {
    return MicrophonePermissionStatus.unavailableNoHardware;
  }
  if (msg.contains('notreadableerror') ||
      msg.contains('trackstarterror') ||
      msg.contains('could not start audio source') ||
      msg.contains('busy') ||
      msg.contains('in use') ||
      msg.contains('audiorecord') ||
      msg.contains('error_audio') ||
      msg.contains('audio_busy')) {
    return MicrophonePermissionStatus.busyOtherApp;
  }
  if (msg.contains('permanently') || msg.contains('service-not-allowed')) {
    return MicrophonePermissionStatus.permanentlyDenied;
  }
  if (msg.contains('notallowederror') ||
      msg.contains('permissiondeniederror') ||
      msg.contains('not-allowed') ||
      msg.contains('permission') ||
      msg.contains('denied')) {
    return MicrophonePermissionStatus.denied;
  }
  return MicrophonePermissionStatus.unknown;
}

/// Maps a [MicrophonePermissionStatus] to a stable voice error code.
String? micErrorCodeForStatus(MicrophonePermissionStatus status) =>
    switch (status) {
      MicrophonePermissionStatus.granted => null,
      MicrophonePermissionStatus.denied => 'permission_denied',
      MicrophonePermissionStatus.permanentlyDenied => 'permanently_denied',
      MicrophonePermissionStatus.unavailable => 'unavailable_no_hardware',
      MicrophonePermissionStatus.unavailableNoHardware =>
        'unavailable_no_hardware',
      MicrophonePermissionStatus.insecureContextWeb => 'insecure_context_web',
      MicrophonePermissionStatus.busyOtherApp => 'busy_other_app',
      MicrophonePermissionStatus.unknown => 'unknown_mic_error',
    };

/// Maps a `speech_to_text` plugin error string to a voice error code.
String mapSpeechRecognitionErrorCode(String? rawError) {
  final msg = (rawError ?? '').trim().toLowerCase();
  if (msg.isEmpty) return 'capture_failed';
  if (msg.contains('error_audio') ||
      msg.contains('busy') ||
      msg.contains('in use')) {
    return 'busy_other_app';
  }
  if (msg.contains('audio-capture') ||
      msg.contains('not supported') ||
      msg.contains('speech_unavailable')) {
    return 'unavailable_no_hardware';
  }
  if (msg.contains('service-not-allowed') || msg.contains('permanently')) {
    return 'permanently_denied';
  }
  if (msg.contains('error_permission') ||
      msg.contains('not-allowed') ||
      msg.contains('permission')) {
    return 'permission_denied';
  }
  return msg;
}

/// Checks native microphone permission via `permission_handler`, returning
/// `null` when the platform channel is unavailable (e.g. unit tests).
Future<MicrophonePermissionStatus?> nativeCheckMicrophonePermission() async {
  try {
    return _mapPermissionStatus(await Permission.microphone.status);
  } on MissingPluginException catch (error, stackTrace) {
    if (kDebugMode) {
      debugPrint(
        '[nativeCheckMicrophonePermission] ${error.runtimeType}: $error\n$stackTrace',
      );
    }
    return null;
  } catch (error, stackTrace) {
    return classifyMicrophoneException(
      error,
      stackTrace,
      source: 'nativeCheckMicrophonePermission',
      isWeb: false,
    );
  }
}

/// Requests native microphone permission via `permission_handler`, returning
/// `null` when the platform channel is unavailable (e.g. unit tests).
Future<MicrophonePermissionStatus?> nativeRequestMicrophonePermission() async {
  try {
    return _mapPermissionStatus(await Permission.microphone.request());
  } on MissingPluginException catch (error, stackTrace) {
    if (kDebugMode) {
      debugPrint(
        '[nativeRequestMicrophonePermission] ${error.runtimeType}: $error\n$stackTrace',
      );
    }
    return null;
  } catch (error, stackTrace) {
    return classifyMicrophoneException(
      error,
      stackTrace,
      source: 'nativeRequestMicrophonePermission',
      isWeb: false,
    );
  }
}

MicrophonePermissionStatus _mapPermissionStatus(PermissionStatus status) {
  if (status.isGranted || status.isLimited || status.isProvisional) {
    return MicrophonePermissionStatus.granted;
  }
  if (status.isPermanentlyDenied) {
    return MicrophonePermissionStatus.permanentlyDenied;
  }
  if (status.isRestricted) {
    return MicrophonePermissionStatus.unavailableNoHardware;
  }
  return MicrophonePermissionStatus.denied;
}
