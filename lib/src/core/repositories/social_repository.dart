import '../contracts/contracts.dart';

abstract interface class SocialRepository {
  List<SocialPost> get currentStories;
  Set<String> get currentFollowedShopIds;
  Map<String, int> get currentFollowerCounts;

  Future<List<SocialPost>> listStories({String? shopId});
  Future<List<String>> listFollowedShopIds(String userId);
  Future<bool> toggleFollowShop(String userId, String shopId);
  Future<Map<String, int>> getFollowerCounts(List<String> shopIds);
}
