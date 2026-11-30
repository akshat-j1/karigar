import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/main.dart';
import 'package:karigar/src/market.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FailingSpeechService implements SpeechCaptureService {
  _FailingSpeechService({this.failure = 'permission_denied'});

  final String failure;

  @override
  SpeechProviderId get providerId => SpeechProviderId.device;

  @override
  Future<SpeechProviderStatus> providerStatus() async =>
      const SpeechProviderStatus(
        providerId: SpeechProviderId.device,
        isConfigured: true,
        isAvailable: false,
        disabledReason: 'Microphone permission denied',
      );

  @override
  Future<void> cancel() async {}

  @override
  Future<MicrophonePermissionStatus> checkPermission() async =>
      MicrophonePermissionStatus.denied;

  @override
  Future<void> startListening({
    required String languageCode,
    required void Function(String transcript) onTranscript,
    required void Function(bool listening) onListeningChanged,
    required void Function(String? reason) onError,
  }) async {
    onError(failure);
  }

  @override
  Future<void> stopListening() async {}

  @override
  Future<bool> supportsLanguage(String languageCode) async => false;
}

class _FailingOrderRepository implements OrderRepository {
  @override
  List<Order> get cachedOrders => const [];

  @override
  Future<List<Order>> listOrdersForBuyer(String buyerUserId) async => const [];

  @override
  Future<List<Order>> listOrdersForShop(String shopId) async => const [];

  @override
  Future<Order> placeCartOrder({
    required String buyerUserId,
    required Cart cart,
    DateTime? now,
  }) {
    throw StateError('Simulated storage failure');
  }

  @override
  Future<Order> placeSingleProductOrder({
    required String buyerUserId,
    required Product product,
    int quantity = 1,
    DateTime? now,
  }) {
    throw StateError('Simulated storage failure');
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('invalid persisted mode safely opens Welcome screen', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'mode': 'invalid_mode'});
    final prefs = await SharedPreferences.getInstance();
    final store = MarketStore(prefs);

    await tester.binding.setSurfaceSize(const Size(430, 960));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(KarigarApp(store: store));
    await tester.pumpAndSettle();

    expect(find.text('I want to explore'), findsOneWidget);
    expect(find.text('I want to sell'), findsOneWidget);
  });

  testWidgets('buyer search, category filter, and saved items persist', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'mode': 'buyer'});
    final prefs = await SharedPreferences.getInstance();
    final store = MarketStore(prefs);

    await tester.binding.setSurfaceSize(const Size(430, 960));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(KarigarApp(store: store));
    await tester.pumpAndSettle();

    await _tap(tester, find.byTooltip('Save').first);
    await _tap(tester, find.text('Textiles'));
    expect(find.text('Woven sari'), findsOneWidget);
    expect(find.text('Clay diya set'), findsNothing);

    await _tap(tester, find.text('All crafts'));
    await tester.enterText(find.byType(TextField), 'diya');
    await tester.pumpAndSettle();
    expect(find.text('Clay diya set'), findsOneWidget);
    expect(find.text('Woven sari'), findsNothing);

    await _tap(tester, find.text('Saved'));
    expect(find.text('Clay diya set'), findsOneWidget);

    final restored = MarketStore(prefs);
    expect(restored.isSaved(restored.publicCatalog.first), isTrue);
  });

  testWidgets('buyer category cards only offer supported filters', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'mode': 'buyer'});
    final prefs = await SharedPreferences.getInstance();
    await tester.binding.setSurfaceSize(const Size(430, 960));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(KarigarApp(store: MarketStore(prefs)));
    await tester.pumpAndSettle();

    expect(find.text('Handloom'), findsNothing);
    expect(find.text('Art'), findsNothing);
    await _tap(tester, find.text('Home decor'));
    expect(find.text('Clay diya set'), findsNothing);
    expect(find.text('Woven sari'), findsNothing);
  });

  testWidgets('checkout failure shows localized error message', (tester) async {
    SharedPreferences.setMockInitialValues({'mode': 'buyer'});
    final prefs = await SharedPreferences.getInstance();
    final store = MarketStore(
      prefs,
      orderRepository: _FailingOrderRepository(),
    );

    await tester.binding.setSurfaceSize(const Size(430, 960));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(KarigarApp(store: store));
    await tester.pumpAndSettle();

    await _tap(tester, find.text('Clay diya set'));
    await _tap(tester, find.text('Demo checkout'));
    await _tap(tester, find.text('Place order'));

    expect(find.text('Could not save the order. Try again.'), findsOneWidget);
    expect(store.lastError, isNotNull);
  });

  testWidgets('seller voice errors fall back cleanly to typed commands', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'mode': 'seller'});
    final prefs = await SharedPreferences.getInstance();
    final store = MarketStore(prefs, speechCapture: _FailingSpeechService());

    await tester.binding.setSurfaceSize(const Size(430, 960));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(KarigarApp(store: store));
    await tester.pumpAndSettle();

    await _tap(tester, find.byTooltip('Ask the studio').hitTestable().first);
    await _tap(tester, find.text('Mic'));
    expect(
      find.text(
        'Speech is unavailable. Check your microphone permission and speech language, or type below.',
      ),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField), 'show orders');
    await _tap(tester, find.text('Continue'));

    expect(find.text('Demo orders'), findsOneWidget);

    await _tap(tester, find.text('Profile'));
    await _tap(tester, find.text('Open the marketplace'));
    expect(find.text('Explore the market'), findsOneWidget);
  });
  testWidgets('daily microphone quota leaves a localized typed path', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'mode': 'seller'});
    final store = MarketStore(
      await SharedPreferences.getInstance(),
      speechCapture: _FailingSpeechService(
        failure: DailyVoiceQuotaExceeded.code,
      ),
    );
    addTearDown(store.dispose);
    await tester.binding.setSurfaceSize(const Size(430, 960));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(KarigarApp(store: store));
    await _tap(tester, find.byTooltip('Ask the studio').hitTestable().first);
    await _tap(tester, find.text('Mic'));
    expect(
      find.text(
        'You’ve reached today’s voice limit. Use the Studio controls or try again tomorrow.',
      ),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), 'show orders');
    await _tap(tester, find.text('Continue'));
    expect(find.text('Demo orders'), findsOneWidget);
  });
}
