import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/contracts/contracts.dart';
import '../../../core/repositories/repositories.dart';

class SupabaseCartRepository implements CartRepository {
  SupabaseCartRepository(this._client, this._catalog);

  final SupabaseClient _client;
  final CatalogRepository _catalog;
  Cart _cart = const Cart(isDemo: false);
  String? _owner;

  @override
  Cart get cachedCart => _owner == _client.auth.currentUser?.id
      ? _cart
      : const Cart(isDemo: false);

  @override
  Future<Cart> loadCart(String userId) async {
    _requireUser(userId);
    final rows = await _client
        .from('cart_items')
        .select('product_id, quantity')
        .eq('user_id', userId);
    final products = {
      for (final item in _catalog.currentPublicCatalog) item.id: item,
    };
    final cart = Cart(
      items: List.unmodifiable([
        for (final row in rows)
          if (products[row['product_id']] case final product?)
            CartItem(product: product, quantity: row['quantity'] as int),
      ]),
      isDemo: false,
    );
    _requireUser(userId);
    _cart = cart;
    _owner = userId;
    return cart;
  }

  @override
  Future<Cart> saveCart(String userId, Cart cart) async {
    _requireUser(userId);
    await _client.rpc<void>(
      'replace_cart',
      params: {
        'p_items': [
          for (final line in cart.items)
            {'product_id': line.product.id, 'quantity': line.quantity},
        ],
      },
    );
    _requireUser(userId);
    _cart = cart;
    _owner = userId;
    return cart;
  }

  @override
  Future<void> clearCart(String userId) async {
    await saveCart(userId, const Cart(isDemo: false));
  }

  void _requireUser(String userId) {
    if (_client.auth.currentUser?.id != userId) {
      throw StateError('Cart belongs to the signed-in user');
    }
  }
}
