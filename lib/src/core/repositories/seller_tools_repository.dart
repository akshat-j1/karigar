import '../contracts/contracts.dart';
import '../contracts/seller_tools.dart';

abstract interface class SellerToolsRepository {
  Future<List<ReviewItem>> listPendingReviews(ReviewTarget target);
  Future<void> review(
    ReviewItem item, {
    required bool approved,
    String? reason,
  });
  Future<void> transitionOrder(Order order, OrderStatus status);
  Future<void> setStock(Product product, int stock);
  Future<SellerEarnings> earnings(String shopId, DateTime localDayStart);
  Future<List<KhataEntry>> listKhata(String shopId);
  Future<void> addKhata(
    String shopId,
    String customer,
    int amount,
    KhataDirection direction,
    String? note,
  );
  Future<void> markKhataPaid(String shopId, String entryId);
}
