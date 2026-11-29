import '../../../core/contracts/contracts.dart';
import '../../../core/repositories/repositories.dart';
import 'seed_data.dart';

/// Local demo implementation of [CatalogRepository].
///
/// Enforces the marketplace invariant that only approved products from
/// approved sellers appear in public catalog reads.
class LocalCatalogRepository implements CatalogRepository {
  LocalCatalogRepository({
    this.preferences,
    List<Product>? initialProducts,
    List<SellerShop>? initialShops,
  }) : _products = List<Product>.of(initialProducts ?? catalog),
       _shops = {
         for (final shop in initialShops ?? demoSellerShops) shop.id: shop,
       };

  final PreferencesRepository? preferences;
  final List<Product> _products;
  final Map<String, SellerShop> _shops;
  final Set<String> _inMemorySaved = {};
  int _nextProduct = 0;
  int Function(String)? demoUnitsSold;

  Product _withAvailableStock(Product product) => product.copyWith(
    stockCount: (product.stockCount - (demoUnitsSold?.call(product.id) ?? 0))
        .clamp(0, product.stockCount),
  );

  void updateShop(SellerShop shop) => _shops[shop.id] = shop;

  @override
  List<Product> get currentPublicCatalog => _products
      .map(_withAvailableStock)
      .where((product) {
        final shop = _shops[product.shopId];
        return shop != null && product.isOfferedForSale(shop);
      })
      .toList(growable: false);

  @override
  Future<List<Product>> listPublicCatalog({
    Category? category,
    String? query,
  }) async {
    final normalized = (query ?? '').trim().toLowerCase();
    return currentPublicCatalog
        .where((item) {
          final matchesCategory = category == null || item.category == category;
          if (!matchesCategory) return false;
          if (normalized.isEmpty) return true;
          return [
            item.id,
            item.en,
            item.hi,
            item.shop,
            item.category.en,
            item.category.hi,
          ].any((value) => value.toLowerCase().contains(normalized));
        })
        .toList(growable: false);
  }

  @override
  Future<List<Product>> listSellerProducts(String shopId) async =>
      sellerProductsSnapshot(shopId);

  List<Product> sellerProductsSnapshot(String? shopId) => _products
      .where((product) => product.shopId == shopId)
      .map(_withAvailableStock)
      .toList(growable: false);

  @override
  Future<Product?> getProductById(String productId) async => _products
      .where((product) => product.id == productId)
      .map(_withAvailableStock)
      .firstOrNull;

  @override
  Future<Product> saveSellerProduct(
    Product product, {
    Product? original,
  }) async {
    if (product.id.isEmpty) {
      product = product.copyWith(id: 'local_product_${++_nextProduct}');
    }
    final index = _products.indexWhere((existing) => existing.id == product.id);
    if (index >= 0) {
      final sold = demoUnitsSold?.call(product.id) ?? 0;
      if (original != null) {
        final current = _withAvailableStock(_products[index]);
        final stockChanged = product.stockCount != original.stockCount;
        if (stockChanged && current.stockCount != original.stockCount) {
          throw StateError('Stock changed while editing this product');
        }
        final contentChanged =
            product.en != original.en ||
            product.hi != original.hi ||
            product.category != original.category ||
            product.descriptionEn != original.descriptionEn;
        final requeue =
            contentChanged &&
            (current.moderationStatus == ProductModerationStatus.approved ||
                current.moderationStatus == ProductModerationStatus.rejected);
        product = current.copyWith(
          en: product.en == original.en ? null : product.en,
          hi: product.hi == original.hi ? null : product.hi,
          category: product.category == original.category
              ? null
              : product.category,
          price: product.price == original.price ? null : product.price,
          stockCount: stockChanged ? product.stockCount : null,
          descriptionEn: product.descriptionEn == original.descriptionEn
              ? null
              : product.descriptionEn,
          moderationStatus: requeue
              ? ProductModerationStatus.pendingReview
              : null,
        );
      }
      _products[index] = product.copyWith(
        stockCount: product.stockCount + sold,
      );
    } else {
      if (original != null) throw StateError('Product not found');
      _products.add(product);
    }
    return product;
  }

  @override
  Future<void> deleteDraftProduct(String productId) async {
    final index = _products.indexWhere((existing) => existing.id == productId);
    if (index < 0) throw StateError('Product not found');
    final existing = _products[index];
    if (existing.moderationStatus == ProductModerationStatus.approved) {
      throw StateError('Only unpublished listings can be deleted');
    }
    _products.removeAt(index);
  }

  @override
  Future<List<String>> listSavedProductIds(String userId) async {
    final prefs = preferences;
    if (prefs != null) return prefs.savedProductIds;
    return _inMemorySaved.toList(growable: false);
  }

  @override
  Future<bool> toggleSavedProduct(String userId, String productId) async {
    final current = {...await listSavedProductIds(userId)};
    final saved = current.add(productId);
    if (!saved) {
      current.remove(productId);
    }
    final prefs = preferences;
    if (prefs != null) {
      await prefs.setSavedProductIds(current.toList());
    } else {
      _inMemorySaved
        ..clear()
        ..addAll(current);
    }
    return saved;
  }
}
