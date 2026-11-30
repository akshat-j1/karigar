import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/l10n/app_localizations.dart';
import 'package:karigar/src/core/contracts/contracts.dart';
import 'package:karigar/src/core/repositories/repositories.dart';
import 'package:karigar/src/core/widgets/push_to_talk.dart';
import 'package:karigar/src/core/widgets/voice_sheet.dart';
import 'package:karigar/src/features/backend/voice/device_speech_service.dart';
import 'package:karigar/src/features/backend/voice/mic_permission_classifier.dart';
import 'package:material_ui/material_ui.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_to_text.dart';

class _FakeSpeechToText extends Fake implements SpeechToText {
  bool ready = true;
  bool nativeHasPermission = true;
  List<LocaleName> availableLocales = const [];
  String? lastLocaleId;
  bool listened = false;
  bool _initialized = false;
  SpeechErrorListener? _cachedOnError;
  SpeechStatusListener? _cachedOnStatus;

  @override
  Future<bool> get hasPermission async => nativeHasPermission;

  @override
  Future<bool> initialize({
    SpeechErrorListener? onError,
    SpeechStatusListener? onStatus,
    debugLogging = false,
    Duration finalTimeout = SpeechToText.defaultFinalTimeout,
    List<SpeechConfigOption>? options,
  }) async {
    if (_initialized) return ready;
    _initialized = true;
    _cachedOnError = onError;
    _cachedOnStatus = onStatus;
    return ready;
  }

  void emitStatus(String status) => _cachedOnStatus?.call(status);
  void emitError(String msg) =>
      _cachedOnError?.call(SpeechRecognitionError(msg, false));

  @override
  Future<List<LocaleName>> locales() async => availableLocales;

