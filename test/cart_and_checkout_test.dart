import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/src/core/contracts/contracts.dart';
import 'package:karigar/src/core/market_store.dart';
import 'package:karigar/src/features/backend/local/local_auth_repository.dart';
import 'package:karigar/src/features/backend/local/local_cart_repository.dart';
import 'package:karigar/src/features/backend/local/local_catalog_repository.dart';
import 'package:karigar/src/features/backend/local/local_order_repository.dart';
import 'package:karigar/src/features/backend/local/seed_data.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _PartialFailOrderRepository extends LocalOrderRepository {
  _PartialFailOrderRepository(super.prefs);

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
      throw StateError('Transient failure for $shopId');
    }
    return super.placeCartOrder(buyerUserId: buyerUserId, cart: cart, now: now);
  }
}

class _DelayedCartOrderRepository extends LocalOrderRepository {
  _DelayedCartOrderRepository(super.prefs);

  final Completer<void> gate = Completer<void>();

  @override
  Future<Order> placeCartOrder({
    required String buyerUserId,
    required Cart cart,
    DateTime? now,
  }) async {
    await gate.future;
    return super.placeCartOrder(buyerUserId: buyerUserId, cart: cart, now: now);
  }
}

class _FlakySaveCartRepository extends LocalCartRepository {
  _FlakySaveCartRepository({super.prefs, super.catalog, super.isDemo});

  bool failOnEmptyOrPartial = false;

  @override
  Future<Cart> saveCart(String userId, Cart cart) async {
    if (failOnEmptyOrPartial) {
      throw StateError('Simulated cart save failure');
    }
    return super.saveCart(userId, cart);
  }
}

