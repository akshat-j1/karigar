import 'dart:async';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show FunctionException;

import '../../../core/repositories/repositories.dart';
import 'supabase_voice_transport.dart';

class SarvamTextToSpeech implements TextToSpeechService {
  SarvamTextToSpeech(this._transport);

  final SupabaseVoiceTransport _transport;
  AudioPlayer? _player;
  bool _available = false;
  int _generation = 0;
  Completer<void>? _finished;

  @override
  bool get isAvailable => _available;

  @override
  Future<void> speak(
    String text, {
    required String languageCode,
    bool fromUserGesture = false,
    void Function(String)? onProgress,
  }) async {
    if (languageCode != 'en' && languageCode != 'hi') return;
    final generation = ++_generation;
    _available = false;
    onProgress?.call('TTS requested (voice-speak, $languageCode)');
    final Map<String, dynamic> reply;
    try {
      reply = await _transport
          .invoke(
            'voice-speak',
            body: {'text': text, 'languageCode': languageCode},
          )
          .timeout(const Duration(seconds: 12));
    } on FunctionException catch (error) {
      final details = error.details;
      final body = details is Map ? details['error'] : null;
      final code = body is Map ? body['code'] : null;
      throw StateError(
        'voice-speak HTTP ${error.status}${code == null ? '' : ' ($code)'}',
      );
    }
    if (generation != _generation) return;
    final mimeType = reply['mimeType'];
    if (mimeType != 'audio/mpeg') {
      throw const FormatException('voice-speak did not return MP3 audio');
    }
    final Uint8List bytes;
    try {
      bytes = base64Decode(reply['audio'] as String);
    } catch (_) {
      throw const FormatException('voice-speak returned invalid base64 audio');
    }
    if (bytes.isEmpty) {
      throw const FormatException('voice-speak returned empty audio');
    }
    _available = true;
    onProgress?.call('Received ${bytes.length} bytes ($mimeType)');
    final player = _player = AudioPlayer();
    final finished = _finished = Completer<void>();
    Object? playbackError;
    final subscription = player.onPlayerComplete.listen(
      (_) {
        if (!finished.isCompleted) finished.complete();
      },
      onError: (Object error) {
        playbackError = error;
        if (!finished.isCompleted) finished.complete();
      },
    );
    try {
      await player
          .play(
            BytesSource(bytes, mimeType: 'audio/mpeg'),
            volume: 1.0,
            ctx: !kIsWeb && defaultTargetPlatform == TargetPlatform.android
                ? AudioContext(
                    android: const AudioContextAndroid(
                      contentType: AndroidContentType.speech,
                      audioFocus: AndroidAudioFocus.gainTransientMayDuck,
                    ),
                  )
                : null,
          )
          .timeout(const Duration(seconds: 5));
      if (generation != _generation) return;
      onProgress?.call('Play started (MP3)');
      await finished.future.timeout(const Duration(seconds: 40));
      if (playbackError case final error?) throw error;
      if (generation == _generation) onProgress?.call('Play finished');
    } finally {
      await subscription.cancel();
      if (identical(_player, player)) {
        _player = null;
        _finished = null;
      }
      try {
        await player.dispose().timeout(const Duration(seconds: 2));
      } catch (error) {
        onProgress?.call('MP3 player cleanup error: $error');
      }
    }
  }

  @override
  Future<void> stop() async {
    ++_generation;
    final finished = _finished;
    final player = _player;
    try {
      await player?.stop().timeout(const Duration(seconds: 2));
    } finally {
      if (finished != null && !finished.isCompleted) finished.complete();
    }
  }
}
