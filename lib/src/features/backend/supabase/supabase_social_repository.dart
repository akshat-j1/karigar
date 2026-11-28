import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/contracts/contracts.dart';
import '../../../core/repositories/repositories.dart';
import 'product_media_upload.dart';
import 'row_mappers.dart';

class SupabaseSocialRepository implements SocialRepository {
  SupabaseSocialRepository(this._client);

  final SupabaseClient _client;
  List<SocialPost> _stories = const [];
  Set<String> _followedShopIds = const {};
  Map<String, int> _followerCounts = const {};

  @override
  List<SocialPost> get currentStories => _stories;

  @override
  Set<String> get currentFollowedShopIds => _followedShopIds;

  @override
  Map<String, int> get currentFollowerCounts => _followerCounts;

  @override
  Future<List<SocialPost>> listStories({String? shopId}) async {
    var query = _client.from('social_posts').select().eq('is_published', true);
    if (shopId != null) {
      query = query.eq('shop_id', shopId);
    }
    final rows = await query.order('created_at', ascending: false);
    final storage = _client.storage.from(SupabaseProductMediaUpload.bucket);
    final resolved = await Future.wait(
      rows.map((row) async {
        final isLocalAsset = row['is_local_asset'] as bool? ?? false;
        final rawPath = row['media_path'] as String? ?? '';
        var mediaUrl = rawPath;
        if (!isLocalAsset && rawPath.isNotEmpty) {
          try {
            mediaUrl = await storage.createSignedUrl(rawPath, 300);
          } on StorageException {
            mediaUrl = '';
          }
        }
        return socialPostFromRow(
          row,
          resolvedMedia: mediaUrl,
          isLocalAsset: isLocalAsset,
        );
      }),
    );
    final result = List<SocialPost>.unmodifiable(resolved);
    if (shopId == null) {
      _stories = result;
    }
    return result;
  }

  @override
  Future<List<String>> listFollowedShopIds(String userId) async {
    final rows = await _client
        .from('follows')
        .select('shop_id')
        .eq('user_id', userId);
    final ids = [for (final row in rows) row['shop_id'] as String];
    _followedShopIds = Set<String>.unmodifiable(ids);
    return ids;
  }

  @override
  Future<bool> toggleFollowShop(String userId, String shopId) async {
    final table = _client.from('follows');
    final existing = await table
        .delete()
        .eq('user_id', userId)
        .eq('shop_id', shopId)
        .select('shop_id');
    final next = Set<String>.from(_followedShopIds);
    if (existing.isNotEmpty) {
      next.remove(shopId);
      _followedShopIds = Set<String>.unmodifiable(next);
      return false;
    }
    await table.upsert({
      'user_id': userId,
      'shop_id': shopId,
    }, ignoreDuplicates: true);
    next.add(shopId);
    _followedShopIds = Set<String>.unmodifiable(next);
    return true;
  }

  @override
  Future<Map<String, int>> getFollowerCounts(List<String> shopIds) async {
    if (shopIds.isEmpty) return const {};
    final uniqueIds = shopIds.toSet().toList(growable: false);
    final rows = await _client.rpc(
      'shop_follower_counts',
      params: {'p_shop_ids': uniqueIds},
    );
    final counts = <String, int>{};
    for (final row in rows as List<dynamic>) {
      final map = row as Map<String, dynamic>;
      counts[map['shop_id'] as String] = (map['follower_count'] as num).toInt();
    }
    _followerCounts = Map<String, int>.unmodifiable({
      ..._followerCounts,
      ...counts,
    });
    return Map<String, int>.unmodifiable(counts);
  }
}
