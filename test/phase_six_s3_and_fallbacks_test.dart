import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/l10n/app_localizations.dart';
import 'package:karigar/main.dart';
import 'package:karigar/src/core/contracts/seller_tools.dart';
import 'package:karigar/src/core/repositories/seller_tools_repository.dart';
import 'package:karigar/src/features/backend/local/local_auth_repository.dart';
import 'package:karigar/src/features/backend/local/local_cart_repository.dart';
import 'package:karigar/src/features/backend/local/local_catalog_repository.dart';
import 'package:karigar/src/features/backend/local/local_order_repository.dart';
import 'package:karigar/src/features/backend/local/local_seller_repository.dart';
import 'package:karigar/src/features/backend/voice/sarvam_text_to_speech.dart';
import 'package:karigar/src/features/backend/voice/supabase_voice_assistant.dart';
import 'package:karigar/src/features/backend/voice/supabase_voice_transport.dart';
import 'package:karigar/src/features/buyer/product_detail_page.dart';
import 'package:karigar/src/market.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SharedAuth extends LocalAuthRepository {
  UserAccount? account;
  final _events = StreamController<UserAccount?>.broadcast();

  @override
  UserAccount? get currentUser => account;

  @override
  Stream<UserAccount?> watchAuthState() => _events.stream;

  @override
  Future<UserAccount?> signUp(String email, String password) async =>
      signIn(email, password);

  @override
  Future<UserAccount> signIn(String email, String password) async {
    account = UserAccount(
      id: email,
      displayName: email,
      email: email,
      preferredLanguage: 'hi',
      authStatus: AuthStatus.authenticated,
      isDemo: false,
      roles: email.contains('admin')
          ? const {UserRole.buyer, UserRole.admin}
          : const {UserRole.buyer, UserRole.seller},
    );
    _events.add(account);
    return account!;
  }

  @override
  Future<void> signOut() async {
    account = null;
    _events.add(null);
  }

  @override
  Future<UserAccount> updateLanguagePreference(String languageCode) async =>
      account = account!.copyWith(preferredLanguage: languageCode);
}

class _SharedSellers extends LocalSellerRepository {
  _SharedSellers() : super(initialShops: []);

  final Map<String, SellerShop> _shops = {};

  @override
  Future<SellerShop?> getShopById(String shopId) async => _shops[shopId];

  @override
  Future<SellerShop?> getShopForOwner(String ownerUserId) async =>
      _shops.values.where((s) => s.ownerUserId == ownerUserId).firstOrNull;

  @override
  Future<SellerShop> upsertShopProfile(SellerShop shop) async {
    final id = shop.id.isEmpty ? 'shop_${shop.ownerUserId}' : shop.id;
    return _shops[id] = shop.copyWith(id: id);
  }

  Future<SellerShop> approveShop(String shopId) async => _shops[shopId] =
      _shops[shopId]!.copyWith(approvalStatus: SellerApprovalStatus.approved);
}

class _SharedCatalog extends LocalCatalogRepository {
  _SharedCatalog(this.sellers) : super(initialProducts: [], initialShops: []);

  final _SharedSellers sellers;
  final Map<String, Product> _products = {};

  @override
  Future<List<Product>> listPublicCatalog({
    Category? category,
    String? query,
  }) async {
    final visible = <Product>[];
    for (final p in _products.values) {
      final shop = await sellers.getShopById(p.shopId);
      if (shop != null && p.isOfferedForSale(shop)) {
        visible.add(p);
      }
    }
    return visible;
  }

  @override
  Future<List<Product>> listSellerProducts(String shopId) async =>
      _products.values.where((p) => p.shopId == shopId).toList();

  @override
  Future<Product> saveSellerProduct(
    Product product, {
    Product? original,
  }) async {
    final id = product.id.isEmpty ? 'prod_${_products.length + 1}' : product.id;
    return _products[id] = product.copyWith(id: id);
  }

