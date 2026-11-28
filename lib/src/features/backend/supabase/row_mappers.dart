import '../../../core/contracts/contracts.dart';

UserAccount accountFromRow(
  String id, {
  String? email,
  Map<String, dynamic>? profile,
}) => UserAccount(
  id: id,
  displayName: profile?['display_name'] as String? ?? '',
  email: email,
  preferredLanguage: profile?['preferred_language'] as String? ?? 'en',
  roles: {UserRole.buyer, if (profile?['is_admin'] == true) UserRole.admin},
  authStatus: AuthStatus.authenticated,
  isDemo: false,
);

SellerShop shopFromRow(Map<String, dynamic> row) => SellerShop(
  id: row['id'] as String,
  ownerUserId: row['owner_user_id'] as String,
  shopName: row['shop_name'] as String,
  artisanName: row['artisan_name'] as String,
  descriptionEn: row['description_en'] as String?,
  descriptionHi: row['description_hi'] as String?,
  categories: [
    for (final name in row['categories'] as List? ?? [])
      Category.values.byName(name as String),
  ],
  city: row['city'] as String?,
  state: row['state'] as String?,
  approvalStatus: SellerApprovalStatus.values.byName(
    row['approval_status'] as String,
  ),
  reviewOutcomeReason: row['review_outcome_reason'] as String?,
  verificationSubmittedAt: DateTime.tryParse(
    row['verification_submitted_at'] as String? ?? '',
  ),
  createdAt: DateTime.parse(row['created_at'] as String),
  isDemo: false,
);

Map<String, dynamic> shopFields(SellerShop shop) => {
  'shop_name': shop.shopName,
  'artisan_name': shop.artisanName,
  'description_en': shop.descriptionEn,
  'description_hi': shop.descriptionHi,
  'categories': shop.categories.map((category) => category.name).toList(),
  'city': shop.city,
  'state': shop.state,
};

Product productFromRow(
  Map<String, dynamic> row,
  SellerShop shop, {
  List<ProductMedia> media = const [],
}) => Product(
  row['id'] as String,
  row['title_en'] as String,
  row['title_hi'] as String,
  row['price_inr'] as int,
  Category.values.byName(row['category'] as String),
  '',
  media.firstOrNull?.aspectRatio ?? 1,
  shop: shop.shopName,
  shopId: row['shop_id'] as String,
  sellerUserId: shop.ownerUserId,
  stockCount: row['stock_count'] as int,
  moderationStatus: row['moderation_status'] == 'pending_review'
      ? ProductModerationStatus.pendingReview
      : ProductModerationStatus.values.byName(
          row['moderation_status'] as String,
        ),
  reviewOutcomeReason: row['review_outcome_reason'] as String?,
  descriptionEn: row['description_en'] as String?,
  descriptionHi: row['description_hi'] as String?,
  storyEn: row['story_en'] as String?,
  storyHi: row['story_hi'] as String?,
  media: List.unmodifiable(media),
  isDemo: false,
);

Map<String, dynamic> productFields(Product product) => {
  'title_en': product.en,
  'title_hi': product.hi,
  'description_en': product.descriptionEn,
  'description_hi': product.descriptionHi,
  'story_en': product.storyEn,
  'story_hi': product.storyHi,
  'category': product.category.name,
  'price_inr': product.price,
  'stock_count': product.stockCount,
};

ProductMedia mediaFromRow(Map<String, dynamic> row, String signedUrl) =>
    ProductMedia(
      id: row['id'] as String,
      productId: row['product_id'] as String,
      urlOrAsset: signedUrl,
      isLocalAsset: false,
      aspectRatio: (row['aspect_ratio'] as num).toDouble(),
      sortOrder: row['sort_order'] as int,
      altTextEn: row['alt_text_en'] as String?,
      altTextHi: row['alt_text_hi'] as String?,
    );

Order orderFromRow(Map<String, dynamic> row) => Order(
  id: row['id'] as String,
  buyerUserId: row['buyer_user_id'] as String,
  shopId: row['shop_id'] as String,
  shopName: row['shop_name'] as String,
  sellerUserId: row['seller_user_id'] as String,
  placedAt: DateTime.parse(row['placed_at'] as String),
  items: List.unmodifiable([
    for (final item in row['order_items'] as List)
      OrderItem(
        id: item['id'] as String,
        productId: item['product_id'] as String,
        productTitleEn: item['product_title_en'] as String,
        productTitleHi: item['product_title_hi'] as String,
        shopId: item['shop_id'] as String,
        shopName: item['shop_name'] as String,
        sellerUserId: item['seller_user_id'] as String,
        unitPriceInr: item['unit_price_inr'] as int,
        quantity: item['quantity'] as int,
      ),
  ]),
  status: row['status'] == 'demo_placed'
      ? OrderStatus.demoPlaced
      : OrderStatus.values.asNameMap()[row['status']] ?? OrderStatus.demoPlaced,
  paymentStatus: PaymentStatus.simulated,
  isDemo: false,
);

SocialPost socialPostFromRow(
  Map<String, dynamic> row, {
  required String resolvedMedia,
  bool isLocalAsset = false,
}) => SocialPost(
  id: row['id'] as String,
  sellerShopId: row['shop_id'] as String,
  authorUserId: row['author_user_id'] as String,
  captionEn: row['caption_en'] as String,
  captionHi: row['caption_hi'] as String,
  productIds: List<String>.unmodifiable([
    for (final productId in row['product_ids'] as List? ?? const [])
      productId as String,
  ]),
  mediaType: row['media_type'] == 'video'
      ? SocialMediaType.video
      : SocialMediaType.image,
  mediaUrlOrAsset: resolvedMedia,
  isLocalAsset: isLocalAsset,
  saveCount: row['save_count'] as int? ?? 0,
  likeCount: row['like_count'] as int? ?? 0,
  isDemo: false,
  createdAt: DateTime.tryParse(row['created_at'] as String? ?? ''),
);
