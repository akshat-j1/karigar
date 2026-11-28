import 'dart:async';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';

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
  Future<void> speak(String text, {required String languageCode}) async {
    if (languageCode != 'en' && languageCode != 'hi') return;
    final generation = ++_generation;
    _available = await _transport.supports('spokenReplies');
    if (!_available || generation != _generation) return;
    final reply = await _transport.invoke(
      'voice-speak',
      body: {'text': text, 'languageCode': languageCode},
    );
    if (generation != _generation) return;
    final player = _player = AudioPlayer();
    final finished = _finished = Completer<void>();
    final subscription = player.onPlayerComplete.listen((_) {
      if (!finished.isCompleted) finished.complete();
    });
    try {
      await player.play(
        BytesSource(
          base64Decode(reply['audio'] as String),
          mimeType: 'audio/mpeg',
        ),
      );
      await finished.future.timeout(const Duration(seconds: 15));
    } finally {
      await subscription.cancel();
      if (identical(_player, player)) {
        _player = null;
        _finished = null;
      }
      await player.dispose();
    }
  }

  @override
  Future<void> stop() async {
    ++_generation;
    final finished = _finished;
    final player = _player;
    try {
      await player?.stop();
    } finally {
      if (finished != null && !finished.isCompleted) finished.complete();
    }
  }
}
