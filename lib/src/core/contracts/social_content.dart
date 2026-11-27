/// Media type for a social discovery post or artisan story.
enum SocialMediaType { image, video }

/// Typed contract for artisan stories and social commerce posts.
class SocialPost {
  const SocialPost({
    required this.id,
    required this.sellerShopId,
    required this.authorUserId,
    required this.captionEn,
    required this.captionHi,
    this.productIds = const [],
    this.mediaType = SocialMediaType.image,
    required this.mediaUrlOrAsset,
    this.isLocalAsset = true,
    this.saveCount = 0,
    this.likeCount = 0,
    this.isDemo = true,
    this.createdAt,
  });

  final String id;
  final String sellerShopId;
  final String authorUserId;
  final String captionEn;
  final String captionHi;
  final List<String> productIds;
  final SocialMediaType mediaType;
  final String mediaUrlOrAsset;
  final bool isLocalAsset;
  final int saveCount;
  final int likeCount;
  final bool isDemo;
  final DateTime? createdAt;
}
