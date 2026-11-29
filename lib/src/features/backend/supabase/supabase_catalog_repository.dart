import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/contracts/contracts.dart';
import '../../../core/repositories/repositories.dart';
import 'product_media_upload.dart';
import 'row_mappers.dart';

class SupabaseCatalogRepository implements CatalogRepository {
  SupabaseCatalogRepository(this._client);

  final SupabaseClient _client;
  List<Product> _publicCatalog = const [];

  @override
  List<Product> get currentPublicCatalog => _publicCatalog;

  @override
  Future<List<Product>> listPublicCatalog({
    Category? category,
    String? query,
  }) async {
    final rows = await _client
        .from('public_catalog')
        .select()
        .order('created_at');
    _publicCatalog = List.unmodifiable(await _products(rows));
    final needle = query?.trim().toLowerCase() ?? '';
    return _publicCatalog.where((product) {
      return (category == null || category == product.category) &&
          (needle.isEmpty ||
              [
                product.en,
                product.hi,
                product.shop,
              ].any((value) => value.toLowerCase().contains(needle)));
    }).toList();
  }

  @override
  Future<List<Product>> listSellerProducts(String shopId) async {
    await _retryDraftPhotoCleanup();
    return _products(
      await _client
          .from('products')
          .select()
          .eq('shop_id', shopId)
          .order('created_at'),
    );
  }

  @override
  Future<Product?> getProductById(String productId) async {
    final row = await _client
        .from('products')
        .select()
        .eq('id', productId)
        .maybeSingle();
    return row == null ? null : (await _products([row])).firstOrNull;
  }

  @override
  Future<Product> saveSellerProduct(
    Product product, {
    Product? original,
  }) async {
    final table = _client.from('products');
    final fields = productFields(product);
    if (original != null) {
      final before = productFields(original);
      fields.removeWhere((key, value) => before[key] == value);
      if (fields.isEmpty) return original;
    }
    final mutation = product.id.isEmpty
        ? table.insert({...fields, 'shop_id': product.shopId})
        : table.update(fields).eq('id', product.id);
    final guardedUpdate = original != null && fields.containsKey('stock_count')
        ? mutation.eq('stock_count', original.stockCount)
        : mutation;
    final row = await guardedUpdate.select().single();
    final shop = await _client
        .from('seller_profiles')
        .select()
        .eq('id', row['shop_id'] as String)
        .single();
    return productFromRow(row, shopFromRow(shop));
  }

  @override
  Future<void> deleteDraftProduct(String productId) async {
    await _client.rpc<void>(
      'seller_delete_draft_product',
      params: {'p_product_id': productId},
    );
    await _removeDraftPhotos(productId);
  }

  Future<void> _removeDraftPhotos(String productId) async {
    final params = {'p_product_id': productId};
    final paths = await _client.rpc<List<dynamic>>(
      'seller_draft_photo_paths',
      params: params,
    );
    final storage = _client.storage.from(SupabaseProductMediaUpload.bucket);
    for (var offset = 0; offset < paths.length; offset += 1000) {
      await storage.remove(
        paths.skip(offset).take(1000).cast<String>().toList(),
      );
    }
    await _client.rpc<void>(
      'seller_finish_draft_photo_cleanup',
      params: params,
    );
  }

  Future<void> _retryDraftPhotoCleanup() async {
    try {
      final jobs = await _client
          .from('draft_photo_cleanup')
          .select('product_id')
          .limit(10);
      for (final job in jobs) {
        try {
          await _removeDraftPhotos(job['product_id'] as String);
        } catch (_) {
          // Keep this job available for the next seller catalog refresh.
        }
      }
    } catch (_) {
      // Catalog reads still work when cleanup is unavailable.
    }
  }

  @override
  Future<List<String>> listSavedProductIds(String userId) async {
    final rows = await _client
        .from('saved_items')
        .select('product_id')
        .eq('user_id', userId);
    return [for (final row in rows) row['product_id'] as String];
  }

  @override
  Future<bool> toggleSavedProduct(String userId, String productId) async {
    final table = _client.from('saved_items');
    final existing = await table
        .delete()
        .eq('user_id', userId)
        .eq('product_id', productId)
        .select('product_id');
    if (existing.isNotEmpty) return false;
    await table.upsert({
      'user_id': userId,
      'product_id': productId,
    }, ignoreDuplicates: true);
    return true;
  }

  Future<List<Product>> _products(List<Map<String, dynamic>> rows) async {
    if (rows.isEmpty) return const [];
    final shopIds = rows
        .map((row) => row['shop_id'] as String)
        .toSet()
        .toList();
    final productIds = rows.map((row) => row['id'] as String).toList();
    final results = await Future.wait([
      _client.from('seller_profiles').select().inFilter('id', shopIds),
      _client
          .from('product_media')
          .select()
          .inFilter('product_id', productIds)
          .order('sort_order', ascending: true),
    ]);
    final shops = {
      for (final row in results[0]) row['id'] as String: shopFromRow(row),
    };
    final storage = _client.storage.from(SupabaseProductMediaUpload.bucket);
    final attachments = await Future.wait(
      results[1].map((row) async {
        try {
          final url = await storage.createSignedUrl(
            row['object_path'] as String,
            300,
          );
          return mediaFromRow(row, url);
        } on StorageException {
          // A product may be delisted between reading metadata and signing.
          return null;
        }
      }),
    );
    final media = <String, List<ProductMedia>>{};
    for (final attachment in attachments.nonNulls) {
      (media[attachment.productId] ??= []).add(attachment);
    }
    return [
      for (final row in rows)
        if (shops[row['shop_id']] case final shop?)
          productFromRow(row, shop, media: media[row['id']] ?? const []),
    ];
  }
}
