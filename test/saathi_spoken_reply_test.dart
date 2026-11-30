import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/main.dart';
import 'package:karigar/src/core/contracts/contracts.dart';
import 'package:karigar/src/core/market_store.dart';
import 'package:karigar/src/core/repositories/voice_service.dart';
import 'package:karigar/src/features/backend/voice/fallback_text_to_speech.dart';
import 'package:karigar/src/features/backend/voice/sarvam_text_to_speech.dart';
import 'package:karigar/src/features/backend/voice/supabase_voice_transport.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show FunctionException;

class _FailingTransport implements SupabaseVoiceTransport {
  _FailingTransport({this.response, this.error});

  final Map<String, dynamic>? response;
  final Object? error;
  final calls = <String>[];

  @override
  Future<Map<String, dynamic>> invoke(
    String function, {
    required Object body,
    Map<String, String>? headers,
  }) async {
    calls.add(function);
    if (response case final audio?) return audio;
    throw error ?? StateError('Provider unavailable');
  }

  @override
  Future<bool> supports(String capability) async => false;
}

class _DeviceSpeech implements TextToSpeechService {
  _DeviceSpeech({this.blockFirstAttempt = false});

  final bool blockFirstAttempt;
  final spoken = <String>[];
  final languages = <String>[];
  int attempts = 0;

  @override
  bool get isAvailable => true;

  @override
  Future<void> speak(
    String text, {
    required String languageCode,
    bool fromUserGesture = false,
    void Function(String)? onProgress,
  }) async {
    if (++attempts == 1 && blockFirstAttempt) {
      throw const SpeechPlaybackBlocked('Browser TTS: not-allowed');
    }
    spoken.add(text);
    languages.add(languageCode);
    onProgress?.call('Play started (device)');
    onProgress?.call('Play finished');
  }

  @override
  Future<void> stop() async {}
}

class _LongHoldSpeech
    implements SpeechCaptureService, MicrophonePermissionRequester {
  void Function(bool)? _onListeningChanged;
  void Function(String)? _onTranscript;

  @override
  SpeechProviderId get providerId => SpeechProviderId.device;

  @override
  Future<SpeechProviderStatus> providerStatus() async =>
      const SpeechProviderStatus(
        providerId: SpeechProviderId.device,
        isConfigured: true,
        isAvailable: true,
      );

  @override
  Future<MicrophonePermissionStatus> checkPermission() async =>
      MicrophonePermissionStatus.granted;

  @override
  Future<MicrophonePermissionStatus> requestPermission() async =>
      MicrophonePermissionStatus.granted;

  @override
  Future<bool> supportsLanguage(String languageCode) async => true;

  @override
  Future<void> startListening({
    required String languageCode,
    required void Function(String transcript) onTranscript,
    required void Function(bool listening) onListeningChanged,
    required void Function(String? reason) onError,
  }) async {
    _onTranscript = onTranscript;
    _onListeningChanged = onListeningChanged;
    onListeningChanged(true);
  }

  @override
  Future<void> stopListening() async {
    _onTranscript?.call('How many orders today?');
    _onListeningChanged?.call(false);
  }

  @override
  Future<void> cancel() async {}
}

Future<void> _askForOrderCount(
  WidgetTester tester,
  TextToSpeechService service,
) async {
  SharedPreferences.setMockInitialValues({'mode': 'seller'});
  final prefs = await SharedPreferences.getInstance();
  final store = MarketStore(prefs, ttsService: service);
  addTearDown(store.dispose);
  await tester.pumpWidget(KarigarApp(store: store));
  await tester.pumpAndSettle();

  await tester.tap(find.byTooltip('Ask the studio').hitTestable().first);
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).last, 'How many orders today?');
  await tester.tap(find.text('Continue'));
  await tester.pumpAndSettle();
}

