import '../../../core/repositories/repositories.dart';

/// Whether the current browser page is in a secure context (HTTPS or localhost).
bool get isBrowserSecureContext => true;

/// Non-web stub; browser microphone APIs are only invoked on `kIsWeb`.
Future<MicrophonePermissionStatus> checkBrowserMicPermission() async =>
    MicrophonePermissionStatus.unavailable;

/// Non-web stub; browser microphone APIs are only invoked on `kIsWeb`.
Future<MicrophonePermissionStatus> requestBrowserMicPermission() async =>
    MicrophonePermissionStatus.unavailable;
