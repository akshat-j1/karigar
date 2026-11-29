import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/l10n/app_localizations.dart';
import 'package:karigar/main.dart';
import 'package:karigar/src/core/widgets/voice_sheet.dart';
import 'package:karigar/src/features/backend/local/local_preferences_repository.dart';
import 'package:karigar/src/features/backend/voice/device_speech_service.dart';
import 'package:karigar/src/features/seller/seller_onboarding.dart';
import 'package:karigar/src/market.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('migrates legacy hindi bool and persists explicit language_code including Marathi', () async {
    SharedPreferences.setMockInitialValues({'hindi': true});
    final prefs = await SharedPreferences.getInstance();
    final repo = LocalPreferencesRepository(prefs);

    expect(repo.languageCode, 'hi');
    expect(repo.isHindi, isTrue);

    final store = MarketStore(prefs, preferencesRepository: repo);
    addTearDown(store.dispose);
    expect(store.languageCode, 'hi');
    expect(store.locale, const Locale('hi'));

    await store.setLanguageCode('mr');
    expect(prefs.getString('language_code'), 'mr');
    expect(prefs.getBool('hindi'), isFalse);
    expect(store.locale, const Locale('mr'));

    final restored = MarketStore(prefs);
    addTearDown(restored.dispose);
    expect(restored.languageCode, 'mr');
    expect(restored.locale, const Locale('mr'));

    await store.setLanguageCode('en');
    expect(prefs.getString('language_code'), 'en');
    expect(prefs.getBool('hindi'), isFalse);

    await store.setLanguageCode('zz');
    expect(store.languageCode, 'en');
  });

  test('capability matrix exposes Marathi UI beta and disables unverified voice paths', () {
    expect(LanguageCapabilities.supportsVoiceCapture('en'), isTrue);
    expect(LanguageCapabilities.supportsVoiceCapture('hi'), isTrue);
    expect(LanguageCapabilities.supportsAiAssistant('en'), isTrue);
    expect(LanguageCapabilities.supportsAiAssistant('hi'), isTrue);
    expect(
      LanguageCapabilities.supportedUiLocales,
      contains(const Locale('mr')),
    );
    expect(LanguageCapabilities.registryEntry('mr')?.isBeta, isTrue);
    expect(rupees(124900, languageCode: 'mr'), '₹1,24,900');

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
    'selecting Marathi renders Devanagari Marathi UI, formats INR, persists, and disables mic',
    (tester) async {
      SharedPreferences.setMockInitialValues({'mode': 'buyer'});
      final prefs = await SharedPreferences.getInstance();
      final store = MarketStore(prefs);
      addTearDown(store.dispose);

      await tester.binding.setSurfaceSize(const Size(430, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(KarigarApp(store: store));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Language'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('मराठी'));
      await tester.pumpAndSettle();

      expect(store.languageCode, 'mr');
      expect(find.text('हस्तकला बाजार'), findsOneWidget);
      expect(find.text('बाजार पहा'), findsOneWidget);

      await tester.tap(find.byTooltip('आवाजाने शोधा').hitTestable().first);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'या भाषेसाठी मायक्रोफोन आवाज इनपुट अद्याप उपलब्ध नाही. तुम्ही खाली आदेश टाइप करू शकता.',
        ),
        findsOneWidget,
      );
      expect(find.text('🎙 साथी माइक (Sarvam)'), findsNothing);
    },
  );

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
      expect(find.text('🎙 Saathi mic (Sarvam)'), findsNothing);

      await tester.enterText(find.byType(TextField), 'diya');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('🎙 Saathi mic (Sarvam)'), findsNothing);
    },
  );

  testWidgets(
    'SellerOnboarding hides microphone buttons in Marathi while keeping typed verification active',
    (tester) async {
      SharedPreferences.setMockInitialValues({'language_code': 'mr'});
      final prefs = await SharedPreferences.getInstance();
      final store = MarketStore(prefs);
      addTearDown(store.dispose);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('mr'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: LanguageCapabilities.supportedUiLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showSellerOnboarding(context, store),
                child: const Text('Start'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.mic_none), findsNothing);
      expect(find.byType(TextField), findsOneWidget);
    },
  );
}