void main() {
  test(
    'cart quantity can be reduced after stock drops below the cart quantity',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final catalogRepo = LocalCatalogRepository();
      final store = MarketStore(prefs, catalogRepository: catalogRepo);
      addTearDown(store.dispose);
      final product = store.publicCatalog.firstWhere(
        (item) => item.stockCount >= 5,
      );
      await store.addToCart(product, quantity: 5);
      await catalogRepo.saveSellerProduct(product.copyWith(stockCount: 2));
      await store.updateCartQuantity(product.id, 4);
      expect(store.cart.items.single.quantity, 4);
      await expectLater(
        store.updateCartQuantity(product.id, 5),
        throwsStateError,
      );
      expect((await store.checkoutCart()).orders, isEmpty);
      await store.updateCartQuantity(product.id, 2);
      expect(store.cart.items.single.quantity, 2);
    },
  );

  group('LocalCartRepository persistence and validation', () {
    test(
      'persists cart across restarts and skips malformed or sold-out rows',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

        final repo = LocalCartRepository(prefs: prefs);
        final diya = catalog[0];
        final sari = catalog[1];
        await repo.saveCart(
          demoBuyerUserId,
          const Cart().addItem(diya, quantity: 2).addItem(sari, quantity: 1),
        );

        final restored = LocalCartRepository(prefs: prefs);
        expect(restored.cachedCart.totalItems, 3);
        expect(restored.cachedCart.subtotalInr, diya.price * 2 + sari.price);

        // Inject malformed and invalid rows alongside a valid row.
        await prefs.setStringList('cart', [
          'not-json',
          jsonEncode({'productId': 'unknown_id', 'quantity': 1}),
          jsonEncode({'productId': diya.id, 'quantity': 0}),
          jsonEncode({'productId': diya.id, 'quantity': 20000}),
          jsonEncode({'productId': sari.id, 'quantity': 5}),
        ]);

        final lowStockSari = sari.copyWith(stockCount: 2);
        final soldOutDiya = diya.copyWith(stockCount: 0);
        final clamped = LocalCartRepository(
          prefs: prefs,
          knownProducts: [soldOutDiya, lowStockSari],
        );
        expect(clamped.cachedCart.items.length, 1);
        expect(clamped.cachedCart.items.single.product.id, sari.id);
        expect(clamped.cachedCart.items.single.quantity, 2);

        await clamped.clearCart(demoBuyerUserId);
        expect(LocalCartRepository(prefs: prefs).cachedCart.isEmpty, isTrue);
      },
    );

    test('rejects invalid line quantities and over-limit carts', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = LocalCartRepository(prefs: prefs);
      final diya = catalog.first;

      await expectLater(
        repo.saveCart(
          demoBuyerUserId,
          Cart(items: [CartItem(product: diya, quantity: 0)]),
        ),
        throwsArgumentError,
      );
      await expectLater(
        repo.saveCart(
          demoBuyerUserId,
          Cart(
            items: [
              CartItem(product: diya, quantity: Cart.maxLineQuantity + 1),
            ],
          ),
        ),
        throwsArgumentError,
      );
    });
  });

  group('MarketStore cart operations and stock constraints', () {
    test('supports add, update, remove, clear, and restart restore', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = MarketStore(prefs);
      addTearDown(store.dispose);

      final diya = store.publicCatalog.first; // stock 10
      await store.addToCart(diya, quantity: 2);
      expect(store.cart.totalItems, 2);

      await store.updateCartQuantity(diya.id, 4);
      expect(store.cart.items.single.quantity, 4);

      final restored = MarketStore(prefs);
      addTearDown(restored.dispose);
      expect(restored.cart.totalItems, 4);
      expect(restored.cart.items.single.product.id, diya.id);

      await restored.updateCartQuantity(diya.id, 0);
      expect(restored.cart.isEmpty, isTrue);

      await restored.addToCart(diya, quantity: 1);
      await restored.removeFromCart(diya.id);
      expect(restored.cart.isEmpty, isTrue);

      await restored.addToCart(diya, quantity: 1);
      await restored.clearCart();
      expect(restored.cart.isEmpty, isTrue);
    });

    test(
      'rejects invalid quantities, sold-out items, and unapproved items',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final store = MarketStore(prefs);
        addTearDown(store.dispose);

        final diya = store.publicCatalog.first;
        await expectLater(
          store.addToCart(diya, quantity: 0),
          throwsArgumentError,
        );
        await expectLater(
          store.addToCart(diya, quantity: -2),
          throwsArgumentError,
        );
        await expectLater(
          store.addToCart(diya, quantity: 11),
          throwsStateError,
        );

        final soldOut = diya.copyWith(stockCount: 0);
        await expectLater(
          store.addToCart(soldOut, quantity: 1),
          throwsStateError,
        );

        final pending = diya.copyWith(
          moderationStatus: ProductModerationStatus.pendingReview,
        );
        await expectLater(
          store.addToCart(pending, quantity: 1),
          throwsStateError,
        );

        await store.addToCart(diya, quantity: 3);
        await expectLater(
          store.updateCartQuantity(diya.id, 11),
          throwsStateError,
        );
      },
    );
  });

  group('Multi-shop checkout, partial failure recovery, and concurrency', () {
    test(
      'splits multi-shop cart into separate per-shop orders and updates stock',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final store = MarketStore(prefs);
        addTearDown(store.dispose);

        final diya = catalog[0]; // Lakshmi Pottery
        final sari = catalog[1]; // Thread & Loom
        final vase = catalog[2]; // Lakshmi Pottery
        final basket = catalog[3]; // Kora Studio

        await store.addToCart(diya, quantity: 2);
        await store.addToCart(sari, quantity: 1);
        await store.addToCart(vase, quantity: 1);
        await store.addToCart(basket, quantity: 1);

        final result = await store.checkoutCart(
          now: DateTime.utc(2026, 11, 28, 12, 0),
        );
        expect(result.isComplete, isTrue);
        expect(result.hasFailures, isFalse);
        expect(result.orders.length, 3);
        expect(store.cart.isEmpty, isTrue);

        final lakshmiOrder = result.orders.firstWhere(
          (order) => order.shopId == demoSellerShopId,
        );
        expect(lakshmiOrder.items.length, 2);
        expect(lakshmiOrder.totalInr, diya.price * 2 + vase.price);

        // Seller Studio for Lakshmi Pottery sees its 1 order (2 lines).
        expect(store.sellerOrderRecords.length, 1);
        expect(store.sellerOrders.length, 2);

        // Demo stock decremented across all 3 shops.
        final updatedDiya = store.publicCatalog.firstWhere(
          (p) => p.id == diya.id,
        );
        final updatedSari = store.publicCatalog.firstWhere(
          (p) => p.id == sari.id,
        );
        expect(updatedDiya.stockCount, 8);
        expect(updatedSari.stockCount, 9);
      },
    );

    test('partial failure keeps only failed shop items and never double-buys on retry', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final orders = _PartialFailOrderRepository(prefs)
        ..failingShopIds.add('shop_thread_and_loom');
      final store = MarketStore(prefs, orderRepository: orders);
      addTearDown(store.dispose);

      final diya = catalog[0]; // shop_lakshmi_pottery
      final sari = catalog[1]; // shop_thread_and_loom
      final basket = catalog[3]; // shop_kora_studio

      await store.addToCart(diya, quantity: 1);
      await store.addToCart(sari, quantity: 2);
      await store.addToCart(basket, quantity: 1);

      final firstAttempt = await store.checkoutCart();
      expect(firstAttempt.isPartial, isTrue);
      expect(firstAttempt.orders.length, 2);
      expect(firstAttempt.failedItems.map((i) => i.product.id), [sari.id]);
      expect(store.lastError, isNotNull);

      // Persisted cart now holds only the failed shop's item.
      expect(store.cart.items.map((i) => i.product.id), [sari.id]);
      final restarted = MarketStore(prefs);
      addTearDown(restarted.dispose);
      expect(restarted.cart.items.map((i) => i.product.id), [sari.id]);

      // Clear transient failure and retry: only Thread & Loom is attempted.
      orders.failingShopIds.clear();
      orders.attemptedShopIds.clear();
      final retryAttempt = await store.checkoutCart();
      expect(retryAttempt.isComplete, isTrue);
      expect(retryAttempt.orders.length, 1);
      expect(retryAttempt.orders.single.shopId, 'shop_thread_and_loom');
      expect(orders.attemptedShopIds, ['shop_thread_and_loom']);
      expect(store.cart.isEmpty, isTrue);
      expect(store.lastError, isNull);
    });

    test(
      'preserves purchased-item removal in memory even if cart save fails',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final auth = LocalAuthRepository(
          initialUser: demoBuyerAccount.copyWith(isDemo: false),
        );
        final catalogRepo = LocalCatalogRepository();
        final cartRepo = _FlakySaveCartRepository(
          prefs: prefs,
          catalog: catalogRepo,
          isDemo: false,
        );
        final orders = _PartialFailOrderRepository(prefs)
          ..failingShopIds.add('shop_thread_and_loom');
        final store = MarketStore(
          prefs,
          isDemo: false,
          authRepository: auth,
          catalogRepository: catalogRepo,
          cartRepository: cartRepo,
          orderRepository: orders,
        );
        addTearDown(store.dispose);

        await store.refresh();
        await store.addToCart(catalog[0], quantity: 1);
        await store.addToCart(catalog[1], quantity: 1);

        // Fail remote cart save during checkout so refresh() sees stale saved cart.
        cartRepo.failOnEmptyOrPartial = true;
        final attempt = await store.checkoutCart();
        expect(attempt.isPartial, isTrue);
        expect(store.cart.items.map((i) => i.product.id), [catalog[1].id]);
      },
    );

    test('prevents duplicate concurrent checkout and rejects mixed-shop single order', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final orders = _DelayedCartOrderRepository(prefs);
      final store = MarketStore(prefs, orderRepository: orders);
      addTearDown(store.dispose);

      await expectLater(store.checkoutCart(), throwsStateError);

      await store.addToCart(catalog[0], quantity: 1);
      final inFlight = store.checkoutCart();
      expect(store.isSavingOrder, isTrue);

      await expectLater(store.checkoutCart(), throwsStateError);

      orders.gate.complete();
      final result = await inFlight;
      expect(result.isComplete, isTrue);
      expect(store.isSavingOrder, isFalse);

      // Direct LocalOrderRepository.placeCartOrder rejects mixed shops.
      final mixedCart = const Cart().addItem(catalog[0]).addItem(catalog[1]);
      await expectLater(
        orders.placeCartOrder(buyerUserId: demoBuyerUserId, cart: mixedCart),
        throwsArgumentError,
      );
    });
  });
}
