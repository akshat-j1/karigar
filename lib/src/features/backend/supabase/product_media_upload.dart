import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'request_id.dart';

class SupabaseProductMediaUpload {
  SupabaseProductMediaUpload(this._client);

  static const bucket = 'product-media';
  final SupabaseClient _client;

  Future<String> upload({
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
    if (extension == null || bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
      throw ArgumentError('Upload a JPEG, PNG or WebP image up to 5 MiB');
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
