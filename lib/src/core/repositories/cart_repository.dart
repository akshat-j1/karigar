import '../contracts/contracts.dart';

/// Boundary for buyer shopping cart persistence.
abstract class CartRepository {
  Cart get cachedCart;
  Future<Cart> loadCart(String userId);
  Future<Cart> saveCart(String userId, Cart cart);
  Future<void> clearCart(String userId);
}
