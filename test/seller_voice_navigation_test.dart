import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/l10n/app_localizations.dart';
import 'package:karigar/main.dart';
import 'package:karigar/src/core/contracts/seller_tools.dart';
import 'package:karigar/src/features/backend/local/local_auth_repository.dart';
import 'package:karigar/src/features/backend/local/local_catalog_repository.dart';
import 'package:karigar/src/features/backend/local/local_order_repository.dart';
import 'package:karigar/src/features/backend/local/local_preferences_repository.dart';
import 'package:karigar/src/features/backend/local/local_seller_repository.dart';
import 'package:karigar/src/features/backend/local/local_seller_tools_repository.dart';
import 'package:karigar/src/features/backend/voice/local_voice_assistant.dart';
import 'package:karigar/src/features/backend/voice/supabase_voice_assistant.dart';
import 'package:karigar/src/features/backend/voice/supabase_voice_transport.dart';
import 'package:karigar/src/features/seller/seller_admin_page.dart';
import 'package:karigar/src/features/seller/seller_business_page.dart';
import 'package:karigar/src/market.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _AdminRouteProbeTransport implements SupabaseVoiceTransport {
  @override
  Future<Map<String, dynamic>> invoke(
    String function, {
    required Object body,
    Map<String, String>? headers,
  }) async => {
    'kind': 'navigate',
    'intent': 'navigate',
    'destination': 'adminReviews',
  };

  @override
  Future<bool> supports(String capability) async => false;
}

Future<void> _sendSaathiCommand(WidgetTester tester, String command) async {
  await tester.tap(find.byTooltip('Ask the studio').hitTestable().first);
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).last, command);
  await tester.tap(find.text('Continue'));
  await tester.pumpAndSettle();
}

