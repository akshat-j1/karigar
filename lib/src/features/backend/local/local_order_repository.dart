import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/contracts/contracts.dart';
import '../../../core/contracts/seller_tools.dart';
import '../../../core/repositories/repositories.dart';
import 'local_catalog_repository.dart';
import 'seed_data.dart';

/// SharedPreferences-backed implementation of [OrderRepository].
///
/// Preserves compatibility with the starter's `{'id': ..., 'date': ...}` order
/// entries while supporting full multi-item [Order] serialization.
class LocalOrderRepository implements OrderRepository {
  LocalOrderRepository(this._prefs, {List<Product>? knownProducts})
    : _knownProducts = knownProducts ?? catalog {
    _hydrate();
  }

  static const _ordersKey = 'orders';
  final SharedPreferences? _prefs;
  final List<Product> _knownProducts;
  final List<Order> _orders = [];
  final Set<String> _stockTracked = {};
  LocalCatalogRepository? _inventory;
  bool _writing = false;

  void bindDemoInventory(LocalCatalogRepository catalog) {
    _inventory = catalog;
    catalog.demoUnitsSold = (productId) => _orders
        .where(
          (order) =>
              _stockTracked.contains(order.id) &&
              order.status != OrderStatus.cancelled,
        )
        .expand((order) => order.items)
        .where((item) => item.productId == productId)
        .fold(0, (total, item) => total + item.quantity);
  }

  void _hydrate() {
    for (final entry in _prefs?.getStringList(_ordersKey) ?? const <String>[]) {
      try {
        final decoded = jsonDecode(entry);
        if (decoded is! Map<String, dynamic>) continue;
        if (decoded.containsKey('items')) {
          final order = Order.fromJson(decoded);
          _orders.add(order);
          if (decoded['stockTracked'] == true) _stockTracked.add(order.id);
          continue;
        }
        final product = _knownProducts
            .where((item) => item.id == decoded['id'])
            .firstOrNull;
        final rawDate = decoded['date'];
        final date = rawDate is String ? DateTime.tryParse(rawDate) : null;
        if (product != null && date != null) {
          _orders.add(
            _orderFromProduct(product, date, buyerUserId: demoBuyerUserId),
          );
        }
      } catch (_) {
        // Skip malformed persisted entries rather than crashing app startup.
      }
    }
  }

  @override
  List<Order> get cachedOrders => List.unmodifiable(_orders);

  Future<void> transition(String id, OrderStatus status) async {
    final index = _orders.indexWhere((order) => order.id == id);
    if (index < 0 ||
        !nextSellerOrderStatuses(_orders[index].status).contains(status)) {
      throw StateError('Invalid order transition');
    }
    final updated = Order.fromJson({
      ..._orders[index].toJson(),
      'status': status.name,
    });
    final next = [..._orders]..[index] = updated;
    await _save(next);
  }

  @override
  Future<List<Order>> listOrdersForShop(String shopId) async => _orders.reversed
      .where((order) => order.shopId == shopId)
      .toList(growable: false);

  @override
  Future<List<Order>> listOrdersForBuyer(String buyerUserId) async => _orders
      .reversed
      .where((order) => order.buyerUserId == buyerUserId)
      .toList(growable: false);

  @override
  Future<Order> placeSingleProductOrder({
    required String buyerUserId,
    required Product product,
    int quantity = 1,
    DateTime? now,
  }) async {
    final placedAt = now ?? DateTime.now();
    final order = _orderFromProduct(
      product,
      placedAt,
      buyerUserId: buyerUserId,
      quantity: quantity,
    );
    return _place(order);
  }