  Future<Product> approveProduct(String productId) async =>
      _products[productId] = _products[productId]!.copyWith(
        moderationStatus: ProductModerationStatus.approved,
      );

  Future<void> decrementStock(String productId, int qty) async {
    final item = _products[productId]!;
    if (item.stockCount < qty) throw StateError('Insufficient stock');
    _products[productId] = item.copyWith(stockCount: item.stockCount - qty);
  }

  Future<void> setStock(String productId, int stock) async {
    _products[productId] = _products[productId]!.copyWith(stockCount: stock);
  }
}

class _SharedOrders extends LocalOrderRepository {
  _SharedOrders(super.prefs, this.catalog) : super(knownProducts: []);

  final _SharedCatalog catalog;
  final List<Order> _orders = [];
  int placeCalls = 0;
  Completer<void>? holdCheckout;
  Object? nextError;
  bool failShopOrders = false;

  @override
  Future<List<Order>> listOrdersForBuyer(String buyerUserId) async =>
      _orders.where((o) => o.buyerUserId == buyerUserId).toList();

  @override
  Future<List<Order>> listOrdersForShop(String shopId) async {
    if (failShopOrders) throw StateError('Network unreachable');
    return _orders.where((o) => o.shopId == shopId).toList();
  }

  @override
  Future<Order> placeSingleProductOrder({
    required String buyerUserId,
    required Product product,
    int quantity = 1,
    DateTime? now,
  }) => placeCartOrder(
    buyerUserId: buyerUserId,
    cart: Cart(
      items: [CartItem(product: product, quantity: quantity)],
      isDemo: false,
    ),
    now: now,
  );

  @override
  Future<Order> placeCartOrder({
    required String buyerUserId,
    required Cart cart,
    DateTime? now,
  }) async {
    placeCalls++;
    if (holdCheckout != null) await holdCheckout!.future;
    if (nextError != null) {
      final err = nextError!;
      nextError = null;
      throw err;
    }
    final first = cart.items.first.product;
    for (final line in cart.items) {
      await catalog.decrementStock(line.product.id, line.quantity);
    }
    final order = Order(
      id: 'ord_${_orders.length + 1}',
      buyerUserId: buyerUserId,
      shopId: first.shopId,
      sellerUserId: first.sellerUserId,
      shopName: first.shop,
      items: [
        for (final line in cart.items)
          OrderItem(
            id: 'oi_${_orders.length + 1}_${line.product.id}',
            productId: line.product.id,
            shopId: line.product.shopId,
            sellerUserId: line.product.sellerUserId,
            shopName: line.product.shop,
            productTitleEn: line.product.en,
            productTitleHi: line.product.hi,
            unitPriceInr: line.product.price,
            quantity: line.quantity,
          ),
      ],
      status: OrderStatus.pending,
      paymentStatus: PaymentStatus.simulated,
      placedAt: now ?? DateTime.now(),
      isDemo: false,
    );
    _orders.add(order);
    return order;
  }
}

class _SharedTools implements SellerToolsRepository {
  _SharedTools(this.sellers, this.catalog, this.orders);

  final _SharedSellers sellers;
  final _SharedCatalog catalog;
  final _SharedOrders orders;

  @override
  Future<List<ReviewItem>> listPendingReviews(ReviewTarget target) async {
    if (target == ReviewTarget.seller) {
      return [
        for (final s in sellers._shops.values)
          if (s.approvalStatus == SellerApprovalStatus.pending)
            ReviewItem(
              id: s.id,
              target: ReviewTarget.seller,
              title: s.shopName,
              subtitle: s.artisanName,
            ),
      ];
    }
    return [
      for (final p in catalog._products.values)
        if (p.moderationStatus == ProductModerationStatus.pendingReview)
          ReviewItem(
            id: p.id,
            target: ReviewTarget.product,
            title: p.en,
            subtitle: p.shop,
          ),
    ];
  }

