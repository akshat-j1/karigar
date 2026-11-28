import 'dart:convert';
import 'dart:typed_data';

import '../../../core/contracts/contracts.dart';
import '../../../core/repositories/catalog_repository.dart';
import '../../../core/repositories/product_photo_repository.dart';

class LocalProductPhotoRepository implements ProductPhotoRepository {
  LocalProductPhotoRepository(this._catalog);
  final CatalogRepository _catalog;

  @override
  Future<void> upload(
    Product product,
    Uint8List bytes,
    double aspectRatio,
  ) async {
    await _catalog.saveSellerProduct(
      product.copyWith(
        media: [
          ...product.media,
          ProductMedia(
            id: '${product.id}-${product.media.length}',
            productId: product.id,
            urlOrAsset: 'data:image/jpeg;base64,${base64Encode(bytes)}',
            aspectRatio: aspectRatio,
            isLocalAsset: false,
            sortOrder: product.media.length,
          ),
        ],
      ),
    );
  }
}
