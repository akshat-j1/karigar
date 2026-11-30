import '../../../core/repositories/voice_service.dart';

/// Splits [text] on sentence boundaries into chunks of at most [maxChars].
List<String> splitTtsChunks(String text, {int maxChars = 350}) {
  final normalized = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (normalized.isEmpty) return const [];
  if (normalized.length <= maxChars) return [normalized];

  final sentences = normalized.split(RegExp(r'(?<=[.!?।])\s+'));
  final chunks = <String>[];
  var current = StringBuffer();

  void flush() {
    final value = current.toString().trim();
    if (value.isNotEmpty) chunks.add(value);
    current = StringBuffer();
  }

  for (final sentence in sentences) {
    final part = sentence.trim();
    if (part.isEmpty) continue;
    if (part.length > maxChars) {
      flush();
      for (final word in part.split(' ')) {
        if (word.isEmpty) continue;
        if (current.isEmpty) {
          if (word.length <= maxChars) {
            current.write(word);
          } else {
            for (var i = 0; i < word.length; i += maxChars) {
              chunks.add(
                word.substring(
                  i,
                  i + maxChars > word.length ? word.length : i + maxChars,
                ),
              );
            }
          }
        } else if (current.length + 1 + word.length <= maxChars) {
          current
            ..write(' ')
            ..write(word);
        } else {
          flush();
          current.write(word);
        }
      }
      flush();
      continue;
    }

    if (current.isEmpty) {
      current.write(part);
    } else if (current.length + 1 + part.length <= maxChars) {
      current
        ..write(' ')
        ..write(part);
    } else {
      flush();
      current.write(part);
    }
  }
  flush();
  return chunks;
}

class FallbackTextToSpeech implements TextToSpeechService, TtsGestureUnlocker {
  FallbackTextToSpeech({required this.device, this.primary});

  final TextToSpeechService device;
  final TextToSpeechService? primary;
  TextToSpeechService? _active;
  int _generation = 0;

  @override
  void unlockOnUserGesture() {
    final target = device;
    if (target is TtsGestureUnlocker) {
      (target as TtsGestureUnlocker).unlockOnUserGesture();
    }
  }

  @override
  bool get isAvailable => device.isAvailable || primary != null;

  static bool _supportsCloudTts(String languageCode) {
    final primaryCode = languageCode
        .trim()
        .toLowerCase()
        .split(RegExp(r'[-_]'))
        .first;
    return primaryCode == 'en' || primaryCode == 'hi';
  }

  @override
  Future<void> speak(
    String text, {
    required String languageCode,
    bool fromUserGesture = false,
    void Function(String)? onProgress,
  }) async {
    final chunks = splitTtsChunks(text);
    if (chunks.isEmpty) return;

    final generation = ++_generation;
    void report(String message) {
      if (generation == _generation) onProgress?.call(message);
    }

    final previous = _active;
    if (previous != null) await previous.stop();
    if (generation != _generation) return;

    var useCloud =
        !fromUserGesture && primary != null && _supportsCloudTts(languageCode);

    try {
      for (final chunk in chunks) {
        if (generation != _generation) return;
        if (useCloud) {
          final provider = primary!;
          _active = provider;
          try {
            await provider.speak(
              chunk,
              languageCode: languageCode,
              onProgress: report,
            );
            continue;
          } catch (error) {
            if (generation != _generation) return;
            report('Cloud TTS error: $error');
            useCloud = false;
          }
        }
        _active = device;
        await device.speak(
          chunk,
          languageCode: languageCode,
          fromUserGesture: fromUserGesture,
          onProgress: report,
        );
      }
    } finally {
      if (generation == _generation) _active = null;
    }
  }

  @override
  Future<void> stop() async {
    ++_generation;
    final active = _active;
    _active = null;
    await active?.stop();
  }
}
