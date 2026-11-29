import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/main.dart';
import 'package:karigar/src/features/backend/local/local_auth_repository.dart';
import 'package:karigar/src/features/backend/local/local_cart_repository.dart';
import 'package:karigar/src/features/backend/local/local_catalog_repository.dart';
import 'package:karigar/src/features/backend/local/local_order_repository.dart';
import 'package:karigar/src/features/backend/local/local_seller_repository.dart';
import 'package:karigar/src/market.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuth extends LocalAuthRepository {
  UserAccount? account;
  bool requireEmailConfirmation = false;
  final _events = StreamController<UserAccount?>.broadcast();

  @override
  UserAccount? get currentUser => account;

  @override
  Stream<UserAccount?> watchAuthState() => _events.stream;

  @override
  Future<UserAccount?> signUp(String email, String password) async =>
      requireEmailConfirmation ? null : signIn(email, password);

  @override
  Future<UserAccount> signIn(String email, String password) async {
    account = UserAccount(
      id: email,
      displayName: email,
      email: email,
      authStatus: AuthStatus.authenticated,
      isDemo: false,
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

class _FakeSellers extends LocalSellerRepository {
  _FakeSellers() : super(initialShops: []);

  @override
  Future<SellerShop> upsertShopProfile(SellerShop shop) =>
      super.upsertShopProfile(
        shop.id.isEmpty ? shop.copyWith(id: 'shop/${shop.ownerUserId}') : shop,
      );
}

class _FakeCatalog extends LocalCatalogRepository {
  _FakeCatalog(this.sellers) : super(initialProducts: [], initialShops: []);

  final SellerRepository sellers;
  final _products = <String, Product>{};

  @override
  Future<List<Product>> listPublicCatalog({
    Category? category,
    String? query,
  }) async {
    final listings = <Product>[];
    for (final product in _products.values) {
      final shop = await sellers.getShopById(product.shopId);
      if (shop != null && product.isOfferedForSale(shop)) listings.add(product);
    }
    return listings;
  }

  @override
  Future<List<Product>> listSellerProducts(String shopId) async =>
      _products.values.where((product) => product.shopId == shopId).toList();

  @override
  Future<Product> saveSellerProduct(Product product) async {
    final id = product.id.isEmpty
        ? 'listing-${_products.length + 1}'
        : product.id;
    return _products[id] = product.copyWith(id: id);
  }
}

class _FakeOrders extends LocalOrderRepository {
  _FakeOrders(super.prefs, this.catalog) : super(knownProducts: []);

  final _FakeCatalog catalog;

  @override
  Future<Order> placeSingleProductOrder({
    required String buyerUserId,
    required Product product,
    int quantity = 1,
    DateTime? now,
  }) async {
    final available = (await catalog.listPublicCatalog()).singleWhere(
      (item) => item.id == product.id,
    );
    if (available.stockCount < quantity) throw StateError('Unavailable');
    await catalog.saveSellerProduct(
      available.copyWith(stockCount: available.stockCount - quantity),
    );
    return super.placeSingleProductOrder(
      buyerUserId: buyerUserId,
      product: available,
      quantity: quantity,
      now: now,
    );
  }
}

class _DelayedOrders extends LocalOrderRepository {
  _DelayedOrders(super.prefs);

  final release = Completer<void>();

  @override
  Future<Order> placeSingleProductOrder({
    required String buyerUserId,
    required Product product,
    int quantity = 1,
    DateTime? now,
  }) async {
    await release.future;
    return super.placeSingleProductOrder(
      buyerUserId: buyerUserId,
      product: product,
      quantity: quantity,
      now: now,
    );
  }
}

Future<void> _tap(WidgetTester tester, String text) async {
  final finder = find.text(text).hitTestable();
  if (finder.evaluate().isEmpty) {
    await tester.ensureVisible(find.text(text).last);
  }
  await tester.tap(finder.last);
  await tester.pumpAndSettle();
}

Future<void> _emailAndPassword(WidgetTester tester, String email) async {
  await tester.enterText(find.byType(TextFormField).at(0), email);
  await tester.enterText(find.byType(TextFormField).at(1), 'test-password');
}

void main() {
  test(
    'a second checkout cannot report success while the first is pending',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final orders = _DelayedOrders(prefs);
      final store = MarketStore(prefs, orderRepository: orders);
      addTearDown(store.dispose);
      final first = store.checkout(store.publicCatalog.first);
      await expectLater(
        store.checkout(store.publicCatalog.last),
        throwsStateError,
      );
      orders.release.complete();
      await first;
      expect(orders.cachedOrders, hasLength(1));
    },
  );

  testWidgets('typed S1 with two fake sessions and independent approvals', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    await tester.binding.setSurfaceSize(const Size(430, 960));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final sellers = _FakeSellers();
    final catalog = _FakeCatalog(sellers);
    final orders = _FakeOrders(preferences, catalog);
    MarketStore makeStore(_FakeAuth auth) {
      final store = MarketStore(
        preferences,
        isDemo: false,
        authRepository: auth,
        sellerRepository: sellers,
        catalogRepository: catalog,
        orderRepository: orders,
        cartRepository: LocalCartRepository(),
      );
      addTearDown(store.dispose);
      return store;
    }

    final seller = makeStore(_FakeAuth());
    await tester.pumpWidget(
      KarigarApp(key: const ValueKey('seller'), store: seller),
    );
    await _emailAndPassword(tester, 'seller@example.test');
    await _tap(tester, 'Sign up');
    await _tap(tester, 'Profile');
    await _tap(tester, 'Open Seller Studio');
    await _tap(tester, 'Add Product');
    await tester.enterText(find.byType(TextFormField).at(0), 'River Studio');
    await tester.enterText(find.byType(TextFormField).at(1), 'Ravi');
    await _tap(tester, 'Save');
    final shop = seller.activeShop!;
    expect(shop.approvalStatus, SellerApprovalStatus.pending);
    await _tap(tester, 'Add Product');
    await tester.enterText(find.byType(TextFormField).at(0), 'River bowl');
    await tester.enterText(find.byType(TextFormField).at(1), 'नदी का कटोरा');
    await tester.enterText(find.byType(TextFormField).at(2), '250');
    await tester.enterText(find.byType(TextFormField).at(3), '1');
    await tester.enterText(
      find.byType(TextFormField).at(4),
      'Wheel-thrown clay',
    );
    await _tap(tester, 'Save');
    final product = seller.sellerProducts.single;
    expect(product.descriptionEn, 'Wheel-thrown clay');
    expect(product.moderationStatus, ProductModerationStatus.pendingReview);
    await _tap(tester, 'Profile');
    expect(find.text('Pending review'), findsOneWidget);
    expect(find.text('Hello, Lakshmi.'), findsNothing);
    expect(seller.publicCatalog, isEmpty);

    final buyerAuth = _FakeAuth();
    final buyer = makeStore(buyerAuth);
    await buyer.switchTo(Experience.buyer);
    await tester.pumpWidget(
      KarigarApp(key: const ValueKey('buyer'), store: buyer),
    );
    await _emailAndPassword(tester, 'buyer@example.test');
    await _tap(tester, 'Sign in');
    expect(buyer.publicCatalog, isEmpty);
    await sellers.upsertShopProfile(
      shop.copyWith(approvalStatus: SellerApprovalStatus.approved),
    );
    await buyer.refresh();
    expect(buyer.publicCatalog, isEmpty);
    await catalog.saveSellerProduct(
      product.copyWith(moderationStatus: ProductModerationStatus.approved),
    );
    await tester.tap(find.byTooltip('Refresh'));
    await tester.pumpAndSettle();
    await _tap(tester, 'River bowl');
    await _tap(tester, 'Demo checkout');
    await _tap(tester, 'Place order');
    expect(find.text('Demo order placed'), findsOneWidget);
    expect(buyer.publicCatalog, isEmpty);
    final restoredBuyer = makeStore(buyerAuth);
    await tester.pumpWidget(
      KarigarApp(key: const ValueKey('buyer-restored'), store: restoredBuyer),
    );
    await tester.pumpAndSettle();
    await _tap(tester, 'Profile');
    expect(find.text('River bowl'), findsOneWidget);
    expect(restoredBuyer.buyerOrders.single.totalInr, 250);
    expect(restoredBuyer.publicCatalog, isEmpty);

    await tester.pumpWidget(
      KarigarApp(key: const ValueKey('seller'), store: seller),
    );
    await tester.pumpAndSettle();
    await _tap(tester, 'Profile');
    await tester.tap(find.byTooltip('Refresh'));
    await tester.pumpAndSettle();
    await _tap(tester, 'Orders');
    expect(find.text('River bowl'), findsOneWidget);
    expect(seller.sellerOrders.single.item.unitPriceInr, 250);
    expect(seller.publicCatalog, isEmpty);
  });

  testWidgets('email confirmation, demo entry, session restore and sign out', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final auth = _FakeAuth()..requireEmailConfirmation = true;
    var selectedDemo = false;
    MarketStore makeStore() {
      final store = MarketStore(
        preferences,
        isDemo: false,
        authRepository: auth,
        sellerRepository: _FakeSellers(),
        catalogRepository: LocalCatalogRepository(initialProducts: []),
        orderRepository: LocalOrderRepository(preferences),
        cartRepository: LocalCartRepository(),
      );
      addTearDown(store.dispose);
      return store;
    }

    final first = makeStore();
    await tester.pumpWidget(
      KarigarApp(store: first, onContinueInDemo: () => selectedDemo = true),
    );
    await _tap(tester, 'Continue in demo mode');
    expect(selectedDemo, isTrue);
    await _emailAndPassword(tester, 'user@example.test');
    await _tap(tester, 'Sign up');
    expect(
      find.text('Check your email to confirm your account, then sign in.'),
      findsOneWidget,
    );
    await _tap(tester, 'Sign in');
    await first.setLanguage(true);
    await first.switchTo(Experience.seller);

    final restored = makeStore();
    await tester.pumpWidget(
      KarigarApp(key: const ValueKey('restored'), store: restored),
    );
    await tester.pumpAndSettle();
    expect(restored.languageCode, 'hi');
    expect(restored.homeExperience, Experience.seller);
    expect(restored.currentUser?.email, 'user@example.test');
    await _tap(tester, 'प्रोफ़ाइल');
    await _tap(tester, 'साइन आउट करें');
    expect(find.text('साइन इन करें'), findsOneWidget);
    expect(restored.currentUser, isNull);
  });
}
