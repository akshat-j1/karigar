import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../../core/repositories/voice_service.dart';

class DeviceTextToSpeech implements TextToSpeechService, TtsGestureUnlocker {
  late final FlutterTts _tts = FlutterTts();
  Completer<void>? _playback;

  @override
  void unlockOnUserGesture() {}

  @override
  bool get isAvailable => switch (defaultTargetPlatform) {
    TargetPlatform.android ||
    TargetPlatform.iOS ||
    TargetPlatform.macOS ||
    TargetPlatform.windows => true,
    _ => false,
  };

  @override
  Future<void> speak(
    String text, {
    required String languageCode,
    bool fromUserGesture = false,
    void Function(String)? onProgress,
  }) async {
    final locale = switch (languageCode.split(RegExp(r'[-_]')).first) {
      'hi' => 'hi-IN',
      'mr' => 'mr-IN',
      _ => 'en-IN',
    };
    onProgress?.call('Device TTS requested ($locale)');
    if (!isAvailable) throw UnsupportedError('No device TTS on this platform');
    final playback = _playback = Completer<void>();
    try {
      await Future.wait<void>([
        playback.future,
        _start(
          text,
          locale,
          playback,
          onProgress,
        ).timeout(const Duration(seconds: 5)),
      ], eagerError: true).timeout(const Duration(seconds: 40));
      if (identical(_playback, playback)) onProgress?.call('Play finished');
    } catch (_) {
      if (identical(_playback, playback)) {
        await stop().catchError((Object _) {});
      }
      rethrow;
    } finally {
      if (identical(_playback, playback)) _playback = null;
    }
  }

  Future<void> _start(
    String text,
    String locale,
    Completer<void> playback,
    void Function(String)? onProgress,
  ) async {
    _tts.setStartHandler(() {
      if (!playback.isCompleted) onProgress?.call('Play started (device)');
    });
    _tts.setCompletionHandler(() {
      if (!playback.isCompleted) playback.complete();
    });
    _tts.setErrorHandler((message) {
      if (!playback.isCompleted) {
        playback.completeError(StateError('Device TTS: $message'));
      }
    });
    final localeResult = await _tts.setLanguage(locale);
    if (!identical(_playback, playback)) return;
    if (localeResult == 0 || localeResult == false) {
      throw StateError('Device TTS voice unavailable for $locale');
    }
    await _tts.setVolume(1.0);
    if (!identical(_playback, playback)) return;
    final result = await _tts.speak(text, focus: true);
    if (result == 0 || result == false) {
      throw StateError('Device TTS could not start ($result)');
    }
  }

  @override
  Future<void> stop() async {
    final playback = _playback;
    _playback = null;
    if (playback == null) return;
    if (!playback.isCompleted) playback.complete();
    await _tts.stop().timeout(const Duration(seconds: 2));
  }
}
