import '../contracts/contracts.dart';

/// Boundary for order persistence across local demo storage and Supabase.
abstract class OrderRepository {
  /// Synchronous snapshot of loaded orders for immediate UI rendering.
  List<Order> get cachedOrders;

  Future<List<Order>> listOrdersForShop(String shopId);
  Future<List<Order>> listOrdersForBuyer(String buyerUserId);

  /// Places a single-product order (used by the starter demo checkout).
  Future<Order> placeSingleProductOrder({
    required String buyerUserId,
    required Product product,
    int quantity = 1,
    DateTime? now,
  });

  /// Places an order from a multi-item [Cart].
  Future<Order> placeCartOrder({
    required String buyerUserId,
    required Cart cart,
    DateTime? now,
  });
}
