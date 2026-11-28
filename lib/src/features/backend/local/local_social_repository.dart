import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/contracts/contracts.dart';
import '../../../core/repositories/repositories.dart';
import 'local_seller_repository.dart';
import 'seed_data.dart';

class LocalSocialRepository implements SocialRepository {
  LocalSocialRepository({
    required this.preferences,
    this.sellers,
    List<SocialPost>? initialStories,
    Map<String, int>? initialFollowerCounts,
  }) : _stories = List<SocialPost>.unmodifiable(
         initialStories ?? demoSocialPosts,
       ),
       _baseFollowerCounts = Map<String, int>.from(
         initialFollowerCounts ??
             const {
               demoSellerShopId: 28,
               'shop_thread_and_loom': 42,
               'shop_kora_studio': 19,
             },
       ) {
    _hydrateFollows(demoBuyerUserId);
    if (sellers == null || sellers.runtimeType == LocalSellerRepository) {
      final approvedIds = {
        for (final shop in demoSellerShops)
          if (shop.isApproved) shop.id,
      };
      _visibleStories = List<SocialPost>.unmodifiable(
        _stories.where((post) => approvedIds.contains(post.sellerShopId)),
      );
    }
  }

  static const _followPrefix = 'karigar_follows_';

  final SharedPreferences preferences;
  final SellerRepository? sellers;
  final List<SocialPost> _stories;
  final Map<String, int> _baseFollowerCounts;
  final Map<String, Set<String>> _followedByUser = {};
  List<SocialPost> _visibleStories = const [];
  String _activeUserId = demoBuyerUserId;

  @override
  List<SocialPost> get currentStories =>
      _visibleStories.isEmpty && sellers == null ? _stories : _visibleStories;

  @override
  Set<String> get currentFollowedShopIds =>
      Set<String>.unmodifiable(_hydrateFollows(_activeUserId));

  @override
  Map<String, int> get currentFollowerCounts {
    final followed = _hydrateFollows(_activeUserId);
    final counts = <String, int>{};
    final shopIds = {
      ..._baseFollowerCounts.keys,
      ...followed,
      for (final story in currentStories) story.sellerShopId,
    };
    for (final shopId in shopIds) {
      final base = _baseFollowerCounts[shopId] ?? 0;
      counts[shopId] = base + (followed.contains(shopId) ? 1 : 0);
    }
    return Map<String, int>.unmodifiable(counts);
  }

  Set<String> _hydrateFollows(String userId) {
    final existing = _followedByUser[userId];
    if (existing != null) return existing;
    final stored = preferences.getStringList('$_followPrefix$userId');
    final set = (stored ?? const <String>[]).toSet();
    _followedByUser[userId] = set;
    return set;
  }

  Future<bool> _isShopApproved(String shopId) async {
    final shopRepo = sellers;
    if (shopRepo == null) {
      return demoSellerShops.any(
        (shop) => shop.id == shopId && shop.isApproved,
      );
    }
    final shop = await shopRepo.getShopById(shopId);
    return shop != null && shop.isApproved;
  }

  @override
  Future<List<SocialPost>> listStories({String? shopId}) async {
    final visible = <SocialPost>[];
    final approvalCache = <String, bool>{};
    for (final post in _stories) {
      if (shopId != null && post.sellerShopId != shopId) continue;
      final approved = approvalCache[post.sellerShopId] ??=
          await _isShopApproved(post.sellerShopId);
      if (approved) visible.add(post);
    }
    if (shopId == null) {
      _visibleStories = List<SocialPost>.unmodifiable(visible);
    }
    return List<SocialPost>.unmodifiable(visible);
  }

  @override
  Future<List<String>> listFollowedShopIds(String userId) async {
    _activeUserId = userId;
    return _hydrateFollows(userId).toList(growable: false);
  }

  @override
  Future<bool> toggleFollowShop(String userId, String shopId) async {
    _activeUserId = userId;
    final followed = _hydrateFollows(userId);
    if (followed.contains(shopId)) {
      followed.remove(shopId);
      await preferences.setStringList(
        '$_followPrefix$userId',
        followed.toList(growable: false),
      );
      return false;
    }
    if (!await _isShopApproved(shopId)) {
      throw StateError('Shop unavailable');
    }
    followed.add(shopId);
    await preferences.setStringList(
      '$_followPrefix$userId',
      followed.toList(growable: false),
    );
    return true;
  }

  @override
  Future<Map<String, int>> getFollowerCounts(List<String> shopIds) async {
    final counts = currentFollowerCounts;
    final result = <String, int>{};
    for (final shopId in shopIds) {
      if (await _isShopApproved(shopId)) {
        result[shopId] = counts[shopId] ?? 0;
      }
    }
    return Map<String, int>.unmodifiable(result);
  }
}
