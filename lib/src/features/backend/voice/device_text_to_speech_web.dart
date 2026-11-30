import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../../../core/repositories/voice_service.dart';

class DeviceTextToSpeech implements TextToSpeechService, TtsGestureUnlocker {
  Completer<void>? _playback;

  @override
  void unlockOnUserGesture() {
    try {
      web.window.speechSynthesis.resume();
    } catch (_) {
      // Some browsers lack SpeechSynthesis support.
    }
  }

  @override
  bool get isAvailable => true;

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
    onProgress?.call('Browser TTS requested ($locale)');
    final speech = web.window.speechSynthesis;
    final utterance = web.SpeechSynthesisUtterance(text)..lang = locale;
    final playback = _playback = Completer<void>();
    final startDeadline = Timer(const Duration(seconds: 5), () {
      if (!playback.isCompleted) {
        playback.completeError(TimeoutException('Browser TTS did not start'));
      }
    });
    utterance.onstart = ((web.Event _) {
      startDeadline.cancel();
      if (!playback.isCompleted) onProgress?.call('Play started (browser)');
    }).toJS;
    utterance.onend = ((web.Event _) {
      if (!playback.isCompleted) playback.complete();
    }).toJS;
    utterance.onerror = ((web.SpeechSynthesisErrorEvent event) {
      if (!playback.isCompleted) {
        final reason = 'Browser TTS: ${event.error}';
        playback.completeError(
          event.error == 'not-allowed'
              ? SpeechPlaybackBlocked(reason)
              : StateError(reason),
        );
      }
    }).toJS;
    try {
      speech.speak(utterance);
      await playback.future.timeout(const Duration(seconds: 40));
      if (identical(_playback, playback)) onProgress?.call('Play finished');
    } catch (_) {
      if (identical(_playback, playback)) {
        await stop().catchError((Object _) {});
      }
      rethrow;
    } finally {
      startDeadline.cancel();
      if (identical(_playback, playback)) _playback = null;
    }
  }

  @override
  Future<void> stop() async {
    final playback = _playback;
    _playback = null;
    if (playback == null) return;
    if (!playback.isCompleted) playback.complete();
    web.window.speechSynthesis.cancel();
  }
}
