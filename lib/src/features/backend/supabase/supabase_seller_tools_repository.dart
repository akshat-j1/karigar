import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/contracts/contracts.dart';
import '../../../core/contracts/seller_tools.dart';
import '../../../core/repositories/seller_tools_repository.dart';
import 'product_media_upload.dart';

class SupabaseSellerToolsRepository implements SellerToolsRepository {
  SupabaseSellerToolsRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<List<ReviewItem>> listPendingReviews(ReviewTarget target) async {
    if (!await _client.rpc<bool>('is_market_admin')) {
      throw StateError('Administrator required');
    }
    if (target == ReviewTarget.seller) {
      final rows = await _client
          .from('seller_profiles')
          .select(
            'id,shop_name,artisan_name,city,categories,verification_submitted_at',
          )
          .eq('approval_status', 'pending')
          .not('verification_submitted_at', 'is', null)
          .order('created_at', ascending: true);
      return [
        for (final row in rows)
          ReviewItem(
            id: row['id'] as String,
            target: target,
            title: row['shop_name'] as String,
            submissionVersion: row['verification_submitted_at'] as String,
            subtitle: [
              row['artisan_name'],
              row['city'],
              ...(row['categories'] as List),
            ].nonNulls.join(' · '),
          ),
      ];
    }
    final rows = await _client
        .from('products')
        .select(
          'id,title_en,title_hi,description_en,description_hi,story_en,story_hi,category,price_inr,review_revision,product_media(object_path),seller_profiles(shop_name)',
        )
        .eq('moderation_status', 'pending_review')
        .order('created_at', ascending: true);
    return Future.wait(
      rows.map((row) async {
        final attachments = row['product_media'] as List? ?? [];
        var urls = const <String>[];
        try {
          urls = await Future.wait(
            attachments.map(
              (item) => _client.storage
                  .from(SupabaseProductMediaUpload.bucket)
                  .createSignedUrl(item['object_path'] as String, 300),
            ),
          );
        } on StorageException {
          // Keep other listings in the queue if this preview failed to load.
        }
        return ReviewItem(
          id: row['id'] as String,
          target: target,
          title: row['title_en'] as String,
          subtitle: [
            row['title_hi'],
            row['seller_profiles']?['shop_name'],
            row['description_en'],
            row['description_hi'],
            row['story_en'],
            row['story_hi'],
            row['category'],
            '₹${row['price_inr']}',
          ].nonNulls.join(' · '),
          photoUrls: urls,
          photosAvailable: urls.length == attachments.length,
          productRevision: row['review_revision'] as int,
        );
      }),
    );
  }

  @override
  Future<void> review(
    ReviewItem item, {
    required bool approved,
    String? reason,
  }) async {
    final isProduct = item.target == ReviewTarget.product;
    await _client.rpc<void>(
      isProduct ? 'admin_review_product' : 'admin_review_seller',
      params: {
        if (isProduct) 'p_product_id': item.id else 'p_shop_id': item.id,
        'p_status': approved ? 'approved' : 'rejected',
        'p_reason': reason,
        if (isProduct)
          'p_expected_revision': item.productRevision
        else
          'p_expected_submission': item.submissionVersion,
      },
    );
  }

  @override
  Future<void> transitionOrder(Order order, OrderStatus status) =>
      _client.rpc<void>(
        'seller_transition_order',
        params: {'p_order_id': order.id, 'p_status': status.name},
      );

  @override
  Future<void> setStock(Product product, int stock) => _client.rpc<void>(
    'seller_set_stock',
    params: {'p_product_id': product.id, 'p_stock': stock},
  );

  @override
  Future<SellerEarnings> earnings(String shopId, DateTime now) async {
    final row = await _client.rpc<Map<String, dynamic>>(
      'seller_earnings',
      params: {'p_shop_id': shopId},
    );
    return SellerEarnings(
      today: row['today'] as int,
      sevenDays: row['seven_days'] as int,
      thirtyDays: row['thirty_days'] as int,
    );
  }

  @override
  Future<List<KhataEntry>> listKhata(String shopId) async {
    final rows = await _client
        .from('khata_entries')
        .select()
        .eq('shop_id', shopId)
        .order('created_at', ascending: false);
    return [
      for (final row in rows)
        KhataEntry(
          id: row['id'] as String,
          customerName: row['customer_name'] as String,
          amount: row['amount_inr'] as int,
          direction: row['direction'] == 'paid'
              ? KhataDirection.paid
              : KhataDirection.theyOwe,
          note: row['note'] as String?,
          createdAt: DateTime.parse(row['created_at'] as String),
        ),
    ];
  }

  @override
  Future<void> addKhata(
    String shopId,
    String customer,
    int amount,
    KhataDirection direction,
    String? note,
  ) async {
    await _client.from('khata_entries').insert({
      'shop_id': shopId,
      'customer_name': customer,
      'amount_inr': amount,
      'direction': direction == KhataDirection.paid ? 'paid' : 'they_owe',
      'note': note,
    });
  }

  @override
  Future<void> markKhataPaid(String shopId, String entryId) =>
      _client.rpc<void>(
        'seller_mark_khata_paid',
        params: {'p_shop_id': shopId, 'p_id': entryId},
      );
}
