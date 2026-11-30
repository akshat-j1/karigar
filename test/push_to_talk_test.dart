import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/l10n/app_localizations.dart';
import 'package:karigar/src/core/contracts/contracts.dart';
import 'package:karigar/src/core/repositories/repositories.dart';
import 'package:karigar/src/core/theme/design.dart';
import 'package:karigar/src/core/widgets/push_to_talk.dart';
import 'package:material_ui/material_ui.dart';

class _FakeHoldSpeechService
    implements SpeechCaptureService, MicrophonePermissionRequester {
  _FakeHoldSpeechService({
    this.permission = MicrophonePermissionStatus.granted,
  });

  MicrophonePermissionStatus permission;
  bool requestedPermission = false;
  bool started = false;
  bool stopped = false;
  int cancelled = 0;
  void Function(String)? _onTranscript;
  void Function(bool)? _onListeningChanged;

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
  Future<bool> supportsLanguage(String languageCode) async => true;

  @override
  Future<MicrophonePermissionStatus> checkPermission() async => permission;

  @override
  Future<MicrophonePermissionStatus> requestPermission() async {
    requestedPermission = true;
    permission = MicrophonePermissionStatus.granted;
    return permission;
  }

  @override
  Future<void> startListening({
    required String languageCode,
    required void Function(String transcript) onTranscript,
    required void Function(bool listening) onListeningChanged,
    required void Function(String? reason) onError,
  }) async {
    started = true;
    _onTranscript = onTranscript;
    _onListeningChanged = onListeningChanged;
    onListeningChanged(true);
  }

  @override
  Future<void> stopListening() async {
    stopped = true;
    _onTranscript?.call('Show handmade terracotta pots');
    _onListeningChanged?.call(false);
  }

  @override
  Future<void> cancel() async => cancelled++;
}

class _SlowAsyncSpeechService extends _FakeHoldSpeechService {
  Completer<MicrophonePermissionStatus>? permissionCompleter;
  bool emitOnStop = true;

  @override
  Future<MicrophonePermissionStatus> checkPermission() {
    if (permissionCompleter != null) return permissionCompleter!.future;
    return super.checkPermission();
  }

  @override
  Future<void> stopListening() async {
    stopped = true;
    if (emitOnStop) {
      await super.stopListening();
    }
  }

  void completeDelayedResult(String text) {
    _onTranscript?.call(text);
    _onListeningChanged?.call(false);
  }
}

