import '../contracts/contracts.dart';

/// Boundary for seller shop onboarding, profile updates, and verification.
abstract class SellerRepository {
  Future<SellerShop?> getShopById(String shopId);
  Future<SellerShop?> getShopForOwner(String ownerUserId);
  Future<SellerShop> upsertShopProfile(SellerShop shop);
  Future<SellerShop> submitForVerification(SellerShop details);
}
