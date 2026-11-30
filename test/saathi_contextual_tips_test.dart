import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/main.dart';
import 'package:karigar/src/core/contracts/contracts.dart';
import 'package:karigar/src/core/market_store.dart';
import 'package:karigar/src/core/repositories/repositories.dart';
import 'package:karigar/src/features/backend/local/local_auth_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _HoldListeningSpeech implements SpeechCaptureService {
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
  Future<bool> supportsLanguage(String languageCode) async => true;

  @override
  Future<void> startListening({
    required String languageCode,
    required void Function(String transcript) onTranscript,
    required void Function(bool listening) onListeningChanged,
    required void Function(String? reason) onError,
  }) async {
    onListeningChanged(true);
  }

  @override
  Future<void> stopListening() async {}

  @override
  Future<void> cancel() async {}
}

void main() {
  testWidgets(
    'contextual tip shows once per step, skips completed steps, opens Explain & ? for current step, and hides in demo/settings',
    (tester) async {
      SharedPreferences.setMockInitialValues({'mode': 'seller'});
      final prefs = await SharedPreferences.getInstance();
      final store = MarketStore(
        prefs,
        isDemo: false,
        authRepository: LocalAuthRepository(
          initialUser: const UserAccount(
            id: 'seller-tip-1',
            email: 'meera@example.com',
            displayName: 'Meera',
          ),
        ),
      );
      addTearDown(store.dispose);

      // Start with no shop -> Step 1 tip appears.
      await tester.binding.setSurfaceSize(const Size(430, 960));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(KarigarApp(store: store));
      await tester.pumpAndSettle();

      expect(find.text('Step 1 · Name your shop'), findsOneWidget);

      // Scroll vertical ListView down slightly to bring buttons above bottom bar.
      await tester.dragFrom(const Offset(215, 200), const Offset(0, -140));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Explain'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Create my new shop Meera Pottery in Jaipur'),
        findsOneWidget,
      );

      // Got it on the Explain sheet dismisses and persists tip_seen_create_shop.
      await tester.tap(find.text('Got it').last);
      await tester.pumpAndSettle();
      expect(prefs.getBool('tip_seen_create_shop'), isTrue);
      expect(find.text('Step 1 · Name your shop'), findsNothing);

      // Once shop is created, Step 2 tip appears (completed Step 1 never re-appears).
      await store.createShop('Meera Pottery', 'Meera');
      await tester.pumpAndSettle();
      expect(find.text('Step 2 · Add your first craft'), findsOneWidget);

      // ? button opens help for the current step (Step 2) only.
      await tester.dragFrom(const Offset(215, 200), const Offset(0, 140));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.help_outline_rounded));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Naya product add karo, kaali mitti ka kulhad'),
        findsOneWidget,
      );
      await tester.tap(find.text('Got it').last);
      await tester.pumpAndSettle();

      // Hide tips switch in settings suppresses Step 2 tip.
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Hide tips'));
      await tester.tap(find.text('Hide tips'));
      await tester.pumpAndSettle();
      expect(store.hideTips, isTrue);

      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.text('Step 2 · Add your first craft'), findsNothing);
    },
  );

  testWidgets('contextual tip stays hidden while voice agent is listening', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'mode': 'seller'});
    final prefs = await SharedPreferences.getInstance();
    final store = MarketStore(
      prefs,
      isDemo: false,
      speechCapture: _HoldListeningSpeech(),
      authRepository: LocalAuthRepository(
        initialUser: const UserAccount(
          id: 'seller-tip-2',
          email: 'meera@example.com',
          displayName: 'Meera',
        ),
      ),
    );
    addTearDown(store.dispose);

    await tester.binding.setSurfaceSize(const Size(430, 960));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(KarigarApp(store: store));
    await tester.pumpAndSettle();

    expect(find.text('Step 1 · Name your shop'), findsOneWidget);

    // Start holding the Studio mic button -> agent enters listening state.
    final gesture = await tester.startGesture(
      tester.getCenter(find.byIcon(Icons.mic_rounded).first),
    );
    await tester.pump(const Duration(milliseconds: 260));

    expect(find.text('Step 1 · Name your shop'), findsNothing);

    await gesture.cancel();
    await tester.pumpAndSettle();
  });

  test('tips are off by default in demo mode', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final demoStore = MarketStore(prefs, isDemo: true);
    addTearDown(demoStore.dispose);
    expect(demoStore.hideTips, isTrue);
  });
}