  @override
  Future<void> review(
    ReviewItem item, {
    required bool approved,
    String? reason,
  }) async {
    if (!approved) return;
    if (item.target == ReviewTarget.seller) {
      await sellers.approveShop(item.id);
    } else {
      await catalog.approveProduct(item.id);
    }
  }

  @override
  Future<void> transitionOrder(Order order, OrderStatus status) async {}

  @override
  Future<void> setStock(Product product, int stock) async {
    await catalog.setStock(product.id, stock);
  }

  @override
  Future<SellerEarnings> earnings(
    String shopId,
    DateTime localDayStart,
  ) async => const SellerEarnings(today: 0, sevenDays: 0, thirtyDays: 0);

  @override
  Future<List<KhataEntry>> listKhata(String shopId) async => const [];

  @override
  Future<void> addKhata(
    String shopId,
    String customer,
    int amount,
    KhataDirection direction,
    String? note,
  ) async => throw UnimplementedError();

  @override
  Future<void> markKhataPaid(String shopId, String entryId) async =>
      throw UnimplementedError();
}

class _S3VoiceTransport implements SupabaseVoiceTransport {
  _S3VoiceTransport({
    required this.sellers,
    required this.catalog,
    required this.currentUserId,
  });

  final _SharedSellers sellers;
  final _SharedCatalog catalog;
  final String Function() currentUserId;

  bool failInterpret = false;
  bool failExecute = false;
  bool expireExecute = false;

  final List<String> invoked = [];
  Map<String, dynamic>? _staged;

  @override
  Future<bool> supports(String capability) async => true;

  @override
  Future<Map<String, dynamic>> invoke(
    String function, {
    required Object body,
    Map<String, String>? headers,
  }) async {
    invoked.add(function);
    final map = Map<String, dynamic>.from(body as Map);
    if (function == 'voice-interpret') {
      if (failInterpret) throw StateError('HTTP 500 Internal Server Error');
      final text = (map['transcript'] as String).trim();
      if (text.contains('ऑर्डर')) {
        return {'kind': 'answer', 'intent': 'todayOrders'};
      }
      if (map['clarifyToken'] == 'clarify_city' || text.contains('दुकान')) {
        if (map['clarifyToken'] == null) {
          return {
            'kind': 'clarify',
            'intent': 'createShop',
            'field': 'city',
            'clarifyToken': 'clarify_city',
            'conversationToken': 'conv_shop_1',
          };
        }
        _staged = {
          'intent': 'createShop',
          'shopName': 'नदी स्टूडियो',
          'artisan': 'मीरा',
          'city': text,
        };
        return {
          'kind': 'confirmation',
          'intent': 'createShop',
          'pendingActionId': 'pa_shop_1',
          'conversationToken': 'conv_shop_1',
          'slots': {
            'shopName': 'नदी स्टूडियो',
            'artisan': 'मीरा',
            'city': text,
          },
        };
      }
      if (text.contains('दीया')) {
        _staged = {
          'intent': 'createProduct',
          'title': 'टेराकोटा दीया',
          'price': 250,
          'stock': 2,
        };
        return {
          'kind': 'confirmation',
          'intent': 'createProduct',
          'pendingActionId': 'pa_prod_1',
          'conversationToken': 'conv_prod_1',
          'slots': {
            'name': 'टेराकोटा दीया',
            'category': 'pottery',
            'price': 250,
            'stock': 2,
          },
        };
      }
      return {'kind': 'reply', 'intent': 'unknown', 'slots': {}};
    }
    if (function == 'actions-execute') {
      if (expireExecute) throw StateError('HTTP 401 JWT expired');
      if (failExecute) throw StateError('HTTP 503 Service Unavailable');
      final confirmed = map['decision'] == true;
      if (!confirmed || _staged == null) {
        return {'kind': 'confirmationReply', 'intent': 'cancelled'};
      }
      final staged = _staged!;
      _staged = null;
      if (staged['intent'] == 'createShop') {
        await sellers.upsertShopProfile(
          SellerShop(
            id: '',
            ownerUserId: currentUserId(),
            shopName: staged['shopName'] as String,
            artisanName: staged['artisan'] as String,
            city: staged['city'] as String,
            categories: const [Category.pottery],
            approvalStatus: SellerApprovalStatus.pending,
            isDemo: false,
            verificationSubmittedAt: DateTime.now(),
          ),
        );
      } else if (staged['intent'] == 'createProduct') {
        final shop = (await sellers.getShopForOwner(currentUserId()))!;
        await catalog.saveSellerProduct(
          Product(
            '',
            'Terracotta Diya',
            staged['title'] as String,
            staged['price'] as int,
            Category.pottery,
            'diyas',
            1.0,
            shop: shop.shopName,
            shopId: shop.id,
            sellerUserId: currentUserId(),
            stockCount: staged['stock'] as int,
            moderationStatus: ProductModerationStatus.pendingReview,
            isDemo: false,
          ),
        );
      }
      return {
        'kind': 'confirmationReply',
        'intent': staged['intent'],
        'slots': {},
      };
    }
    throw StateError('Unexpected function $function');
  }
}

