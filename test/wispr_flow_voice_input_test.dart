import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/l10n/app_localizations.dart';
import 'package:karigar/main.dart';
import 'package:karigar/src/core/widgets/voice_sheet.dart';
import 'package:karigar/src/features/backend/voice/local_voice_assistant.dart';
import 'package:karigar/src/features/backend/voice/supabase_voice_assistant.dart';
import 'package:karigar/src/market.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubMicSpeechService implements SpeechCaptureService {
  _StubMicSpeechService(this.transcript);

  final String transcript;

  @override
  SpeechProviderId get providerId => SpeechProviderId.sarvam;

  @override
  Future<SpeechProviderStatus> providerStatus() async =>
      const SpeechProviderStatus(
        providerId: SpeechProviderId.sarvam,
        isConfigured: true,
        isAvailable: true,
      );

  @override
  Future<MicrophonePermissionStatus> checkPermission() async =>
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
    onListeningChanged(true);
    onTranscript(transcript);
    onListeningChanged(false);
  }

  @override
  Future<void> stopListening() async {}

  @override
  Future<void> cancel() async {}
}

class _FlowPipelineAssistant extends LocalVoiceAssistant {
  final List<VoiceCommand> commands = [];
  final List<String> confirmedIds = [];

  @override
  Future<VoiceResponse> processCommand(
    VoiceCommand command, {
    int todayOrderCount = 0,
  }) async {
    commands.add(command);
    final revised = command.replaceTranscript;
    final id = revised ? 'action-revised' : 'action-initial';
    return voiceResponseFromJson({
      'kind': 'confirmation',
      'intent': 'createProduct',
      'pendingActionId': id,
      'conversationToken': id,
      'simpleMode': false,
      'slots': {
        'name': revised ? 'हाथ से बना मिट्टी का दीया' : 'मिट्टी का दीया',
        'category': 'pottery',
        'price': 350,
      },
    });
  }

  @override
  Future<VoiceResponse> submitConfirmation({
    required String pendingActionId,
    required bool confirmed,
    String? conversationToken,
  }) async {
    if (confirmed) confirmedIds.add(pendingActionId);
    return voiceResponseFromJson({
      'kind': 'confirmationReply',
      'intent': 'createProduct',
    });
  }
}

void main() {
  testWidgets(
    'VoiceSheet shows both equal paths and configures a Hindi/Hinglish IME-friendly multiline field',
    (tester) async {
      VoiceSheetResult? captured;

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
                onPressed: () async {
                  captured = await openVoiceInputSheet(
                    context,
                    speechService: _StubMicSpeechService('आज कितने ऑर्डर आए?'),
                    languageCode: 'en',
                    hint: 'Command',
                    config: const VoiceSessionConfig(autoFocusTypedInput: true),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('🎙 Saathi mic (Sarvam)'), findsOneWidget);
      expect(
        find.text('⌨️ Dictate with Wispr Flow / keyboard'),
        findsOneWidget,
      );

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.autofocus, isTrue);
      expect(field.keyboardType, TextInputType.multiline);
      expect(field.textInputAction, TextInputAction.send);
      expect(field.minLines, 3);
      expect(field.maxLines, 5);
      expect(field.autocorrect, isFalse);
      expect(field.enableSuggestions, isFalse);
      expect(field.textCapitalization, TextCapitalization.none);
      expect(field.autofillHints, isNull);

      await tester.tap(find.text('⌨️ Dictate with Wispr Flow / keyboard'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField),
        'mitti ka diya 350 rupaye\nstock 5',
      );
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(captured?.transcript, 'mitti ka diya 350 rupaye\nstock 5');
      expect(captured?.source, VoiceInputSource.typed);
    },
  );

  testWidgets(
    'typed and Flow dictation path auto-submits only after the configured pause',
    (tester) async {
      VoiceSheetResult? captured;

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
                onPressed: () async {
                  captured = await openVoiceInputSheet(
                    context,
                    speechService: _StubMicSpeechService('ignored'),
                    languageCode: 'en',
                    hint: 'Command',
                    config: const VoiceSessionConfig(
                      autoSubmitOnPause: true,
                      dictationPauseDuration: Duration(milliseconds: 500),
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'aaj kitne');
      await tester.pump(const Duration(milliseconds: 300));
      expect(captured, isNull);

      // Continuing dictation resets the pause timer.
      await tester.enterText(find.byType(TextField), 'aaj kitne orders');
      await tester.pump(const Duration(milliseconds: 300));
      expect(captured, isNull);

      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(captured?.transcript, 'aaj kitne orders');
      expect(captured?.source, VoiceInputSource.typed);
    },
  );

  testWidgets(
    'in-sheet auto-send toggle enables and disables pause submission and mic preserves microphone source',
    (tester) async {
      VoiceSheetResult? captured;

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
                onPressed: () async {
                  captured = await openVoiceInputSheet(
                    context,
                    speechService: _StubMicSpeechService('आज कितने ऑर्डर आए?'),
                    languageCode: 'en',
                    hint: 'Command',
                    config: const VoiceSessionConfig(
                      dictationPauseDuration: Duration(milliseconds: 400),
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      // Toggle auto-send on inside the sheet, then test pausing submits.
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(Switch));
      await tester.pump();
      await tester.enterText(find.byType(TextField), 'show orders');
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();
      expect(captured?.transcript, 'show orders');
      expect(captured?.source, VoiceInputSource.typed);

      // Re-open and use Saathi mic path; source must stay microphone.
      captured = null;
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('🎙 Saathi mic (Sarvam)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(captured?.transcript, 'आज कितने ऑर्डर आए?');
      expect(captured?.source, VoiceInputSource.microphone);
    },
  );

  testWidgets(
    'dictated seller command uses typed_or_flow pipeline and preserves editable transcript before confirmation',
    (tester) async {
      SharedPreferences.setMockInitialValues({'mode': 'seller'});
      final prefs = await SharedPreferences.getInstance();
      final assistant = _FlowPipelineAssistant();
      final store = MarketStore(prefs, voiceAssistant: assistant);
      addTearDown(store.dispose);

      await tester.binding.setSurfaceSize(const Size(430, 960));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(KarigarApp(store: store));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Ask the studio').hitTestable().first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('⌨️ Dictate with Wispr Flow / keyboard'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'naya diya 350 rupaye');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(assistant.commands.last.source, VoiceInputSource.typed);
      expect(find.text('Review voice action'), findsOneWidget);
      expect(assistant.confirmedIds, isEmpty);

      // Edit the transcript directly in the confirmation dialog.
      final transcriptField = find.widgetWithText(TextField, 'Transcript');
      await tester.enterText(
        transcriptField,
        'हाथ से बना मिट्टी का दीया 350 रुपये',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Review changes'));
      await tester.pumpAndSettle();

      expect(assistant.commands.last.replaceTranscript, isTrue);
      expect(
        assistant.commands.last.rawText,
        'हाथ से बना मिट्टी का दीया 350 रुपये',
      );
      expect(assistant.commands.last.source, VoiceInputSource.typed);
      expect(find.text('हाथ से बना मिट्टी का दीया'), findsOneWidget);

      await tester.tap(find.text('Confirm and save'));
      await tester.pumpAndSettle();

      expect(assistant.confirmedIds, ['action-revised']);
      expect(find.text('Saved for review.'), findsOneWidget);
    },
  );
}
