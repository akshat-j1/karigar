import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/main.dart';
import 'package:karigar/src/core/market_store.dart';
import 'package:karigar/src/core/repositories/voice_service.dart';
import 'package:karigar/src/features/backend/voice/fallback_text_to_speech.dart';
import 'package:karigar/src/features/backend/voice/sarvam_text_to_speech.dart';
import 'package:karigar/src/features/backend/voice/supabase_voice_transport.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FailingTransport implements SupabaseVoiceTransport {
  final calls = <String>[];

  @override
  Future<Map<String, dynamic>> invoke(
    String function, {
    required Object body,
    Map<String, String>? headers,
  }) async {
    calls.add(function);
    throw StateError('Provider unavailable');
  }

  @override
  Future<bool> supports(String capability) async => false;
}

class _DeviceSpeech implements TextToSpeechService {
  _DeviceSpeech({this.blockFirstAttempt = false});

  final bool blockFirstAttempt;
  final spoken = <String>[];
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
    onProgress?.call('Play started (device)');
    onProgress?.call('Play finished');
  }

  @override
  Future<void> stop() async {}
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
}