void main() {
  test('saving a regular local demo listing notifies Seller Studio', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = MarketStore(prefs);
    addTearDown(store.dispose);
    final before = store.marketVersion;
    var notified = false;
    store.addListener(() {
      if (store.sellerProducts.any(
        (item) => item.en == 'Demo notification fixture',
      )) {
        notified = true;
      }
    });
    await store.createProduct(
      titleEn: 'Demo notification fixture',
      titleHi: 'परीक्षण',
      category: Category.pottery,
      price: 100,
      stock: 2,
    );
    expect(store.marketVersion, greaterThan(before));
    expect(notified, isTrue);
    expect(
      store.publicCatalog.any((item) => item.en == 'Demo notification fixture'),
      isFalse,
    );
  });
  test('SellerDestinationRegistry validates allowlist and resolves all 15 destinations', () {
    expect(SellerDestinationRegistry.fromName('adminReviews'), isNull);
    expect(SellerDestinationRegistry.fromName('/admin/queue'), isNull);
    expect(
      SellerDestinationRegistry.fromName('stock'),
      SellerDestination.stock,
    );

    final cases = <String, SellerDestination>{
      'होम जाओ': SellerDestination.home,
      'आज के ऑर्डर दिखाओ': SellerDestination.orders,
      'ऑर्डर 12 खोलो': SellerDestination.orderDetail,
      'उत्पाद दिखाओ': SellerDestination.products,
      'प्रोडक्ट जोड़ने वाला पेज खोलो': SellerDestination.productEditor,
      'स्टॉक खोलो': SellerDestination.stock,
      'कमाई खोलो': SellerDestination.earnings,
      'रमेश का खाता खोलो': SellerDestination.khata,
      'सत्यापन खोलो': SellerDestination.verification,
      'दुकान सेटिंग्स खोलो': SellerDestination.shopSettings,
      'फोटो कोच खोलो': SellerDestination.photoCoach,
      'मदद खोलो': SellerDestination.help,
      'भाषा बदलो': SellerDestination.language,
      'वापस जाओ': SellerDestination.back,
      'बंद करो': SellerDestination.close,
    };

    for (final entry in cases.entries) {
      final resolved = SellerDestinationRegistry.resolvePhrase(entry.key);
      expect(
        resolved?.destination,
        entry.value,
        reason: 'Phrase "${entry.key}" should resolve to ${entry.value}',
      );
    }
    expect(
      SellerDestinationRegistry.resolvePhrase('open admin moderation queue'),
      isNull,
    );

    final priceEdit = SellerDestinationRegistry.resolvePhrase(
      'इस कटोरे की कीमत बदलो',
    );
    expect(priceEdit?.destination, SellerDestination.productEditor);
    expect(priceEdit?.focusPrice, isTrue);
    expect(priceEdit?.productQuery, 'कटोरा');

    final hiTransition = SellerDestinationRegistry.resolveOrderTransition(
      'ऑर्डर 1 कन्फर्म करो',
    );
    expect(hiTransition?.orderRef, '1');
    expect(hiTransition?.nextStatus, OrderStatus.confirmed);

    final hiShipped = SellerDestinationRegistry.resolveOrderTransition(
      'ऑर्डर 12 भेज दिया',
    );
    expect(hiShipped?.orderRef, '12');
    expect(hiShipped?.nextStatus, OrderStatus.shipped);
  });

  test(
    'SupabaseVoiceAssistant rejects unallowlisted server destinations',
    () async {
      final assistant = SupabaseVoiceAssistant(_AdminRouteProbeTransport());
      final response = await assistant.processCommand(
        const VoiceCommand(
          rawText: 'open admin reviews',
          scope: VoiceScope.seller,
          languageCode: 'en',
        ),
      );
      expect(response.navigationTarget, isNull);
      expect(response.action, VoiceActionType.showHelp);
      expect(response.intentName, 'unknown');
    },
  );

  testWidgets(
    'voice traverses seller destinations, supports back from every depth, and keeps admin blocked for non-admins',
    (tester) async {
      SharedPreferences.setMockInitialValues({'mode': 'seller'});
      final prefs = await SharedPreferences.getInstance();
      final orders = LocalOrderRepository(prefs);
      final catalog = LocalCatalogRepository(
        preferences: LocalPreferencesRepository(prefs),
      );
      final store = MarketStore(
        prefs,
        catalogRepository: catalog,
        orderRepository: orders,
      );
      addTearDown(store.dispose);

      // Place one demo order and add a Ramesh khata entry for deep links.
      await orders.placeSingleProductOrder(
        buyerUserId: 'buyer-1',
        product: store.sellerProducts.first,
      );
      await store.addKhata('Ramesh', 450, KhataDirection.theyOwe, 'Advance');

      await tester.binding.setSurfaceSize(const Size(430, 960));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(KarigarApp(store: store));
      await tester.pumpAndSettle();

      // Tips default off in demo mode; enabling reveals the current-step contextual tip.
      expect(store.hideTips, isTrue);
      await store.setHideTips(false);
      await tester.pumpAndSettle();
      await tester.dragFrom(const Offset(215, 200), const Offset(0, -240));
      await tester.pumpAndSettle();
      expect(find.text('Step 3 · Ask about orders & prices'), findsOneWidget);
      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();
      expect(store.isTipSeen('check_business'), isTrue);
      expect(find.text('Step 3 · Ask about orders & prices'), findsNothing);

      // Navigate to today's orders by voice, then go back to home.
      await _sendSaathiCommand(tester, 'आज के ऑर्डर दिखाओ');
      expect(find.text('Showing today’s orders'), findsOneWidget);
      expect(find.text('Show all orders'), findsOneWidget);
      await _sendSaathiCommand(tester, 'वापस जाओ');
      expect(find.text('Ask your studio'), findsOneWidget);

      // Navigate to Khata filtered to Ramesh + verify persistent Saathi dock & Received/Outstanding (no "profit").
      await _sendSaathiCommand(tester, 'open Ramesh khata');
      expect(find.byType(SellerBusinessPage), findsOneWidget);
      expect(find.text('Showing entries for Ramesh'), findsOneWidget);
      expect(find.textContaining('Received:'), findsOneWidget);
      expect(find.textContaining('Outstanding:'), findsOneWidget);
      expect(find.textContaining('profit'), findsNothing);
      expect(find.textContaining('Profit'), findsNothing);
      expect(find.text('Saathi · Ready'), findsOneWidget);

      // Inside SellerBusinessPage, help opens tools-scoped options and nav to Orders pops tools cleanly.
      final sheetGoBack = find
          .descendant(
            of: find.byType(BottomSheet).last,
            matching: find.text('Go back'),
          )
          .last;
      await tester.tap(find.text('Saathi · Ready').hitTestable().first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'what can you do?');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('What Saathi can do here'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Received & owed'),
        ),
        findsOneWidget,
      );
      await tester.ensureVisible(sheetGoBack);
      await tester.pumpAndSettle();
      await tester.tap(sheetGoBack);
      await tester.pumpAndSettle();
      expect(find.byType(SellerBusinessPage), findsNothing);

      // Go into Stock directly, then speak "ऑर्डर दिखाओ" from tools to verify clean pop + Orders tab + state badge.
      await _sendSaathiCommand(tester, 'open stock');
      expect(find.byType(SellerBusinessPage), findsOneWidget);
      await tester.tap(find.text('Saathi · Ready').hitTestable().first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'ऑर्डर दिखाओ');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.byType(SellerBusinessPage), findsNothing);
      expect(find.text('Saathi · Ready'), findsOneWidget);

      // Non-admin asking for admin queue sees help options and never opens SellerAdminPage.
      await _sendSaathiCommand(tester, 'open admin reviews');
      expect(find.byType(SellerAdminPage), findsNothing);
      expect(find.text('What Saathi can do here'), findsOneWidget);
      await tester.ensureVisible(sheetGoBack);
      await tester.pumpAndSettle();
      await tester.tap(sheetGoBack);
      await tester.pumpAndSettle();

      // Unknown command opens helpful options instead of a dead end.
      await _sendSaathiCommand(tester, 'what is the weather?');
      expect(find.text('What Saathi can do here'), findsOneWidget);
      expect(
        find.text(
          'I can’t do that yet, but here’s what I can help with on this screen:',
        ),
        findsOneWidget,
      );
      await tester.ensureVisible(sheetGoBack);
      await tester.pumpAndSettle();
      await tester.tap(sheetGoBack);
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'voice price-edit opens matched product editor with price focused, draft can be deleted, and order transition requires confirmation',
    (tester) async {
      SharedPreferences.setMockInitialValues({'mode': 'seller'});
      final prefs = await SharedPreferences.getInstance();
      final orders = LocalOrderRepository(prefs);
      final catalog = LocalCatalogRepository(
        preferences: LocalPreferencesRepository(prefs),
      );
      final store = MarketStore(
        prefs,
        catalogRepository: catalog,
        orderRepository: orders,
      );
      addTearDown(store.dispose);

      // Add a draft product (मिट्टी का कटोरा) and a demo order.
      await store.createProduct(
        titleEn: 'Clay Bowl',
        titleHi: 'मिट्टी का कटोरा',
        category: Category.pottery,
        price: 200,
        stock: 4,
      );
      await orders.placeSingleProductOrder(
        buyerUserId: 'buyer-1',
        product: store.sellerProducts.first,
      );

      await tester.binding.setSurfaceSize(const Size(430, 960));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(KarigarApp(store: store));
      await tester.pumpAndSettle();

      // Voice opens product editor for कटोरा with price focused, then user saves new price.
      await _sendSaathiCommand(tester, 'इस कटोरे की कीमत बदलो');
      expect(find.text('Edit product'), findsOneWidget);
      final priceField = tester.widget<TextFormField>(
        find.widgetWithText(TextFormField, 'Price (₹)'),
      );
      expect(priceField.controller?.text, '200');
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Price (₹)'),
        '275',
      );
      final unchanged = store.sellerProducts
          .where((p) => p.en == 'Clay Bowl')
          .single;
      await catalog.saveSellerProduct(
        unchanged.copyWith(stockCount: 2, descriptionHi: 'अलग विवरण'),
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      final edited = store.sellerProducts
          .where((p) => p.en == 'Clay Bowl')
          .single;
      expect(edited.price, 275);
      expect(edited.stockCount, 2);
      expect(edited.descriptionHi, 'अलग विवरण');

      // Open editor again and delete the pending draft product.
      await _sendSaathiCommand(tester, 'edit product Clay Bowl');
      expect(find.text('Delete draft'), findsOneWidget);
      await tester.tap(find.text('Delete draft'));
      await tester.pumpAndSettle();
      expect(find.text('Delete unpublished product?'), findsOneWidget);
      await tester.tap(find.text('Delete draft').last);
      await tester.pumpAndSettle();
      expect(store.sellerProducts.where((p) => p.en == 'Clay Bowl'), isEmpty);

      // Order transition by voice requires confirmation and updates order status.
      final orderReference = store.sellerOrderRecords.single.shortReference;
      await _sendSaathiCommand(tester, 'confirm order $orderReference');
      expect(find.text('Review voice action'), findsOneWidget);
      await tester.tap(find.text('Confirm and save'));
      await tester.pumpAndSettle();
      expect(find.text('Order status updated.'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(store.sellerOrderRecords.single.status, OrderStatus.confirmed);

      // Hindi transition using 1-based index matches the order cleanly too.
      await _sendSaathiCommand(tester, 'ऑर्डर 1 पैक करो');
      expect(find.text('Review voice action'), findsOneWidget);
      await tester.tap(find.text('Confirm and save'));
      await tester.pumpAndSettle();
      expect(find.text('Order status updated.'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(store.sellerOrderRecords.single.status, OrderStatus.packed);

      // Open shop settings by voice.
      await _sendSaathiCommand(tester, 'दुकान सेटिंग्स खोलो');
      expect(find.text('Shop settings'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    },
  );

  testWidgets('admin page renders persistent Saathi dock only for admins', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'mode': 'seller'});
    final prefs = await SharedPreferences.getInstance();
    const admin = UserAccount(
      id: 'admin-1',
      email: 'admin@example.test',
      displayName: 'Moderator',
      authStatus: AuthStatus.authenticated,
      isDemo: false,
      roles: {UserRole.buyer, UserRole.seller, UserRole.admin},
    );
    final auth = LocalAuthRepository(initialUser: admin);
    final sellers = LocalSellerRepository();
    final catalog = LocalCatalogRepository(
      preferences: LocalPreferencesRepository(prefs),
    );
    final orders = LocalOrderRepository(prefs);
    final store = MarketStore(
      prefs,
      isDemo: false,
      authRepository: auth,
      sellerRepository: sellers,
      catalogRepository: catalog,
      orderRepository: orders,
      sellerToolsRepository: LocalSellerToolsRepository(
        auth,
        sellers,
        catalog,
        orders,
      ),
      voiceAssistant: const LocalVoiceAssistant(),
    );
    addTearDown(store.dispose);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: [
          ...GlobalMaterialLocalizations.delegates,
          AppLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: SellerAdminPage(store: store),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Saathi · Ready'), findsOneWidget);
    expect(find.text('Help'), findsOneWidget);
    expect(find.text('Go back'), findsOneWidget);
  });

  testWidgets(
    'Hinglish navigation dispatcher routes cleanly, disambiguates fuzzy products with chips, and unknown commands show 3 chips',
    (tester) async {
      SharedPreferences.setMockInitialValues({'mode': 'seller'});
      final prefs = await SharedPreferences.getInstance();
      final catalog = LocalCatalogRepository(
        preferences: LocalPreferencesRepository(prefs),
      );
      final store = MarketStore(prefs, catalogRepository: catalog);
      addTearDown(store.dispose);

      // Add two bowl products so "wo bowl wala price badlo" triggers disambiguation chips.
      await store.createProduct(
        titleEn: 'Blue Ceramic Bowl',
        titleHi: 'नीला कटोरा',
        category: Category.pottery,
        price: 200,
        stock: 3,
      );
      await store.createProduct(
        titleEn: 'Green Terracotta Bowl',
        titleHi: 'हरा कटोरा',
        category: Category.pottery,
        price: 240,
        stock: 5,
      );

      await tester.binding.setSurfaceSize(const Size(430, 960));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(KarigarApp(store: store));
      await tester.pumpAndSettle();

      // Hinglish navigation: orders dikhao -> Orders tab + toast
      await _sendSaathiCommand(tester, 'orders dikhao');
      expect(find.text('Orders opened'), findsOneWidget);

      // Hinglish home -> returns to Seller Home
      await _sendSaathiCommand(tester, 'home');
      expect(find.text('Ask your studio'), findsOneWidget);

      // Unknown command shows at most 3 tappable chips
      await _sendSaathiCommand(tester, 'tell me a joke');
      expect(find.text('What Saathi can do here'), findsOneWidget);
      final unknownChips = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(ActionChip),
      );
      expect(unknownChips, findsNWidgets(3));
      await tester.tap(find.text('Go back').last);
      await tester.pumpAndSettle();

      // Fuzzy price-edit matching 2 bowls asks "Which product?" with tappable chips
      await _sendSaathiCommand(tester, 'wo bowl wala price badlo');
      expect(find.text('Which product?'), findsOneWidget);
      await tester.tap(find.widgetWithText(ActionChip, 'Blue Ceramic Bowl'));
      await tester.pumpAndSettle();
      expect(find.text('Edit product'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    },
  );
}
