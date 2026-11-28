import '../../../core/contracts/contracts.dart';
import '../../../core/contracts/seller_tools.dart';
import '../../../core/repositories/repositories.dart';
import '../../../core/repositories/seller_tools_repository.dart';
import 'local_catalog_repository.dart';
import 'local_order_repository.dart';
import 'local_seller_repository.dart';

class LocalSellerToolsRepository implements SellerToolsRepository {
  LocalSellerToolsRepository(
    this._auth,
    this._shops,
    this._catalog,
    this._orders,
  );
  final AuthRepository _auth;
  final SellerRepository _shops;
  final CatalogRepository _catalog;
  final OrderRepository _orders;
  final _khata = <String, List<KhataEntry>>{};
  int _nextEntry = 0;

  void _requireAdmin() {
    if (_auth.currentUser?.isAdmin != true) {
      throw StateError('Administrator required');
    }
  }

  Future<void> _requireShop(String shopId) async {
    final actor = _auth.currentUser;
    final shop = await _shops.getShopById(shopId);
    if (actor == null ||
        _auth.currentUser?.id != actor.id ||
        shop == null ||
        shop.ownerUserId != actor.id && !actor.isDemo) {
      throw StateError('Shop not available');
    }
  }

  @override
  Future<List<ReviewItem>> listPendingReviews(ReviewTarget target) async {
    _requireAdmin();
    final shops = _shops;
    if (shops is! LocalSellerRepository) return const [];
    if (target == ReviewTarget.seller) {
      return [
        for (final shop in shops.shops)
          if (shop.approvalStatus == SellerApprovalStatus.pending &&
              shop.verificationSubmittedAt != null)
            ReviewItem(
              id: shop.id,
              target: target,
              title: shop.shopName,
              subtitle: shop.artisanName,
            ),
      ];
    }
    return [
      for (final shop in shops.shops)
        for (final product in await _catalog.listSellerProducts(shop.id))
          if (product.moderationStatus == ProductModerationStatus.pendingReview)
            ReviewItem(
              id: product.id,
              target: target,
              title: product.en,
              subtitle: shop.shopName,
            ),
    ];
  }

  @override
  Future<void> review(
    ReviewItem item, {
    required bool approved,
    String? reason,
  }) async {
    _requireAdmin();
    if (!approved && (reason?.trim().isEmpty ?? true)) {
      throw ArgumentError('A reason is required');
    }
    if (item.target == ReviewTarget.seller) {
      final shop = await _shops.getShopById(item.id);
      if (shop?.approvalStatus != SellerApprovalStatus.pending ||
          shop?.verificationSubmittedAt == null) {
        throw StateError('Seller is not pending');
      }
      final updated = await _shops.upsertShopProfile(
        shop!.copyWith(
          approvalStatus: approved
              ? SellerApprovalStatus.approved
              : SellerApprovalStatus.rejected,
          reviewOutcomeReason: reason,
        ),
      );
      final catalog = _catalog;
      if (catalog is LocalCatalogRepository) catalog.updateShop(updated);
    } else {
      final product = await _catalog.getProductById(item.id);
      if (product?.moderationStatus != ProductModerationStatus.pendingReview) {
        throw StateError('Product is not pending');
      }
      await _catalog.saveSellerProduct(
        product!.copyWith(
          moderationStatus: approved
              ? ProductModerationStatus.approved
              : ProductModerationStatus.rejected,
          reviewOutcomeReason: reason,
        ),
      );
    }
  }

  @override
  Future<void> transitionOrder(Order order, OrderStatus status) async {
    await _requireShop(order.shopId);
    final orders = _orders;
    if (orders is! LocalOrderRepository) {
      throw StateError('Order transitions unavailable');
    }
    await orders.transition(order.id, status);
  }

  @override
  Future<void> setStock(Product product, int stock) async {
    await _requireShop(product.shopId);
    if (!SpokenAmountGuardrail.isValidQuantity(stock)) {
      throw ArgumentError('Invalid stock');
    }
    final current = await _catalog.getProductById(product.id);
    if (current?.shopId != product.shopId) {
      throw StateError('Product not available');
    }
    await _catalog.saveSellerProduct(current!.copyWith(stockCount: stock));
  }

  @override
  Future<SellerEarnings> earnings(String shopId, DateTime now) async {
    await _requireShop(shopId);
    const offset = Duration(hours: 5, minutes: 30);
    final local = now.toUtc().add(offset);
    final start = DateTime.utc(
      local.year,
      local.month,
      local.day,
    ).subtract(offset);
    var today = 0;
    var week = 0;
    var month = 0;
    for (final order in await _orders.listOrdersForShop(shopId)) {
      if (order.status == OrderStatus.cancelled ||
          !order.placedAt.isBefore(start.add(const Duration(days: 1)))) {
        continue;
      }
      final total = order.items
          .where((item) => item.shopId == shopId)
          .fold(0, (sum, item) => sum + item.lineTotalInr);
      if (!order.placedAt.isBefore(start)) today += total;
      if (!order.placedAt.isBefore(start.subtract(const Duration(days: 6)))) {
        week += total;
      }
      if (!order.placedAt.isBefore(start.subtract(const Duration(days: 29)))) {
        month += total;
      }
    }
    return SellerEarnings(today: today, sevenDays: week, thirtyDays: month);
  }

  @override
  Future<List<KhataEntry>> listKhata(String shopId) async {
    await _requireShop(shopId);
    return List.unmodifiable(_khata[shopId] ?? const <KhataEntry>[]);
  }

  @override
  Future<void> addKhata(
    String shopId,
    String customer,
    int amount,
    KhataDirection direction,
    String? note,
  ) async {
    await _requireShop(shopId);
    if (customer.trim().isEmpty ||
        customer.length > 120 ||
        (note?.length ?? 0) > 300 ||
        !SpokenAmountGuardrail.isValidPriceInr(amount)) {
      throw ArgumentError('Invalid entry');
    }
    (_khata[shopId] ??= []).insert(
      0,
      KhataEntry(
        id: '${++_nextEntry}',
        customerName: customer,
        amount: amount,
        direction: direction,
        note: note,
        createdAt: DateTime.now().toUtc(),
      ),
    );
  }

  @override
  Future<void> markKhataPaid(String shopId, String entryId) async {
    await _requireShop(shopId);
    final entries = _khata[shopId];
    final index =
        entries?.indexWhere(
          (entry) =>
              entry.id == entryId && entry.direction == KhataDirection.theyOwe,
        ) ??
        -1;
    if (index < 0) throw StateError('Entry is not outstanding');
    final entry = entries![index];
    entries[index] = KhataEntry(
      id: entry.id,
      customerName: entry.customerName,
      amount: entry.amount,
      direction: KhataDirection.paid,
      createdAt: entry.createdAt,
      note: entry.note,
    );
  }
}