  @override
  Future<Order> placeCartOrder({
    required String buyerUserId,
    required Cart cart,
    DateTime? now,
  }) async {
    if (cart.isEmpty) {
      throw StateError('Cannot place an order with an empty cart');
    }
    final first = cart.items.first.product;
    if (cart.items.any((item) => item.product.shopId != first.shopId)) {
      throw ArgumentError('An order must contain items from one shop');
    }
    for (final item in cart.items) {
      if (!item.product.moderationStatus.isPubliclyVisible ||
          item.product.stockCount < item.quantity) {
        throw StateError('Product unavailable');
      }
    }
    final placedAt = now ?? DateTime.now();
    final items = [
      for (var i = 0; i < cart.items.length; i++)
        OrderItem(
          id: 'item_${placedAt.microsecondsSinceEpoch}_$i',
          productId: cart.items[i].product.id,
          productTitleEn: cart.items[i].product.en,
          productTitleHi: cart.items[i].product.hi,
          shopId: cart.items[i].product.shopId,
          shopName: cart.items[i].product.shop,
          sellerUserId: cart.items[i].product.sellerUserId,
          unitPriceInr: cart.items[i].product.price,
          quantity: cart.items[i].quantity,
          photo: cart.items[i].product.photo,
        ),
    ];
    final order = Order(
      id: 'demo_ord_${placedAt.microsecondsSinceEpoch}',
      buyerUserId: buyerUserId,
      shopId: first.shopId,
      shopName: first.shop,
      sellerUserId: first.sellerUserId,
      items: items,
      placedAt: placedAt,
      status: OrderStatus.demoPlaced,
      paymentStatus: PaymentStatus.simulated,
      isDemo: true,
    );
    return _place(order);
  }

  Future<Order> _place(Order order) async {
    for (final item in order.items) {
      if (item.quantity <= 0 || item.quantity > Cart.maxLineQuantity) {
        throw ArgumentError.value(
          item.quantity,
          'quantity',
          'Invalid quantity',
        );
      }
    }
    final inventory = _inventory;
    if (inventory != null) {
      final available = {
        for (final product in inventory.currentPublicCatalog)
          product.id: product.stockCount,
      };
      for (final item in order.items) {
        final remaining = (available[item.productId] ?? 0) - item.quantity;
        if (item.quantity <= 0 || remaining < 0) {
          throw StateError('Product unavailable');
        }
        available[item.productId] = remaining;
      }
    }
    await _save([
      ..._orders,
      order,
    ], track: inventory == null ? null : order.id);
    return order;
  }

  Future<void> _save(List<Order> nextOrders, {String? track}) async {
    if (_writing) throw StateError('An order update is already in progress');
    _writing = true;
    try {
      final encoded = nextOrders
          .map(
            (order) => jsonEncode({
              ...order.toJson(),
              if (order.id == track || _stockTracked.contains(order.id))
                'stockTracked': true,
            }),
          )
          .toList(growable: false);
      if (await _prefs?.setStringList(_ordersKey, encoded) == false) {
        throw StateError('Unable to save demo order');
      }
      if (track != null) _stockTracked.add(track);
      _orders
        ..clear()
        ..addAll(nextOrders);
    } finally {
      _writing = false;
    }
  }

  Order _orderFromProduct(
    Product product,
    DateTime placedAt, {
    required String buyerUserId,
    int quantity = 1,
  }) => Order(
    id: 'demo_ord_${placedAt.microsecondsSinceEpoch}_${product.id}',
    buyerUserId: buyerUserId,
    shopId: product.shopId,
    shopName: product.shop,
    sellerUserId: product.sellerUserId,
    items: [
      OrderItem(
        id: 'item_${placedAt.microsecondsSinceEpoch}_${product.id}',
        productId: product.id,
        productTitleEn: product.en,
        productTitleHi: product.hi,
        shopId: product.shopId,
        shopName: product.shop,
        sellerUserId: product.sellerUserId,
        unitPriceInr: product.price,
        quantity: quantity,
        photo: product.photo,
      ),
    ],
    placedAt: placedAt,
    status: OrderStatus.demoPlaced,
    paymentStatus: PaymentStatus.simulated,
    isDemo: true,
  );
}
