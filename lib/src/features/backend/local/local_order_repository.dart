import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/contracts/contracts.dart';
import '../../../core/contracts/seller_tools.dart';
import '../../../core/repositories/repositories.dart';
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
  final SharedPreferences _prefs;
  final List<Product> _knownProducts;
  final List<Order> _orders = [];

  void _hydrate() {
    for (final entry in _prefs.getStringList(_ordersKey) ?? const <String>[]) {
      try {
        final decoded = jsonDecode(entry);
        if (decoded is! Map<String, dynamic>) continue;
        if (decoded.containsKey('items')) {
          _orders.add(Order.fromJson(decoded));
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
    await _persistOrders(next);
    _orders[index] = updated;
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
    await _persistOrders([..._orders, order]);
    _orders.add(order);
    return order;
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
    final placedAt = now ?? DateTime.now();
    final first = cart.items.first.product;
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
    await _persistOrders([..._orders, order]);
    _orders.add(order);
    return order;
  }

  Future<void> _persistOrders(List<Order> nextOrders) async {
    final encoded = nextOrders
        .map((order) => jsonEncode(order.toJson()))
        .toList(growable: false);
    if (!await _prefs.setStringList(_ordersKey, encoded)) {
      throw StateError('Unable to save demo order');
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