class _DeniedSpeechService implements SpeechCaptureService {
  @override
  SpeechProviderId get providerId => SpeechProviderId.device;

  @override
  Future<SpeechProviderStatus> providerStatus() async =>
      const SpeechProviderStatus(
        providerId: SpeechProviderId.device,
        isConfigured: true,
        isAvailable: false,
        disabledReason: 'Permission denied',
      );

  @override
  Future<MicrophonePermissionStatus> checkPermission() async =>
      MicrophonePermissionStatus.denied;

  @override
  Future<void> cancel() async {}

  @override
  Future<void> stopListening() async {}

  @override
  Future<bool> supportsLanguage(String languageCode) async => false;

  @override
  Future<void> startListening({
    required String languageCode,
    required void Function(String transcript) onTranscript,
    required void Function(bool listening) onListeningChanged,
    required void Function(String? reason) onError,
  }) async {
    onError('permission_denied');
  }
}

class _FailingRefreshCatalog extends _SharedCatalog {
  _FailingRefreshCatalog(super.sellers);

  bool failPublic = false;

  @override
  Future<List<Product>> listPublicCatalog({
    Category? category,
    String? query,
  }) async {
    if (failPublic) throw StateError('Network unreachable');
    return super.listPublicCatalog(category: category, query: query);
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Full S3 seller-to-buyer journey: Hindi voice clarify/confirm -> admin independent approvals -> buyer cart & stock -> seller order voice query',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      SharedPreferences.setMockInitialValues({'language_code': 'hi'});
      final prefs = await SharedPreferences.getInstance();
      final auth = _SharedAuth();
      final sellers = _SharedSellers();
      final catalog = _FailingRefreshCatalog(sellers);
      final orders = _SharedOrders(prefs, catalog);
      final tools = _SharedTools(sellers, catalog, orders);
      final voiceTransport = _S3VoiceTransport(
        sellers: sellers,
        catalog: catalog,
        currentUserId: () => auth.currentUser?.id ?? '',
      );

      MarketStore makeStore() {
        final store = MarketStore(
          prefs,
          isDemo: false,
          authRepository: auth,
          sellerRepository: sellers,
          catalogRepository: catalog,
          orderRepository: orders,
          cartRepository: LocalCartRepository(),
          sellerToolsRepository: tools,
          voiceAssistant: SupabaseVoiceAssistant(voiceTransport),
        );
        addTearDown(store.dispose);
        return store;
      }

      // 1-3: Seller signs in, uses Hindi voice with clarification & confirmation
      // to create a pending shop and pending product (plus an unapproved listing).
      await auth.signIn('seller@karigar.test', 'pw');
      final sellerStore = makeStore();
      await sellerStore.switchTo(Experience.seller);
      await tester.pumpWidget(
        KarigarApp(key: const ValueKey('s3-seller'), store: sellerStore),
      );
      await tester.pumpAndSettle();

      await _tap(tester, find.byTooltip('स्टूडियो से पूछें').last);
      await tester.enterText(find.byType(TextField), 'मेरी दुकान खोलो');
      await _tap(tester, find.text('आगे बढ़ें'));
      expect(find.byType(BottomSheet), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'जयपुर');
      await _tap(tester, find.text('आगे बढ़ें'));
      expect(find.text('बोली गई कार्रवाई की समीक्षा'), findsOneWidget);
      await _tap(tester, find.text('पुष्टि करके सहेजें'));
      expect(
        sellerStore.activeShop?.approvalStatus,
        SellerApprovalStatus.pending,
      );
      await _tap(tester, find.text('ठीक है'));

      // Create visible-after-approval listing via voice.
      await _tap(tester, find.byTooltip('स्टूडियो से पूछें').last);
      await tester.enterText(find.byType(TextField), 'टेराकोटा दीया जोड़ो');
      await _tap(tester, find.text('आगे बढ़ें'));
      await _tap(tester, find.text('पुष्टि करके सहेजें'));
      await _tap(tester, find.text('ठीक है'));
      expect(sellerStore.sellerProducts, hasLength(1));
      final diya = sellerStore.sellerProducts.first;
      expect(diya.moderationStatus, ProductModerationStatus.pendingReview);

      final shop = sellerStore.activeShop!;
      // Save an unapproved draft product that will never be approved.
      final hidden = await catalog.saveSellerProduct(
        diya.copyWith(
          id: '',
          en: 'Unapproved Secret Vase',
          hi: 'अस्वीकृत गुप्त फूलदान',
        ),
      );
      expect(hidden.moderationStatus, ProductModerationStatus.pendingReview);
      await auth.signOut();

      // 4a: Buyer before approval sees zero approved products.
      await auth.signIn('buyer@karigar.test', 'pw');
      final buyerStore = makeStore();
      await tester.pumpWidget(
        KarigarApp(key: const ValueKey('s3-buyer-pre'), store: buyerStore),
      );
      await tester.pumpAndSettle();
      expect(buyerStore.publicCatalog, isEmpty);

      // 4b: Admin approves seller first; pending product still stays hidden.
      await auth.signIn('admin@karigar.test', 'pw');
      final adminStore = makeStore();
      await adminStore.refresh();
      await adminStore.review(
        ReviewItem(
          id: shop.id,
          target: ReviewTarget.seller,
          title: shop.shopName,
        ),
        approved: true,
        reason: 'Verified studio',
      );
      await auth.signIn('buyer@karigar.test', 'pw');
      await buyerStore.refresh();
      expect(buyerStore.publicCatalog, isEmpty);

      // 4c: Admin approves only Terracotta Diya; Unapproved Secret Vase stays hidden.
      await auth.signIn('admin@karigar.test', 'pw');
      await adminStore.refresh();
      await adminStore.review(
        ReviewItem(id: diya.id, target: ReviewTarget.product, title: diya.en),
        approved: true,
        reason: 'Looks good',
      );

      // 5-7: Buyer discovers approved product, adds to cart, checks out, stock decrements.
      await auth.signIn('buyer@karigar.test', 'pw');
      await buyerStore.switchTo(Experience.buyer);
      expect(buyerStore.publicCatalog.map((e) => e.id), [diya.id]);

      await tester.pumpWidget(
        KarigarApp(key: const ValueKey('s3-buyer-live'), store: buyerStore),
      );
      await tester.pumpAndSettle();
      expect(find.text('टेराकोटा दीया'), findsOneWidget);
      expect(find.text('अस्वीकृत गुप्त फूलदान'), findsNothing);

      await _tap(tester, find.text('टेराकोटा दीया'));
      await _tap(tester, find.text('कार्ट में जोड़ें'));
      await _tap(tester, find.byTooltip('कार्ट').last);
      await _tap(tester, find.text('डेमो ऑर्डर दें'));
      expect(find.text('ऑर्डर हो गए'), findsOneWidget);
      expect((await catalog.listPublicCatalog()).first.stockCount, 1);

      await auth.signOut();

      // 8: Seller signs back in, sees order, and queries by voice.
      await auth.signIn('seller@karigar.test', 'pw');
      await sellerStore.refresh();
      expect(sellerStore.sellerOrderRecords, hasLength(1));

      await tester.pumpWidget(
        KarigarApp(key: const ValueKey('s3-seller-post'), store: sellerStore),
      );
      await tester.pumpAndSettle();
      // Another checkout arrives after the cached seller snapshot. A catalog
      // outage must neither block the order lookup nor return the cached one.
      await orders.placeSingleProductOrder(buyerUserId: 'buyer', product: diya);
      catalog.failPublic = true;
      await _tap(tester, find.byTooltip('स्टूडियो से पूछें').last);
      await tester.enterText(find.byType(TextField), 'आज कितने ऑर्डर आए?');
      await _tap(tester, find.text('आगे बढ़ें'));
      expect(find.text('आज आपको 2 डेमो ऑर्डर मिले।'), findsOneWidget);
      await _tap(tester, find.text('ठीक है'));

      // A failed order read must show a retry message, even with cached orders.
      orders.failShopOrders = true;
      await _tap(tester, find.byTooltip('स्टूडियो से पूछें').last);
      await tester.enterText(find.byType(TextField), 'आज कितने ऑर्डर आए?');
      await _tap(tester, find.text('आगे बढ़ें'));
      expect(
        find.text('अनुरोध पूरा नहीं हुआ। फिर कोशिश करें।'),
        findsOneWidget,
      );
      expect(find.textContaining('डेमो ऑर्डर मिले'), findsNothing);
    },
  );

  group('Phase 6 M1 error and fallback matrix', () {
    testWidgets(
      'network failure surfaces localized retryable banner and preserves Demo Mode fallback',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        SharedPreferences.setMockInitialValues({'language_code': 'en'});
        final prefs = await SharedPreferences.getInstance();
        final auth = _SharedAuth();
        await auth.signIn('buyer@karigar.test', 'pw');
        final sellers = _SharedSellers();
        final catalog = _FailingRefreshCatalog(sellers)..failPublic = true;
        final store = MarketStore(
          prefs,
          isDemo: false,
          authRepository: auth,
          sellerRepository: sellers,
          catalogRepository: catalog,
        );
        addTearDown(store.dispose);

        await tester.pumpWidget(KarigarApp(store: store));
        await tester.pumpAndSettle();
        expect(store.loadFailed, isTrue);
        expect(find.text('Retry'), findsOneWidget);

        catalog.failPublic = false;
        await _tap(tester, find.text('Retry'));
        expect(store.loadFailed, isFalse);

        // Demo Mode fallback remains self-contained without network.
        final demoStore = MarketStore(prefs);
        addTearDown(demoStore.dispose);
        expect(demoStore.isDemo, isTrue);
        expect(demoStore.publicCatalog, isNotEmpty);
      },
    );

    testWidgets(
      'vendor 5xx triggers Simple Mode for read queries, blocks unconfirmed writes, and mic denied preserves typed path',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        SharedPreferences.setMockInitialValues({'language_code': 'hi'});
        final prefs = await SharedPreferences.getInstance();
        final auth = _SharedAuth();
        await auth.signIn('seller@karigar.test', 'pw');
        final sellers = _SharedSellers();
        final catalog = _SharedCatalog(sellers);
        final orders = _SharedOrders(prefs, catalog);
        final voiceTransport = _S3VoiceTransport(
          sellers: sellers,
          catalog: catalog,
          currentUserId: () => auth.currentUser?.id ?? '',
        )..failInterpret = true;

        final store = MarketStore(
          prefs,
          isDemo: false,
          authRepository: auth,
          sellerRepository: sellers,
          catalogRepository: catalog,
          orderRepository: orders,
          voiceAssistant: SupabaseVoiceAssistant(voiceTransport),
          speechCapture: _DeniedSpeechService(),
        );
        await store.switchTo(Experience.seller);
        addTearDown(store.dispose);

        await tester.pumpWidget(KarigarApp(store: store));
        await tester.pumpAndSettle();

        // Denied microphone still keeps typed input working, and 5xx enables Simple mode.
        await _tap(tester, find.byTooltip('स्टूडियो से पूछें').last);
        await _tap(tester, find.text('🎙 साथी माइक (Sarvam)'));
        expect(find.byType(TextField), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'आज कितने ऑर्डर आए?');
        await _tap(tester, find.text('आगे बढ़ें'));
        expect(find.textContaining('0'), findsWidgets);
        await _tap(tester, find.text('ठीक है'));

        // Mutating voice command during 5xx must not auto-create any shop/product.
        await _tap(tester, find.byTooltip('स्टूडियो से पूछें').last);
        await tester.enterText(find.byType(TextField), 'नया उत्पाद जोड़ो');
        await _tap(tester, find.text('आगे बढ़ें'));
        expect(catalog._products, isEmpty);
        await _tap(tester, find.text('ठीक है'));

        // actions-execute 401/expired JWT surfaces sign-in required error cleanly.
        voiceTransport
          ..failInterpret = false
          ..expireExecute = true;
        await _tap(tester, find.byTooltip('स्टूडियो से पूछें').last);
        await tester.enterText(find.byType(TextField), 'मेरी दुकान खोलो');
        await _tap(tester, find.text('आगे बढ़ें'));
        await tester.enterText(find.byType(TextField), 'जयपुर');
        await _tap(tester, find.text('आगे बढ़ें'));
        await _tap(tester, find.text('पुष्टि करके सहेजें'));
        expect(
          find.text('आगे बढ़ने के लिए कृपया साइन इन करें।'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'out-of-stock race shows localized unavailability and concurrent checkout guard prevents duplicate submission',
      (tester) async {
        SharedPreferences.setMockInitialValues({'language_code': 'en'});
        final prefs = await SharedPreferences.getInstance();
        final auth = _SharedAuth();
        await auth.signIn('buyer@karigar.test', 'pw');
        final sellers = _SharedSellers();
        final approvedShop = await sellers.upsertShopProfile(
          const SellerShop(
            id: 'shop_1',
            ownerUserId: 'seller_1',
            shopName: 'Clay Craft',
            artisanName: 'Asha',
            approvalStatus: SellerApprovalStatus.approved,
            isDemo: false,
          ),
        );
        final catalog = _SharedCatalog(sellers);
        final item = await catalog.saveSellerProduct(
          Product(
            'prod_race',
            'Hand Glazed Cup',
            'मिट्टी का कप',
            300,
            Category.pottery,
            'diyas',
            1.0,
            shop: approvedShop.shopName,
            shopId: approvedShop.id,
            sellerUserId: approvedShop.ownerUserId,
            stockCount: 1,
            moderationStatus: ProductModerationStatus.approved,
            isDemo: false,
          ),
        );
        final orders = _SharedOrders(prefs, catalog);
        final store = MarketStore(
          prefs,
          isDemo: false,
          authRepository: auth,
          sellerRepository: sellers,
          catalogRepository: catalog,
          orderRepository: orders,
          cartRepository: LocalCartRepository(),
        );
        await store.refresh();
        addTearDown(store.dispose);

        // Concurrent duplicate checkout calls reject the second call and execute once.
        final hold = Completer<void>();
        orders.holdCheckout = hold;
        final firstCall = store.checkout(item);
        await expectLater(store.checkout(item), throwsStateError);
        hold.complete();
        await firstCall;
        expect(orders.placeCalls, 1);

        // Expired session during single-product direct buy shows localized sign-in error.
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            supportedLocales: LanguageCapabilities.supportedUiLocales,
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            home: ProductDetailPage(item: item, store: store),
          ),
        );
        await tester.pumpAndSettle();

        await catalog.setStock(item.id, 1);
        await store.refresh();
        await tester.pumpAndSettle();

        orders.holdCheckout = null;
        orders.nextError = StateError('HTTP 401 JWT expired');
        await _tap(tester, find.text('Demo checkout'));
        await _tap(tester, find.text('Place order'));
        expect(find.text('Please sign in to continue.'), findsOneWidget);

        // Stock drops to zero right before confirmation -> insufficient stock error shown.
        await catalog.setStock(item.id, 0);
        orders.nextError = StateError('Insufficient stock');
        await _tap(tester, find.text('Demo checkout'));
        await _tap(tester, find.text('Place order'));
        expect(
          find.text('Maximum available stock is already in your cart.'),
          findsOneWidget,
        );
      },
    );

    test('checkoutCart preserves committed order receipts when trailing catalog refresh fails', () async {
      SharedPreferences.setMockInitialValues({'language_code': 'en'});
      final prefs = await SharedPreferences.getInstance();
      final auth = _SharedAuth();
      await auth.signIn('buyer@karigar.test', 'pw');
      final sellers = _SharedSellers();
      final approvedShop = await sellers.upsertShopProfile(
        const SellerShop(
          id: 'shop_1',
          ownerUserId: 'seller_1',
          shopName: 'Clay Craft',
          artisanName: 'Asha',
          approvalStatus: SellerApprovalStatus.approved,
          isDemo: false,
        ),
      );
      final catalog = _SharedCatalog(sellers);
      final item = await catalog.saveSellerProduct(
        Product(
          'prod_refresh_drop',
          'Hand Glazed Cup',
          'मिट्टी का कप',
          300,
          Category.pottery,
          'diyas',
          1.0,
          shop: approvedShop.shopName,
          shopId: approvedShop.id,
          sellerUserId: approvedShop.ownerUserId,
          stockCount: 3,
          moderationStatus: ProductModerationStatus.approved,
          isDemo: false,
        ),
      );
      final orders = _SharedOrders(prefs, catalog);
      final store = _TrailingRefreshFailStore(
        prefs,
        authRepository: auth,
        sellerRepository: sellers,
        catalogRepository: catalog,
        orderRepository: orders,
      );
      await store.refresh();
      addTearDown(store.dispose);

      await store.addToCart(item);
      store.failNextRefresh = true;
      final result = await store.checkoutCart();
      expect(result.isComplete, isTrue);
      expect(result.orders, hasLength(1));
      expect(store.cart.isEmpty, isTrue);
    });

    test('SarvamTextToSpeech safely no-ops for non-TTS locales (mr)', () async {
      final sellers = _SharedSellers();
      final catalog = _SharedCatalog(sellers);
      final transport = _S3VoiceTransport(
        sellers: sellers,
        catalog: catalog,
        currentUserId: () => 'seller_1',
      );
      final tts = SarvamTextToSpeech(transport);
      await tts.speak('नमस्कार', languageCode: 'mr');
      expect(tts.isAvailable, isFalse);
      expect(transport.invoked, isEmpty);
    });
  });
}

class _TrailingRefreshFailStore extends MarketStore {
  _TrailingRefreshFailStore(
    super.prefs, {
    required super.authRepository,
    required super.sellerRepository,
    required super.catalogRepository,
    required super.orderRepository,
  }) : super(isDemo: false, cartRepository: LocalCartRepository());

  bool failNextRefresh = false;

  @override
  Future<void> refresh() async {
    if (failNextRefresh) {
      failNextRefresh = false;
      throw StateError('Network timeout during post-checkout refresh');
    }
    return super.refresh();
  }
}