void main() {
  testWidgets(
    'double start is ignored and backgrounding cancels an active hold',
    (tester) async {
      final speech = _FakeHoldSpeechService();
      final states = <VoiceSessionState>[];
      var submitted = false;
      late PushToTalkController controller;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) {
              controller = PushToTalkController(
                context: context,
                speechService: speech,
                languageCode: 'en',
                onStateChanged: states.add,
                onResult: (_) async {
                  submitted = true;
                },
              );
              return const Scaffold();
            },
          ),
        ),
      );
      addTearDown(() {
        controller.dispose();
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
      });
      await Future.wait([controller.startHold(), controller.startHold()]);
      await tester.pump();
      expect(states, [VoiceSessionState.listening]);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      expect(controller.isActive, isFalse);
      expect(speech.cancelled, 1);
      expect(states.last, VoiceSessionState.idle);
      await controller.endHold();
      expect(submitted, isFalse);
    },
  );

  testWidgets(
    'long-press mic starts capture, release shows preview, confirm submits result',
    (tester) async {
      final speech = _FakeHoldSpeechService();
      VoiceSheetResult? capturedResult;
      var tapped = false;
      PushToTalkController? controller;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: const SizedBox.expand(),
              bottomNavigationBar: MarketBottomBar(
                voiceTooltip: 'Hold to speak',
                onVoice: () => tapped = true,
                onVoiceLongPressStart: () {
                  controller = PushToTalkController(
                    context: context,
                    speechService: speech,
                    languageCode: 'en',
                    onResult: (result) async => capturedResult = result,
                  );
                  controller!.startHold();
                },
                onVoiceLongPressEnd: () => controller?.endHold(),
                actions: [
                  MarketBottomAction(
                    label: 'Home',
                    icon: Icons.home_outlined,
                    selectedIcon: Icons.home_rounded,
                    onTap: () {},
                  ),
                  MarketBottomAction(
                    label: 'Saved',
                    icon: Icons.explore_outlined,
                    selectedIcon: Icons.explore,
                    onTap: () {},
                  ),
                  MarketBottomAction(
                    label: 'Studio',
                    icon: Icons.add_business_outlined,
                    selectedIcon: Icons.add_business,
                    onTap: () {},
                  ),
                  MarketBottomAction(
                    label: 'Profile',
                    icon: Icons.person_outline,
                    selectedIcon: Icons.person,
                    onTap: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      final micFinder = find.byIcon(Icons.mic_rounded);
      final gesture = await tester.startGesture(tester.getCenter(micFinder));
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));

      expect(speech.started, isTrue);
      expect(tapped, isFalse);
      expect(find.text('Listening… Release to preview'), findsOneWidget);

      await gesture.up();
      await tester.pumpAndSettle();

      expect(speech.stopped, isTrue);
      expect(find.text('You said'), findsOneWidget);
      expect(find.text('Show handmade terracotta pots'), findsOneWidget);

      await tester.tap(find.text('Send'));
      await tester.pumpAndSettle();

      expect(capturedResult?.transcript, 'Show handmade terracotta pots');
      expect(capturedResult?.source, VoiceInputSource.microphone);
      controller?.dispose();
    },
  );

  testWidgets('single tap on mic still triggers typed/touch fallback', (
    tester,
  ) async {
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: const SizedBox.expand(),
          bottomNavigationBar: MarketBottomBar(
            voiceTooltip: 'Hold to speak',
            onVoice: () => tapped = true,
            onVoiceLongPressStart: () {},
            onVoiceLongPressEnd: () {},
            actions: [
              MarketBottomAction(
                label: 'Home',
                icon: Icons.home_outlined,
                selectedIcon: Icons.home_rounded,
                onTap: () {},
              ),
              MarketBottomAction(
                label: 'Saved',
                icon: Icons.explore_outlined,
                selectedIcon: Icons.explore,
                onTap: () {},
              ),
              MarketBottomAction(
                label: 'Studio',
                icon: Icons.add_business_outlined,
                selectedIcon: Icons.add_business,
                onTap: () {},
              ),
              MarketBottomAction(
                label: 'Profile',
                icon: Icons.person_outline,
                selectedIcon: Icons.person,
                onTap: () {},
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.mic_rounded));
    await tester.pumpAndSettle();

    expect(tapped, isTrue);
  });

  testWidgets(
    'denied permission shows Allow Permission popup and requests access',
    (tester) async {
      final speech = _FakeHoldSpeechService(
        permission: MicrophonePermissionStatus.denied,
      );
      PushToTalkController? controller;
      String? notice;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: const SizedBox.expand(),
              bottomNavigationBar: MarketBottomBar(
                voiceTooltip: 'Hold to speak',
                onVoice: () {},
                onVoiceLongPressStart: () {
                  controller = PushToTalkController(
                    context: context,
                    speechService: speech,
                    languageCode: 'en',
                    onErrorMessage: (m) => notice = m,
                    onResult: (_) async {},
                  );
                  controller!.startHold();
                },
                onVoiceLongPressEnd: () => controller?.endHold(),
                actions: [
                  MarketBottomAction(
                    label: 'Home',
                    icon: Icons.home_outlined,
                    selectedIcon: Icons.home_rounded,
                    onTap: () {},
                  ),
                  MarketBottomAction(
                    label: 'Saved',
                    icon: Icons.explore_outlined,
                    selectedIcon: Icons.explore,
                    onTap: () {},
                  ),
                  MarketBottomAction(
                    label: 'Studio',
                    icon: Icons.add_business_outlined,
                    selectedIcon: Icons.add_business,
                    onTap: () {},
                  ),
                  MarketBottomAction(
                    label: 'Profile',
                    icon: Icons.person_outline,
                    selectedIcon: Icons.person,
                    onTap: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.byIcon(Icons.mic_rounded)),
      );
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(find.text('Allow Microphone Permission'), findsOneWidget);
      expect(speech.started, isFalse);

      await tester.tap(find.text('Allow Permission'));
      await tester.pumpAndSettle();

      expect(speech.requestedPermission, isTrue);
      expect(notice, 'Microphone enabled! Hold the mic button to speak.');
      controller?.dispose();
    },
  );

  testWidgets(
    'early release during checkPermission completes without timeout and late dispose is safe',
    (tester) async {
      final speech = _SlowAsyncSpeechService()
        ..permissionCompleter = Completer<MicrophonePermissionStatus>();
      PushToTalkController? controller;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) {
              controller = PushToTalkController(
                context: context,
                speechService: speech,
                languageCode: 'en',
                onResult: (_) async {},
              );
              return const Scaffold(body: SizedBox.expand());
            },
          ),
        ),
      );

      final startFuture = controller!.startHold();
      await tester.pump();
      final endFuture = controller!.endHold();
      speech.permissionCompleter!.complete(MicrophonePermissionStatus.granted);
      await Future.wait([startFuture, endFuture]);
      await tester.pump();

      expect(speech.started, isFalse);
      controller!.dispose();
    },
  );

  testWidgets(
    'delayed transcript delivered after stopListening is preserved and dispose while listening does not throw',
    (tester) async {
      final speech = _SlowAsyncSpeechService()..emitOnStop = false;
      VoiceSheetResult? capturedResult;
      PushToTalkController? controller;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) {
              controller = PushToTalkController(
                context: context,
                speechService: speech,
                languageCode: 'en',
                onResult: (result) async => capturedResult = result,
              );
              return const Scaffold(body: SizedBox.expand());
            },
          ),
        ),
      );

      await controller!.startHold();
      final endFuture = controller!.endHold();
      await tester.pump();

      speech.completeDelayedResult('Orders dikhao');
      await tester.pumpAndSettle();

      expect(find.text('Orders dikhao'), findsOneWidget);
      await tester.tap(find.text('Send'));
      await endFuture;
      await tester.pumpAndSettle();
      expect(capturedResult?.transcript, 'Orders dikhao');

      // Dispose while active listening must not throw on trailing callbacks.
      await controller!.startHold();
      controller!.dispose();
      speech.completeDelayedResult('trailing words');
    },
  );
}
