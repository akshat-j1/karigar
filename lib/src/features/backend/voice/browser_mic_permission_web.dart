import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

import '../../../core/repositories/repositories.dart';
import 'mic_permission_classifier.dart';

/// Whether the current browser page is in a secure context (HTTPS or localhost).
bool get isBrowserSecureContext => web.window.isSecureContext;

/// Queries browser microphone permission without prompting the user.
Future<MicrophonePermissionStatus> checkBrowserMicPermission() async {
  if (!web.window.isSecureContext) {
    return MicrophonePermissionStatus.insecureContextWeb;
  }
  try {
    final descriptor = {'name': 'microphone'}.jsify();
    if (descriptor == null) return MicrophonePermissionStatus.denied;
    final status = await web.window.navigator.permissions
        .query(descriptor as JSObject)
        .toDart;
    return switch (status.state) {
      'granted' => MicrophonePermissionStatus.granted,
      'denied' => MicrophonePermissionStatus.permanentlyDenied,
      _ => MicrophonePermissionStatus.denied,
    };
  } catch (error, stackTrace) {
    if (kDebugMode) {
      debugPrint(
        '[checkBrowserMicPermission] ${error.runtimeType}: $error\n$stackTrace',
      );
    }
    // Browsers without permissions.query({name: 'microphone'}) support (e.g.
    // Safari) still support getUserMedia prompts, so surface as promptable.
    return MicrophonePermissionStatus.denied;
  }
}

/// Triggers the browser's native microphone permission dialog via `getUserMedia`.
Future<MicrophonePermissionStatus> requestBrowserMicPermission() async {
  if (!web.window.isSecureContext) {
    return MicrophonePermissionStatus.insecureContextWeb;
  }
  try {
    final stream = await web.window.navigator.mediaDevices
        .getUserMedia(web.MediaStreamConstraints(audio: true.toJS))
        .toDart;
    for (final track in stream.getAudioTracks().toDart) {
      track.stop();
    }
    return MicrophonePermissionStatus.granted;
  } catch (error, stackTrace) {
    final classified = classifyMicrophoneException(
      error,
      stackTrace,
      source: 'requestBrowserMicPermission',
      isWeb: true,
      isSecureContext: web.window.isSecureContext,
    );
    if (classified == MicrophonePermissionStatus.denied) {
      final queried = await checkBrowserMicPermission();
      if (queried == MicrophonePermissionStatus.permanentlyDenied) {
        return MicrophonePermissionStatus.permanentlyDenied;
      }
    }
    return classified;
  }
}
