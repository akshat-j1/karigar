import 'product.dart';

/// Independent moderation state for a seller shop.
///
/// Core invariant: only approved products from approved sellers can be offered
/// for sale. Seller approval is always checked independently on the backend.
enum SellerApprovalStatus {
  pending,
  approved,
  rejected,
  suspended;

  /// Whether this shop passes the seller-side public visibility gate.
  bool get isPubliclyVisible => this == SellerApprovalStatus.approved;
}

/// Typed contract for an artisan seller profile and storefront.
class SellerShop {
  const SellerShop({
    required this.id,
    required this.ownerUserId,
    required this.shopName,
    required this.artisanName,
    this.descriptionEn,
    this.descriptionHi,
    this.categories = const [],
    this.city,
    this.state,
    this.imageAssets = const [],
    this.approvalStatus = SellerApprovalStatus.pending,
    this.reviewOutcomeReason,
    this.verificationSubmittedAt,
    this.isDemo = true,
    this.createdAt,
  });

  final String id;
  final String ownerUserId;
  final String shopName;
  final String artisanName;
  final String? descriptionEn;
  final String? descriptionHi;
  final List<Category> categories;
  final String? city;
  final String? state;
  final List<String> imageAssets;
  final SellerApprovalStatus approvalStatus;
  final String? reviewOutcomeReason;
  final DateTime? verificationSubmittedAt;
  final bool isDemo;
  final DateTime? createdAt;

  bool get isApproved => approvalStatus.isPubliclyVisible;

  SellerShop copyWith({
    String? id,
    String? ownerUserId,
    String? shopName,
    String? artisanName,
    String? descriptionEn,
    String? descriptionHi,
    List<Category>? categories,
    String? city,
    String? state,
    List<String>? imageAssets,
    SellerApprovalStatus? approvalStatus,
    String? reviewOutcomeReason,
    bool clearReviewOutcomeReason = false,
    DateTime? verificationSubmittedAt,
    bool? isDemo,
    DateTime? createdAt,
  }) => SellerShop(
    id: id ?? this.id,
    ownerUserId: ownerUserId ?? this.ownerUserId,
    shopName: shopName ?? this.shopName,
    artisanName: artisanName ?? this.artisanName,
    descriptionEn: descriptionEn ?? this.descriptionEn,
    descriptionHi: descriptionHi ?? this.descriptionHi,
    categories: categories ?? this.categories,
    city: city ?? this.city,
    state: state ?? this.state,
    imageAssets: imageAssets ?? this.imageAssets,
    approvalStatus: approvalStatus ?? this.approvalStatus,
    reviewOutcomeReason: clearReviewOutcomeReason
        ? null
        : reviewOutcomeReason ?? this.reviewOutcomeReason,
    verificationSubmittedAt:
        verificationSubmittedAt ?? this.verificationSubmittedAt,
    isDemo: isDemo ?? this.isDemo,
    createdAt: createdAt ?? this.createdAt,
  );
}