  @override
  Future<dynamic> listen({
    SpeechResultListener? onResult,
    Duration? listenFor,
    Duration? pauseFor,
    String? localeId,
    SpeechSoundLevelChange? onSoundLevelChange,
    @Deprecated('Use SpeechListenOptions.cancelOnError instead')
    cancelOnError = false,
    @Deprecated('Use SpeechListenOptions.partialResults instead')
    partialResults = true,
    @Deprecated('Use SpeechListenOptions.onDevice instead') onDevice = false,
    @Deprecated('Use SpeechListenOptions.listenMode instead')
    ListenMode listenMode = ListenMode.confirmation,
    @Deprecated('Use SpeechListenOptions.sampleRate instead') sampleRate = 0,
    SpeechListenOptions? listenOptions,
  }) async {
    listened = true;
    lastLocaleId = listenOptions?.localeId ?? localeId;
    return true;
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> cancel() async {}
}

class _SheetPermissionSpeech
    implements SpeechCaptureService, MicrophonePermissionRequester {
  _SheetPermissionSpeech({
    required this.grantOnRequest,
    this.status = MicrophonePermissionStatus.denied,
  });

  final bool grantOnRequest;
  MicrophonePermissionStatus status;
  MicrophonePermissionStatus? requestResult;
  bool requestedPermission = false;
  bool startedListening = false;

  @override
  SpeechProviderId get providerId => SpeechProviderId.device;

  @override
  Future<SpeechProviderStatus> providerStatus() async => SpeechProviderStatus(
    providerId: providerId,
    isConfigured: true,
    isAvailable: status == MicrophonePermissionStatus.granted,
  );

  @override
  Future<MicrophonePermissionStatus> checkPermission() async => status;

  @override
  Future<MicrophonePermissionStatus> requestPermission() async {
    requestedPermission = true;
    status =
        requestResult ??
        (grantOnRequest
            ? MicrophonePermissionStatus.granted
            : MicrophonePermissionStatus.denied);
    return status;
  }

  @override
  Future<bool> supportsLanguage(String languageCode) async => true;

  @override
  Future<void> startListening({
    required String languageCode,
    required void Function(String transcript) onTranscript,
    required void Function(bool listening) onListeningChanged,
    required void Function(String? reason) onError,
  }) async {
    startedListening = true;
    onListeningChanged(true);
  }

  @override
  Future<void> stopListening() async {}

  @override
  Future<void> cancel() async {}
}

void main() {
  test(
    'DeviceSpeechService on web checks and requests browser mic permission',
    () async {
      final speech = _FakeSpeechToText();
      var browserStatus = MicrophonePermissionStatus.denied;
      var requestCalls = 0;

      final service = DeviceSpeechService(
        speech: speech,
        isWeb: true,
        checkBrowserPermission: () async => browserStatus,
        requestBrowserPermission: () async {
          requestCalls += 1;
          browserStatus = MicrophonePermissionStatus.granted;
          return browserStatus;
        },
      );

      expect(
        await service.checkPermission(),
        MicrophonePermissionStatus.denied,
      );
      expect(
        await service.requestPermission(),
        MicrophonePermissionStatus.granted,
      );
      expect(requestCalls, 1);
      expect(
        await service.checkPermission(),
        MicrophonePermissionStatus.granted,
      );
    },
  );

  test('DeviceSpeechService on web falls back to language locale when locales() is empty and requests permission before listening', () async {
    final speech = _FakeSpeechToText()..availableLocales = const [];
    var browserStatus = MicrophonePermissionStatus.denied;
    var requestCalls = 0;
    String? error;

    final service = DeviceSpeechService(
      speech: speech,
      isWeb: true,
      checkBrowserPermission: () async => browserStatus,
      requestBrowserPermission: () async {
        requestCalls += 1;
        browserStatus = MicrophonePermissionStatus.granted;
        return browserStatus;
      },
    );

    await service.startListening(
      languageCode: 'hi',
      onTranscript: (_) {},
      onListeningChanged: (_) {},
      onError: (reason) => error = reason,
    );

    expect(requestCalls, 1);
    expect(error, isNull);
    expect(speech.listened, isTrue);
    expect(speech.lastLocaleId, 'hi-IN');
  });

  test('DeviceSpeechService on web reports permission_denied when browser rejects mic', () async {
    final speech = _FakeSpeechToText();
    String? error;

    final service = DeviceSpeechService(
      speech: speech,
      isWeb: true,
      checkBrowserPermission: () async => MicrophonePermissionStatus.denied,
      requestBrowserPermission: () async => MicrophonePermissionStatus.denied,
    );

    await service.startListening(
      languageCode: 'en',
      onTranscript: (_) {},
      onListeningChanged: (_) {},
      onError: (reason) => error = reason,
    );

    expect(error, 'permission_denied');
    expect(speech.listened, isFalse);
  });

  testWidgets(
    'VoiceSheet Use microphone requests permission and starts listening when granted',
    (tester) async {
      final speech = _SheetPermissionSpeech(grantOnRequest: true);

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => openVoiceInputSheet(
                  context,
                  speechService: speech,
                  languageCode: 'en',
                  hint: 'Command',
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mic'));
      await tester.pumpAndSettle();

      expect(speech.requestedPermission, isTrue);
      expect(speech.startedListening, isTrue);
    },
  );

  testWidgets(
    'VoiceSheet Mic button shows permission error when browser denies mic',
    (tester) async {
      final speech = _SheetPermissionSpeech(grantOnRequest: false);

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => openVoiceInputSheet(
                  context,
                  speechService: speech,
                  languageCode: 'en',
                  hint: 'Command',
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mic'));
      await tester.pumpAndSettle();

      expect(speech.requestedPermission, isTrue);
      expect(speech.startedListening, isFalse);
      expect(
        find.text(
          'Speech is unavailable. Check your microphone permission and speech language, or type below.',
        ),
        findsOneWidget,
      );
    },
  );

  test('classifyMicrophoneException maps busy, missing hardware, insecure web, and unknown errors', () {
    expect(
      classifyMicrophoneException(
        StateError('NotReadableError: Could not start audio source'),
        StackTrace.current,
        source: 'test',
      ),
      MicrophonePermissionStatus.busyOtherApp,
    );
    expect(
      classifyMicrophoneException(
        StateError('NotFoundError: Requested device not found'),
        StackTrace.current,
        source: 'test',
      ),
      MicrophonePermissionStatus.unavailableNoHardware,
    );
    expect(
      classifyMicrophoneException(
        StateError('mediaDevices is undefined'),
        StackTrace.current,
        source: 'test',
        isWeb: true,
        isSecureContext: false,
      ),
      MicrophonePermissionStatus.insecureContextWeb,
    );
    expect(
      classifyMicrophoneException(
        StateError('unexpected codec init'),
        StackTrace.current,
        source: 'test',
      ),
      MicrophonePermissionStatus.unknown,
    );
  });

  testWidgets(
    'VoiceSheet permanentlyDenied shows Open settings and recovers when granted',
    (tester) async {
      final speech = _SheetPermissionSpeech(
        grantOnRequest: false,
        status: MicrophonePermissionStatus.permanentlyDenied,
      );
      var settingsOpened = false;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => openVoiceInputSheet(
                  context,
                  speechService: speech,
                  languageCode: 'en',
                  hint: 'Command',
                  openSettings: () async {
                    settingsOpened = true;
                    speech.status = MicrophonePermissionStatus.granted;
                    return true;
                  },
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mic'));
      await tester.pumpAndSettle();

      expect(find.text('Open settings'), findsOneWidget);
      await tester.tap(find.text('Open settings'));
      await tester.pumpAndSettle();
      expect(settingsOpened, isTrue);

      await tester.tap(find.text('Mic'));
      await tester.pumpAndSettle();
      expect(speech.startedListening, isTrue);
    },
  );

  testWidgets(
    'VoiceSheet surfaces distinct messages for insecureContextWeb, unavailableNoHardware, and busyOtherApp while typed input stays active',
    (tester) async {
      final speech = _SheetPermissionSpeech(
        grantOnRequest: false,
        status: MicrophonePermissionStatus.insecureContextWeb,
      );

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => openVoiceInputSheet(
                  context,
                  speechService: speech,
                  languageCode: 'en',
                  hint: 'Command',
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mic'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Open the HTTPS link or use the Android app. You can also type below.',
        ),
        findsOneWidget,
      );

      speech.status = MicrophonePermissionStatus.unavailableNoHardware;
      speech.requestResult = MicrophonePermissionStatus.unavailableNoHardware;
      await tester.tap(find.text('Mic'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'No working microphone is available on this device. Type below instead.',
        ),
        findsOneWidget,
      );

      speech.status = MicrophonePermissionStatus.busyOtherApp;
      speech.requestResult = MicrophonePermissionStatus.busyOtherApp;
      await tester.tap(find.text('Mic'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Another app is using the microphone. Close it and try again, or type below.',
        ),
        findsOneWidget,
      );
      expect(find.byType(TextField), findsOneWidget);
    },
  );

  testWidgets(
    'PushToTalkController shows Open settings on permanentlyDenied and recovers after granting',
    (tester) async {
      final speech = _SheetPermissionSpeech(
        grantOnRequest: false,
        status: MicrophonePermissionStatus.permanentlyDenied,
      );
      var settingsOpened = false;
      PushToTalkController? controller;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  controller = PushToTalkController(
                    context: context,
                    speechService: speech,
                    languageCode: 'en',
                    onResult: (_) async {},
                    openSettings: () async {
                      settingsOpened = true;
                      speech.status = MicrophonePermissionStatus.granted;
                      return true;
                    },
                  );
                  controller!.startHold();
                },
                child: const Text('Hold'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Hold'));
      await tester.pumpAndSettle();

      expect(find.text('Open settings'), findsOneWidget);
      await tester.tap(find.text('Open settings'));
      await tester.pumpAndSettle();
      expect(settingsOpened, isTrue);

      await tester.tap(find.text('Hold'));
      await tester.pump();
      expect(speech.startedListening, isTrue);
      controller?.dispose();
    },
  );

  test('DeviceSpeechService keeps status and error listeners after requestPermission and supportsLanguage', () async {
    final speech = _FakeSpeechToText()
      ..availableLocales = [LocaleName('en_IN', 'English India')];
    final service = DeviceSpeechService(
      speech: speech,
      isWeb: false,
      requestNativePermission: () async => MicrophonePermissionStatus.granted,
    );

    expect(
      await service.requestPermission(),
      MicrophonePermissionStatus.granted,
    );
    expect(await service.supportsLanguage('en'), isTrue);

    final listeningEvents = <bool>[];
    final errorEvents = <String?>[];
    await service.startListening(
      languageCode: 'en',
      onTranscript: (_) {},
      onListeningChanged: listeningEvents.add,
      onError: errorEvents.add,
    );

    speech.emitStatus('listening');
    speech.emitError('error_busy');
    expect(listeningEvents, [true]);
    expect(errorEvents, ['busy_other_app']);
  });
}
