import '../contracts/contracts.dart';

/// Boundary for buyer catalog browsing, seller product management, and saved items.
abstract class CatalogRepository {
  /// Synchronous snapshot used for immediate first-frame demo rendering.
  List<Product> get currentPublicCatalog;

  /// Returns verified, moderation-approved listings for public discovery.
  Future<List<Product>> listPublicCatalog({Category? category, String? query});

  /// Returns all listings owned by [shopId], including drafts and pending items.
  Future<List<Product>> listSellerProducts(String shopId);

  Future<Product?> getProductById(String productId);

  /// Creates or updates a seller listing (defaults to draft/pending in production).
  /// When [original] is supplied, save only fields changed since that snapshot.
  Future<Product> saveSellerProduct(Product product, {Product? original});

  /// Deletes an unpublished listing owned by the seller.
  Future<void> deleteDraftProduct(String productId);

  Future<List<String>> listSavedProductIds(String userId);
  Future<bool> toggleSavedProduct(String userId, String productId);
}
