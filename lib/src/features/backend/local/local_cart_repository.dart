import '../../../core/contracts/contracts.dart';
import '../../../core/repositories/repositories.dart';

/// In-memory local implementation of [CartRepository] for the starter baseline.
class LocalCartRepository implements CartRepository {
  Cart _cart = const Cart(isDemo: true);

  @override
  Cart get cachedCart => _cart;

  @override
  Future<Cart> loadCart(String userId) async => _cart;

  @override
  Future<Cart> saveCart(String userId, Cart cart) async {
    _cart = cart;
    return _cart;
  }

  @override
  Future<void> clearCart(String userId) async {
    _cart = _cart.clear();
  }
}
