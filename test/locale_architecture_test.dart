import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/l10n/app_localizations.dart';
import 'package:karigar/src/core/widgets/voice_sheet.dart';
import 'package:karigar/src/features/backend/local/local_preferences_repository.dart';
import 'package:karigar/src/features/backend/voice/device_speech_service.dart';
import 'package:karigar/src/market.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'migrates legacy hindi bool and persists explicit language_code',
    () async {
      SharedPreferences.setMockInitialValues({'hindi': true});
      final prefs = await SharedPreferences.getInstance();
      final repo = LocalPreferencesRepository(prefs);

      expect(repo.languageCode, 'hi');
      expect(repo.isHindi, isTrue);

      final store = MarketStore(prefs, preferencesRepository: repo);
      addTearDown(store.dispose);
      expect(store.languageCode, 'hi');
      expect(store.locale, const Locale('hi'));

      await store.setLanguageCode('en');
      expect(prefs.getString('language_code'), 'en');
      expect(prefs.getBool('hindi'), isFalse);

      await store.setLanguageCode('zz');
      expect(store.languageCode, 'en');
    },
  );

  test('capability matrix disables unverified voice paths honestly', () {
    expect(LanguageCapabilities.supportsVoiceCapture('en'), isTrue);
    expect(LanguageCapabilities.supportsVoiceCapture('hi'), isTrue);
    expect(LanguageCapabilities.supportsAiAssistant('en'), isTrue);
    expect(LanguageCapabilities.supportsAiAssistant('hi'), isTrue);

    for (final code in ['mr', 'kn', 'ta', 'te', 'bn', 'gu', 'ml']) {
      final entry = LanguageCapabilities.registryEntry(code)!;
      expect(entry.speechToTextSupport, CapabilitySupport.planned);
      expect(entry.aiResponseSupport, CapabilitySupport.planned);
      expect(
        entry.textToSpeechSupport,
        anyOf(CapabilitySupport.planned, CapabilitySupport.unavailable),
      );
      expect(LanguageCapabilities.supportsVoiceCapture(code), isFalse);
      expect(LanguageCapabilities.supportsTextToSpeech(code), isFalse);
    }
  });

  testWidgets(
    'VoiceSheet disables microphone and preserves typed path when voice is unsupported',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => openVoiceSheet(
                  context,
                  speechService: DeviceSpeechService(),
                  languageCode: 'kn',
                  hint: 'Type here',
                  config: const VoiceSessionConfig(handsFreeEnabled: true),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Microphone speech input is not available for this language yet. You can type your command below.',
        ),
        findsOneWidget,
      );
      expect(find.text('Use microphone'), findsNothing);

      await tester.enterText(find.byType(TextField), 'diya');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Use microphone'), findsNothing);
    },
  );
}
