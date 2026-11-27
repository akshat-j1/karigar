import 'seller_shop.dart';

/// Supported marketplace craft categories with localized labels.
enum Category {
  pottery('Pottery', 'मिट्टी के बर्तन'),
  textiles('Textiles', 'कपड़े'),
  decor('Home decor', 'घर की सजावट');

  const Category(this.en, this.hi);
  final String en;
  final String hi;
}

/// Independent moderation state for a single product listing.
enum ProductModerationStatus {
  draft,
  pendingReview,
  approved,
  rejected,
  removed;

  /// Whether this listing passes the product-side public visibility gate.
  bool get isPubliclyVisible => this == ProductModerationStatus.approved;
}

/// Typed media attachment for a product listing.
class ProductMedia {
  const ProductMedia({
    required this.id,
    required this.productId,
    required this.urlOrAsset,
    this.isLocalAsset = true,
    this.aspectRatio = 1.0,
    this.sortOrder = 0,
    this.altTextEn,
    this.altTextHi,
  });

  final String id;
  final String productId;
  final String urlOrAsset;
  final bool isLocalAsset;
  final double aspectRatio;
  final int sortOrder;
  final String? altTextEn;
  final String? altTextHi;
}

/// Typed contract for a marketplace product listing.
class Product {
  const Product(
    this.id,
    this.en,
    this.hi,
    this.price,
    this.category,
    this.photo,
    this.ratio, {
    this.shop = 'Lakshmi Pottery',
    this.shopId = 'shop_lakshmi_pottery',
    this.sellerUserId = 'demo_seller_lakshmi',
    this.stockCount = 10,
    this.moderationStatus = ProductModerationStatus.approved,
    this.reviewOutcomeReason,
    this.media = const [],
    this.descriptionEn,
    this.descriptionHi,
    this.storyEn,
    this.storyHi,
    this.isDemo = true,
  });

  final String id;
  final String en;
  final String hi;
  final int price;
  final Category category;
  final String photo;
  final double ratio;
  final String shop;
  final String shopId;
  final String sellerUserId;
  final int stockCount;
  final ProductModerationStatus moderationStatus;
  final String? reviewOutcomeReason;
  final List<ProductMedia> media;
  final String? descriptionEn;
  final String? descriptionHi;
  final String? storyEn;
  final String? storyHi;
  final bool isDemo;

  /// Core marketplace invariant: only approved products from approved sellers
  /// with available stock can be offered for sale.
  bool isOfferedForSale(SellerShop sellerShop) =>
      sellerShop.id == shopId &&
      sellerShop.isApproved &&
      moderationStatus.isPubliclyVisible &&
      stockCount > 0;

  /// Returns ordered product media, falling back to the primary [photo] asset.
  List<ProductMedia> get effectiveMedia => media.isNotEmpty
      ? media
      : [
          ProductMedia(
            id: '${id}_primary',
            productId: id,
            urlOrAsset: photo,
            isLocalAsset: true,
            aspectRatio: ratio,
          ),
        ];

  Product copyWith({
    String? id,
    String? en,
    String? hi,
    int? price,
    Category? category,
    String? photo,
    double? ratio,
    String? shop,
    String? shopId,
    String? sellerUserId,
    int? stockCount,
    ProductModerationStatus? moderationStatus,
    String? reviewOutcomeReason,
    List<ProductMedia>? media,
    String? descriptionEn,
    String? descriptionHi,
    String? storyEn,
    String? storyHi,
    bool? isDemo,
  }) => Product(
    id ?? this.id,
    en ?? this.en,
    hi ?? this.hi,
    price ?? this.price,
    category ?? this.category,
    photo ?? this.photo,
    ratio ?? this.ratio,
    shop: shop ?? this.shop,
    shopId: shopId ?? this.shopId,
    sellerUserId: sellerUserId ?? this.sellerUserId,
    stockCount: stockCount ?? this.stockCount,
    moderationStatus: moderationStatus ?? this.moderationStatus,
    reviewOutcomeReason: reviewOutcomeReason ?? this.reviewOutcomeReason,
    media: media ?? this.media,
    descriptionEn: descriptionEn ?? this.descriptionEn,
    descriptionHi: descriptionHi ?? this.descriptionHi,
    storyEn: storyEn ?? this.storyEn,
    storyHi: storyHi ?? this.storyHi,
    isDemo: isDemo ?? this.isDemo,
  );
}
