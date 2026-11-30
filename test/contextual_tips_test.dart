import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/main.dart';
import 'package:karigar/src/features/backend/local/local_auth_repository.dart';
import 'package:karigar/src/features/backend/local/local_catalog_repository.dart';
import 'package:karigar/src/features/backend/local/local_order_repository.dart';
import 'package:karigar/src/features/backend/local/local_preferences_repository.dart';
import 'package:karigar/src/features/backend/local/local_seller_repository.dart';
import 'package:karigar/src/market.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _HoldSpeechService extends SpeechCaptureService {
  final _listeningCompleter = Completer<void>();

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
    await _listeningCompleter.future;
  }

  @override
  Future<void> stopListening() async {
    if (!_listeningCompleter.isCompleted) _listeningCompleter.complete();
  }

  @override
  Future<void> cancel() async => stopListening();
}

void main() {
  testWidgets(
    'contextual tips are off by default in demo mode and respect Hide tips setting',
    (tester) async {
      SharedPreferences.setMockInitialValues({'mode': 'seller'});
      final prefs = await SharedPreferences.getInstance();
      final store = MarketStore(prefs);
      addTearDown(store.dispose);

      expect(store.hideTips, isTrue);

      await tester.binding.setSurfaceSize(const Size(430, 960));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(KarigarApp(store: store));
      await tester.pumpAndSettle();

      // Tips default off in demo mode.
      expect(find.text('Got it'), findsNothing);
      expect(find.text('Explain'), findsNothing);

      // Toggle Hide tips off from Shop settings tab -> contextual tip appears.
      await tester.tap(find.byIcon(Icons.person_outline));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Hide tips'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hide tips'));
      await tester.pumpAndSettle();

      expect(store.hideTips, isFalse);
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.text('Got it'), findsOneWidget);
      expect(find.text('Explain'), findsOneWidget);
    },
  );

  testWidgets(
    'tip shows once per user, opens Explain text, hides while listening, and skips completed steps',
    (tester) async {
      SharedPreferences.setMockInitialValues({'mode': 'seller'});
      final prefs = await SharedPreferences.getInstance();
      const sellerUser = UserAccount(
        id: 'seller-tip-1',
        displayName: 'Meera',
        authStatus: AuthStatus.authenticated,
        isDemo: false,
        roles: {UserRole.buyer, UserRole.seller},
      );
      final speech = _HoldSpeechService();
      final auth = LocalAuthRepository(initialUser: sellerUser);
      final sellers = LocalSellerRepository();
      final catalog = LocalCatalogRepository(
        preferences: LocalPreferencesRepository(prefs),
      );
      final store = MarketStore(
        prefs,
        isDemo: false,
        authRepository: auth,
        sellerRepository: sellers,
        catalogRepository: catalog,
        orderRepository: LocalOrderRepository(prefs),
        speechCapture: speech,
      );
      addTearDown(store.dispose);

      await tester.binding.setSurfaceSize(const Size(430, 960));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(KarigarApp(store: store));
      await tester.pumpAndSettle();

      // Authenticated user with no shop sees the create_shop contextual tip.
      expect(store.hideTips, isFalse);
      expect(find.text('Step: Create your shop'), findsOneWidget);
      expect(find.text('Got it'), findsOneWidget);
      expect(find.text('Explain'), findsOneWidget);

      // While listening, contextual tip disappears.
      final micFinder = find.byTooltip('Ask the studio').hitTestable().first;
      final gesture = await tester.startGesture(tester.getCenter(micFinder));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Step: Create your shop'), findsNothing);
      await gesture.up();
      await speech.stopListening();
      await tester.pumpAndSettle();

      // Explain opens the explanation + example for the current step.
      await tester.ensureVisible(find.text('Explain'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Explain'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Say your shop name, city, and what you craft.'),
        findsOneWidget,
      );
      expect(
        find.textContaining("Say: 'Meri nayi dukaan banani hai"),
        findsOneWidget,
      );

      // Tapping Got it persists tip_seen_<id> and hides the tip permanently.
      await tester.tap(find.text('Got it').last);
      await tester.pumpAndSettle();
      expect(find.text('Step: Create your shop'), findsNothing);
      expect(prefs.getBool('tip_seen_create_shop_seller-tip-1'), isTrue);

      // Restarting with the same user keeps the tip hidden.
      final restarted = MarketStore(
        prefs,
        isDemo: false,
        authRepository: LocalAuthRepository(initialUser: sellerUser),
        sellerRepository: sellers,
        catalogRepository: LocalCatalogRepository(
          preferences: LocalPreferencesRepository(prefs),
        ),
        orderRepository: LocalOrderRepository(prefs),
      );
      addTearDown(restarted.dispose);
      expect(restarted.isTipSeen('create_shop'), isTrue);

      // Completing a step (creating a shop) advances to add_product and ? opens that step only.
      await restarted.submitVerification(
        shopName: 'Meera Pottery',
        artisanName: 'Meera',
        city: 'Jaipur',
        craft: Category.pottery,
      );
      await tester.pumpWidget(KarigarApp(store: restarted));
      await tester.pumpAndSettle();
      expect(find.text('Step: Create your shop'), findsNothing);
      expect(find.text('Step: Add your first product'), findsOneWidget);

      await tester.tap(
        find.byTooltip('Help for this step').hitTestable().first,
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining(
          "Say: 'Naya product add karo, kaali mitti ka kulhad'",
        ),
        findsOneWidget,
      );
    },
  );
}
