import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/contracts/contracts.dart';
import '../../../core/repositories/repositories.dart';
import 'request_id.dart';
import 'row_mappers.dart';

class SupabaseOrderRepository implements OrderRepository {
  SupabaseOrderRepository(this._client, this._preferences);

  static const _selection = '*, order_items(*)';
  final SupabaseClient _client;
  final SharedPreferences _preferences;
  final _pending = <String, Future<Order>>{};
  List<Order> _buyerOrders = const [];
  List<Order> _sellerOrders = const [];
  String? _owner;

  @override
  List<Order> get cachedOrders {
    if (_owner != _client.auth.currentUser?.id) return const [];
    final orders = {
      for (final order in [..._buyerOrders, ..._sellerOrders]) order.id: order,
    }.values.toList()..sort((a, b) => a.placedAt.compareTo(b.placedAt));
    return List.unmodifiable(orders);
  }

  @override
  Future<List<Order>> listOrdersForShop(String shopId) async {
    final userId = _client.auth.currentUser!.id;
    final orders = await _list('shop_id', shopId, 'seller_user_id', userId);
    _bindUser(userId);
    _sellerOrders = orders;
    return orders;
  }

  @override
  Future<List<Order>> listOrdersForBuyer(String buyerUserId) async {
    _bindUser(buyerUserId);
    final orders = await _list('buyer_user_id', buyerUserId);
    _bindUser(buyerUserId);
    _buyerOrders = orders;
    return orders;
  }

  Future<List<Order>> _list(
    String column,
    String value, [
    String? ownerColumn,
    String? ownerId,
  ]) async {
    var query = _client.from('orders').select(_selection).eq(column, value);
    if (ownerColumn != null) query = query.eq(ownerColumn, ownerId!);
    final rows = await query.order('placed_at', ascending: true);
    return List.unmodifiable(rows.map(orderFromRow));
  }

  @override
  Future<Order> placeSingleProductOrder({
    required String buyerUserId,
    required Product product,
    int quantity = 1,
    DateTime? now,
  }) => _place(buyerUserId, [CartItem(product: product, quantity: quantity)]);

  @override
  Future<Order> placeCartOrder({
    required String buyerUserId,
    required Cart cart,
    DateTime? now,
  }) => _place(buyerUserId, cart.items);

  Future<Order> _place(String buyerUserId, List<CartItem> items) {
    _bindUser(buyerUserId);
    if (items.isEmpty ||
        items.any(
          (item) => item.product.shopId != items.first.product.shopId,
        )) {
      throw ArgumentError('An order must contain items from one shop');
    }
    final lines = <String, int>{};
    for (final item in items) {
      lines.update(
        item.product.id,
        (value) => value + item.quantity,
        ifAbsent: () => item.quantity,
      );
    }
    final ids = lines.keys.toList()..sort();
    final entry =
        'checkout.$buyerUserId.${ids.map((id) => '$id=${lines[id]}').join(',')}';
    return _pending.putIfAbsent(
      entry,
      () =>
          _submitOrder(buyerUserId, entry, [
            for (final id in ids) {'product_id': id, 'quantity': lines[id]},
          ]).whenComplete(() {
            _pending.remove(entry);
          }),
    );
  }

  Future<Order> _submitOrder(
    String buyerUserId,
    String entry,
    List<Map<String, Object?>> items,
  ) async {
    var key = _preferences.getString(entry);
    if (key == null) {
      key = newRequestId();
      if (!await _preferences.setString(entry, key)) {
        throw StateError('Unable to persist checkout retry key');
      }
    }
    _bindUser(buyerUserId);
    final placed = await _client
        .rpc(
          'place_order',
          params: {'p_idempotency_key': key, 'p_items': items},
        )
        .select('id')
        .single();
    _bindUser(buyerUserId);
    // The RPC statement's outer query cannot see newly inserted order items.
    final row = await _client
        .from('orders')
        .select(_selection)
        .eq('id', placed['id'] as String)
        .single();
    final order = orderFromRow(row);
    await _preferences.remove(entry);
    _bindUser(buyerUserId);
    _buyerOrders = [
      ..._buyerOrders.where((previous) => previous.id != order.id),
      order,
    ];
    return order;
  }

  void _bindUser(String userId) {
    if (_client.auth.currentUser?.id != userId) {
      throw StateError('Orders belong to the signed-in user');
    }
    if (_owner == userId) return;
    _buyerOrders = const [];
    _sellerOrders = const [];
    _owner = userId;
  }
}
