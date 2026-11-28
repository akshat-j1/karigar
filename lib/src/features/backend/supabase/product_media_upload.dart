import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'request_id.dart';
import '../../../core/contracts/product.dart';
import '../../../core/photos/photo_preparation.dart';
import '../../../core/repositories/product_photo_repository.dart';

class SupabaseProductMediaUpload implements ProductPhotoRepository {
  SupabaseProductMediaUpload(this._client);

  static const bucket = 'product-media';
  final SupabaseClient _client;

  @override
  Future<void> upload(
    Product product,
    Uint8List bytes,
    double aspectRatio,
  ) async {
    await uploadObject(
      productId: product.id,
      bytes: bytes,
      mimeType: 'image/jpeg',
      aspectRatio: aspectRatio,
      sortOrder: product.media.length,
    );
  }

  Future<String> uploadObject({
    required String productId,
    required Uint8List bytes,
    required String mimeType,
    double aspectRatio = 1,
    int sortOrder = 0,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw StateError('Sign in to upload media');
    final extension = const {
      'image/jpeg': 'jpg',
      'image/png': 'png',
      'image/webp': 'webp',
    }[mimeType];
    if (extension == null ||
        bytes.isEmpty ||
        bytes.length > maxProductPhotoBytes) {
      throw ArgumentError('Upload a JPEG, PNG or WebP image up to 512 KiB');
    }
    final path = '$userId/$productId/${newRequestId()}.$extension';
    final storage = _client.storage.from(bucket);
    await storage.uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(contentType: mimeType),
    );
    try {
      await _client.from('product_media').insert({
        'product_id': productId,
        'object_path': path,
        'aspect_ratio': aspectRatio,
        'sort_order': sortOrder,
      });
    } catch (_) {
      // The storage policy protects an object if its metadata already committed.
      try {
        await storage.remove([path]);
      } catch (_) {
        // Preserve the original failure.
      }
      rethrow;
    }
    return path;
  }
}
