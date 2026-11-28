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
  Iterable<SellerShop> get shops => _shops.values;

  SellerShop? get demoShop => _shops[demoSellerShopId];

  @override
  Future<SellerShop?> getShopById(String shopId) async => _shops[shopId];

  @override
  Future<SellerShop?> getShopForOwner(String ownerUserId) async => _shops.values
      .where((shop) => shop.ownerUserId == ownerUserId)
      .firstOrNull;

  @override
  Future<SellerShop> upsertShopProfile(SellerShop shop) async {
    if (shop.id.isEmpty) {
      shop = shop.copyWith(id: 'shop_${shop.ownerUserId}');
    }
    _shops[shop.id] = shop;
    return shop;
  }

  @override
  Future<SellerShop> submitForVerification(SellerShop details) async {
    final id = details.id.isEmpty ? 'shop_${details.ownerUserId}' : details.id;
    final current = _shops[id];
    if (details.city?.trim().isNotEmpty != true ||
        details.categories.length != 1 ||
        (current != null &&
            current.approvalStatus != SellerApprovalStatus.rejected &&
            (current.approvalStatus != SellerApprovalStatus.pending ||
                current.verificationSubmittedAt != null))) {
      throw StateError('Shop cannot be submitted');
    }
    final updated = details.copyWith(
      id: id,
      approvalStatus: SellerApprovalStatus.pending,
      clearReviewOutcomeReason: true,
      verificationSubmittedAt: DateTime.now().toUtc(),
    );
    _shops[id] = updated;
    return updated;
  }
}