void main() {
  test(
    '401, 503, daily quota and empty MP3 each speak on the device',
    () async {
      final cases = [
        (
          _FailingTransport(error: const FunctionException(status: 401)),
          'HTTP 401',
        ),
        (
          _FailingTransport(error: const FunctionException(status: 503)),
          'HTTP 503',
        ),
        (
          _FailingTransport(error: const DailyVoiceQuotaExceeded()),
          'DailyVoiceQuotaExceeded',
        ),
        (
          _FailingTransport(response: {'mimeType': 'audio/mpeg', 'audio': ''}),
          'empty audio',
        ),
      ];
      for (final (cloud, diagnostic) in cases) {
        final device = _DeviceSpeech();
        final progress = <String>[];
        await FallbackTextToSpeech(
          primary: SarvamTextToSpeech(cloud),
          device: device,
        ).speak('आज के ऑर्डर', languageCode: 'hi', onProgress: progress.add);
        expect(cloud.calls, ['voice-speak']);
        expect(device.spoken, ['आज के ऑर्डर']);
        expect(device.languages, ['hi']);
        expect(progress.any((line) => line.contains(diagnostic)), isTrue);
        expect(progress.last, 'Play finished');
      }
    },
  );

  const reply = 'You received 0 demo orders today.';
  const playbackError = 'Audio is unavailable. You can read the reply above.';

  testWidgets('device speaks the reply when voice-speak throws', (
    tester,
  ) async {
    final transport = _FailingTransport();
    final device = _DeviceSpeech();
    await _askForOrderCount(
      tester,
      FallbackTextToSpeech(
        primary: SarvamTextToSpeech(transport),
        device: device,
      ),
    );

    expect(transport.calls, ['voice-speak']);
    expect(device.spoken, [reply]);
    expect(find.text(reply), findsOneWidget);
    expect(find.text(playbackError), findsNothing);
    expect(find.text('Tap to hear'), findsNothing);
    expect(find.textContaining('Play finished'), findsWidgets);
  });

  testWidgets('blocked autoplay exposes a tap that retries device speech', (
    tester,
  ) async {
    final transport = _FailingTransport();
    final device = _DeviceSpeech(blockFirstAttempt: true);
    await _askForOrderCount(
      tester,
      FallbackTextToSpeech(
        primary: SarvamTextToSpeech(transport),
        device: device,
      ),
    );

    expect(device.spoken, isEmpty);
    expect(find.text(reply), findsOneWidget);
    expect(find.text(playbackError), findsNothing);
    expect(find.textContaining('Browser TTS: not-allowed'), findsWidgets);
    await tester.tap(find.text('Tap to hear'));
    await tester.pumpAndSettle();

    expect(transport.calls, ['voice-speak']);
    expect(device.spoken, [reply]);
    expect(find.text('Tap to hear'), findsNothing);
    expect(find.text(playbackError), findsNothing);
  });

  test(
    'Marathi routes directly to device TTS without calling cloud voice-speak',
    () async {
      final transport = _FailingTransport();
      final device = _DeviceSpeech();
      final tts = FallbackTextToSpeech(
        primary: SarvamTextToSpeech(transport),
        device: device,
      );

      await tts.speak('तुमचे ऑर्डर तयार आहेत.', languageCode: 'mr');

      expect(transport.calls, isEmpty);
      expect(device.spoken, ['तुमचे ऑर्डर तयार आहेत.']);
      expect(device.languages, ['mr']);
    },
  );

  test('600-char reply is split into sequential chunks <= 350 chars', () async {
    final sentence =
        'Handcrafted terracotta pottery bowls are ready for shipping. ';
    final longText = List.filled(10, sentence).join();
    expect(longText.length, greaterThan(600));

    final chunks = splitTtsChunks(longText);
    expect(chunks.length, 2);
    expect(chunks.every((chunk) => chunk.length <= 350), isTrue);

    final transport = _FailingTransport();
    final device = _DeviceSpeech();
    final tts = FallbackTextToSpeech(
      primary: SarvamTextToSpeech(transport),
      device: device,
    );
    await tts.speak(longText, languageCode: 'en');
    expect(device.spoken, chunks);
  });

  testWidgets(
    'speaker toggle off silences playback and persists across restarts',
    (tester) async {
      SharedPreferences.setMockInitialValues({'mode': 'seller'});
      final prefs = await SharedPreferences.getInstance();
      final device = _DeviceSpeech();
      final store1 = MarketStore(
        prefs,
        ttsService: FallbackTextToSpeech(device: device),
      );
      addTearDown(store1.dispose);

      await tester.pumpWidget(KarigarApp(store: store1));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.volume_up_rounded).first);
      await tester.pumpAndSettle();
      expect(store1.speakReplies, isFalse);
      expect(find.byIcon(Icons.volume_off_rounded), findsWidgets);

      await tester.tap(find.byTooltip('Ask the studio').hitTestable().first);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).last,
        'How many orders today?',
      );
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(device.spoken, isEmpty);

      // Restart store with same SharedPreferences -> preference remembered.
      final store2 = MarketStore(
        prefs,
        ttsService: FallbackTextToSpeech(device: device),
      );
      addTearDown(store2.dispose);
      expect(store2.speakReplies, isFalse);
    },
  );

  testWidgets(
    'TTS does not play while mic is recording and plays only after release',
    (tester) async {
      SharedPreferences.setMockInitialValues({'mode': 'seller'});
      final prefs = await SharedPreferences.getInstance();
      final device = _DeviceSpeech();
      final speech = _LongHoldSpeech();
      final store = MarketStore(
        prefs,
        speechCapture: speech,
        ttsService: FallbackTextToSpeech(device: device),
      );
      addTearDown(store.dispose);

      await tester.pumpWidget(KarigarApp(store: store));
      await tester.pumpAndSettle();

      final micFinder = find.byIcon(Icons.mic_rounded).first;
      final gesture = await tester.startGesture(tester.getCenter(micFinder));
      await tester.pump(const Duration(milliseconds: 260));
      expect(find.text('Listening… Release to preview'), findsOneWidget);
      expect(device.spoken, isEmpty);

      await gesture.up();
      await tester.pumpAndSettle();
      expect(device.spoken, isEmpty);

      await tester.tap(find.text('Send'));
      await tester.pumpAndSettle();
      expect(device.spoken, [reply]);
    },
  );
}
