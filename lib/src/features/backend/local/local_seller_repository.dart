import '../../../core/contracts/contracts.dart';
import '../../../core/repositories/repositories.dart';
import 'seed_data.dart';

/// Local demo implementation of [SellerRepository].
class LocalSellerRepository implements SellerRepository {
  LocalSellerRepository({List<SellerShop>? initialShops})
    : _shops = {
        for (final shop in initialShops ?? demoSellerShops) shop.id: shop,
      };

  final Map<String, SellerShop> _shops;

  SellerShop? get demoShop => _shops[demoSellerShopId];

  @override
  Future<SellerShop?> getShopById(String shopId) async => _shops[shopId];

  @override
  Future<SellerShop?> getShopForOwner(String ownerUserId) async => _shops.values
      .where((shop) => shop.ownerUserId == ownerUserId)
      .firstOrNull;

  @override
  Future<SellerShop> upsertShopProfile(SellerShop shop) async {
    _shops[shop.id] = shop;
    return shop;
  }

  @override
  Future<SellerShop> submitForVerification(String shopId) async {
    final existing = _shops[shopId];
    if (existing == null) {
      throw StateError('Unknown shop: $shopId');
    }
    final updated = existing.copyWith(
      approvalStatus: SellerApprovalStatus.pending,
    );
    _shops[shopId] = updated;
    return updated;
  }
}
