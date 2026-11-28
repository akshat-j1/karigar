import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/main.dart';
import 'package:karigar/src/features/backend/local/local_auth_repository.dart';
import 'package:karigar/src/features/backend/local/local_catalog_repository.dart';
import 'package:karigar/src/features/backend/local/local_order_repository.dart';
import 'package:karigar/src/features/backend/local/local_preferences_repository.dart';
import 'package:karigar/src/features/backend/local/local_seller_repository.dart';
import 'package:karigar/src/features/backend/local/seed_data.dart';
import 'package:karigar/src/features/buyer/cart_page.dart';
import 'package:karigar/src/market.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _PartialUiOrderRepository extends LocalOrderRepository {
  _PartialUiOrderRepository(super.prefs);

  final Set<String> failingShopIds = {};
  final List<String> attemptedShopIds = [];

  @override
  Future<Order> placeCartOrder({
    required String buyerUserId,
    required Cart cart,
    DateTime? now,
  }) async {
    final shopId = cart.items.first.product.shopId;
    attemptedShopIds.add(shopId);
    if (failingShopIds.contains(shopId)) {
      throw StateError('Simulated failure for $shopId');
    }
    return super.placeCartOrder(buyerUserId: buyerUserId, cart: cart, now: now);
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  test('moderation gate blocks unapproved shops and products from catalog and cart', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final auth = LocalAuthRepository();
    final sellers = LocalSellerRepository();
    final catalogRepo = LocalCatalogRepository(
      preferences: LocalPreferencesRepository(prefs),
      initialShops: [
        ...demoSellerShops,
        SellerShop(
          id: 'shop_pending',
          ownerUserId: 'seller_pending',
          shopName: 'Pending Craft',
          artisanName: 'Raju',
          approvalStatus: SellerApprovalStatus.pending,
          createdAt: DateTime.utc(2026, 1, 1),
          isDemo: false,
        ),
      ],
      initialProducts: [
        ...catalog,
        const Product(
          'pending_item',
          'Unapproved Bowl',
          'अस्वीकृत कटोरा',
          300,
          Category.pottery,
          'diyas',
          1,
          shop: demoSellerShopName,
          shopId: demoSellerShopId,
          sellerUserId: demoSellerUserId,
          moderationStatus: ProductModerationStatus.pendingReview,
          stockCount: 5,
          isDemo: false,
        ),
        const Product(
          'rejected_item',
          'Rejected Vase',
          'अस्वीकृत फूलदान',
          400,
          Category.pottery,
          'vases',
          1,
          shop: demoSellerShopName,
          shopId: demoSellerShopId,
          sellerUserId: demoSellerUserId,
          moderationStatus: ProductModerationStatus.rejected,
          stockCount: 5,
          isDemo: false,
        ),
        const Product(
          'pending_shop_item',
          'Hidden Shop Jar',
          'छिपा मटका',
          350,
          Category.pottery,
          'diyas',
          1,
          shop: 'Pending Craft',
          shopId: 'shop_pending',
          sellerUserId: 'seller_pending',
          moderationStatus: ProductModerationStatus.approved,
          stockCount: 5,
          isDemo: false,
        ),
      ],
    );
    final store = MarketStore(
      prefs,
      authRepository: auth,
      sellerRepository: sellers,
      catalogRepository: catalogRepo,
    );
    addTearDown(store.dispose);

    final ids = store.publicCatalog.map((item) => item.id).toSet();
    expect(ids, isNot(contains('pending_item')));
    expect(ids, isNot(contains('rejected_item')));
    expect(ids, isNot(contains('pending_shop_item')));

    await expectLater(
      store.addToCart(
        const Product(
          'pending_item',
          'Unapproved Bowl',
          'अस्वीकृत कटोरा',
          300,
          Category.pottery,
          'diyas',
          1,
          shop: demoSellerShopName,
          shopId: demoSellerShopId,
          sellerUserId: demoSellerUserId,
          moderationStatus: ProductModerationStatus.pendingReview,
          stockCount: 5,
          isDemo: false,
        ),
      ),
      throwsStateError,
    );
  });

  testWidgets('cart add, quantity stepper, remove and empty states on phone', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'mode': 'buyer'});
    final prefs = await SharedPreferences.getInstance();
    final store = MarketStore(prefs);
    addTearDown(store.dispose);

    await tester.binding.setSurfaceSize(const Size(360, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(KarigarApp(store: store));
    await tester.pumpAndSettle();

    // Open empty cart from BuyerHome header.
    await _tap(tester, find.byTooltip('Cart'));
    expect(find.text('Your cart'), findsOneWidget);
    expect(
      find.text('Your cart is empty. Explore handmade crafts to add items.'),
      findsOneWidget,
    );
    await _tap(tester, find.text('Browse market'));

    // Open product detail and add to cart.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -180));
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Clay diya set'));
    await _tap(tester, find.text('Add to cart'));
    expect(find.text('Added to cart.'), findsOneWidget);
    expect(find.text('1 in cart'), findsOneWidget);

    await _tap(tester, find.text('View cart'));
    expect(find.text('Clay diya set'), findsOneWidget);
    expect(find.text('₹249'), findsWidgets);

    // Increase and decrease quantity, verify subtotal updates cleanly.
    await _tap(tester, find.byTooltip('Increase quantity'));
    expect(find.text('2'), findsOneWidget);
    expect(find.text('₹498'), findsWidgets);

    await _tap(tester, find.byTooltip('Decrease quantity'));
    expect(find.text('1'), findsOneWidget);
    expect(find.text('₹249'), findsWidgets);

    await _tap(tester, find.byTooltip('Remove item'));
    expect(
      find.text('Your cart is empty. Explore handmade crafts to add items.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'multi-shop checkout handles partial failure safely and records demo order history',
    (tester) async {
      SharedPreferences.setMockInitialValues({'mode': 'buyer'});
      final prefs = await SharedPreferences.getInstance();
      final orders = _PartialUiOrderRepository(prefs)
        ..failingShopIds.add('shop_thread_and_loom');
      final store = MarketStore(prefs, orderRepository: orders);
      addTearDown(store.dispose);

      // Seed cart items across two shops.
      await store.addToCart(catalog[0]); // Lakshmi Pottery - ₹249
      await store.addToCart(catalog[1]); // Thread & Loom - ₹1,249

      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(KarigarApp(store: store));
      await tester.pumpAndSettle();

      await _tap(tester, find.byTooltip('Cart'));
      expect(find.text('Lakshmi Pottery'), findsOneWidget);
      expect(find.text('Thread & Loom'), findsOneWidget);
      expect(find.text('Orders by shop (2 separate orders)'), findsOneWidget);
      expect(
        find.text('Demo checkout — no real payment collected'),
        findsWidgets,
      );
      expect(find.text('₹1,498'), findsOneWidget);

      // Trigger multi-shop checkout where Thread & Loom fails once.
      await _tap(tester, find.text('Place demo orders'));
      expect(find.text('Some shop orders need attention'), findsWidgets);
      expect(
        find.text(
          'Completed shop orders were removed from your cart and will not be ordered again on retry.',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'Could not complete order for Thread & Loom. Check stock or try again.',
        ),
        findsOneWidget,
      );
      expect(store.cart.items.map((e) => e.product.shopId).toList(), [
        'shop_thread_and_loom',
      ]);

      // Fix transient failure and retry remaining shop only.
      orders.failingShopIds.clear();
      await _tap(tester, find.text('Retry remaining shops'));
      expect(orders.attemptedShopIds, [
        'shop_lakshmi_pottery',
        'shop_thread_and_loom',
        'shop_thread_and_loom',
      ]);
      expect(find.text('Orders placed'), findsOneWidget);
      expect(store.cart.isEmpty, isTrue);

      // Verify Hindi localization in CartPage receipts and Profile order history.
      await _tap(tester, find.byTooltip('Language'));
      await _tap(tester, find.text('हिन्दी'));
      expect(find.text('ऑर्डर हो गए'), findsOneWidget);
      expect(find.text('डेमो भुगतान — कोई पैसे नहीं लिए गए'), findsOneWidget);

      await _tap(tester, find.text('खरीदारी जारी रखें'));
      await _tap(tester, find.text('प्रोफ़ाइल'));
      expect(find.text('ऑर्डर इतिहास'), findsOneWidget);
      expect(find.text('मिट्टी के दीये'), findsOneWidget);
      expect(find.text('बुनी हुई साड़ी'), findsOneWidget);

      // Open receipt dialog for an order in Demo Mode.
      await _tap(tester, find.text('बुनी हुई साड़ी'));
      expect(find.text('ऑर्डर रसीद'), findsOneWidget);
      expect(
        find.text('भुगतान: डेमो भुगतान — कोई पैसे नहीं लिए गए'),
        findsOneWidget,
      );
      await _tap(tester, find.text('ठीक है'));
      expect(find.byType(CartPage), findsNothing);
    },
  );

  testWidgets(
    'View cart snackbar action navigates safely even after leaving product page',
    (tester) async {
      SharedPreferences.setMockInitialValues({'mode': 'buyer'});
      final prefs = await SharedPreferences.getInstance();
      final store = MarketStore(prefs);
      addTearDown(store.dispose);

      await tester.binding.setSurfaceSize(const Size(430, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(KarigarApp(store: store));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -180));
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Clay diya set'));
      await _tap(tester, find.text('Add to cart'));

      // Leave ProductDetailPage before tapping the lingering SnackBar action.
      await tester.pageBack();
      await tester.pumpAndSettle();
      await _tap(tester, find.text('View cart'));
      expect(find.byType(CartPage), findsOneWidget);
      expect(find.text('Clay diya set'), findsOneWidget);
    },
  );
}
