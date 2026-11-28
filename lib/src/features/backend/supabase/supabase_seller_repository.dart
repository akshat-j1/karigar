import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/contracts/contracts.dart';
import '../../../core/repositories/repositories.dart';
import 'row_mappers.dart';

class SupabaseSellerRepository implements SellerRepository {
  SupabaseSellerRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<SellerShop?> getShopById(String shopId) => _find('id', shopId);

  @override
  Future<SellerShop?> getShopForOwner(String ownerUserId) =>
      _find('owner_user_id', ownerUserId);

  Future<SellerShop?> _find(String column, String value) async {
    final row = await _client
        .from('seller_profiles')
        .select()
        .eq(column, value)
        .maybeSingle();
    return row == null ? null : shopFromRow(row);
  }

  @override
  Future<SellerShop> upsertShopProfile(SellerShop shop) async {
    final table = _client.from('seller_profiles');
    final mutation = shop.id.isEmpty
        ? table.insert({...shopFields(shop), 'owner_user_id': shop.ownerUserId})
        : table.update(shopFields(shop)).eq('id', shop.id);
    return shopFromRow(await mutation.select().single());
  }

  @override
  Future<SellerShop> submitForVerification(String shopId) async {
    final shop = await getShopById(shopId);
    if (shop == null || shop.approvalStatus != SellerApprovalStatus.pending) {
      throw StateError('New shops enter the review queue on creation');
    }
    return shop;
  }
}
