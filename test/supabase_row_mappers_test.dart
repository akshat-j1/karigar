import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/src/core/contracts/contracts.dart';
import 'package:karigar/src/features/backend/supabase/row_mappers.dart';

void main() {
  test('maps account and ownership with independent review statuses', () {
    final account = accountFromRow(
      'seller',
      email: 'seller@example.test',
      profile: {'preferred_language': 'hi', 'is_admin': true},
    );
    expect(account.isModerator, isTrue);
    expect(account.preferredLanguage, 'hi');
    expect(account.authStatus, AuthStatus.authenticated);

    final shop = shopFromRow({
      'id': 'shop',
      'owner_user_id': account.id,
      'shop_name': 'Studio',
      'artisan_name': 'Seller',
      'created_at': '2026-11-28T01:00:00Z',
      'approval_status': 'approved',
    });
    final attachment = mediaFromRow({
      'id': 'media',
      'product_id': 'product',
      'aspect_ratio': 2,
      'sort_order': 0,
    }, 'https://images.example.test/image');
    final product = productFromRow(
      {
        'id': 'product',
        'shop_id': shop.id,
        'title_en': 'Bowl',
        'title_hi': 'कटोरा',
        'price_inr': 250,
        'category': 'pottery',
        'stock_count': 1,
        'moderation_status': 'pending_review',
      },
      shop,
      media: [attachment],
    );
    expect(product.sellerUserId, account.id);
    expect(product.isDemo, isFalse);
    expect(product.isOfferedForSale(shop), isFalse);
    expect(product.media.single.isLocalAsset, isFalse);
    expect(product.ratio, 2);
    expect(shopFields(shop), isNot(contains('approval_status')));
    expect(productFields(product), isNot(contains('moderation_status')));
  });

  test('maps shared order snapshots without a catalog product', () {
    final order = orderFromRow({
      'id': 'order',
      'buyer_user_id': 'buyer',
      'shop_id': 'shop',
      'seller_user_id': 'seller',
      'shop_name': 'Studio',
      'placed_at': '2026-11-28T01:00:00Z',
      'order_items': [
        {
          'id': 'line',
          'product_id': 'archived-product',
          'shop_id': 'shop',
          'seller_user_id': 'seller',
          'shop_name': 'Studio',
          'product_title_en': 'Bowl',
          'product_title_hi': 'कटोरा',
          'unit_price_inr': 250,
          'quantity': 2,
        },
      ],
    });
    expect(order.totalInr, 500);
    expect(order.items.single.productTitleHi, 'कटोरा');
    expect(order.isDemo, isFalse);
    expect(order.paymentStatus, PaymentStatus.simulated);
    expect(Order.fromJson(order.toJson()).sellerUserId, 'seller');

    final legacy = order.toJson()..remove('sellerUserId');
    (legacy['items'] as List).single.remove('sellerUserId');
    final restored = Order.fromJson(legacy);
    expect(restored.sellerUserId, isNull);
    expect(restored.items.single.sellerUserId, isNull);
    expect(restored.totalInr, 500);
  });

  test('maps social posts with local assets and signed remote media', () {
    final post = socialPostFromRow({
      'id': 'post_1',
      'shop_id': 'shop_1',
      'author_user_id': 'seller_1',
      'caption_en': 'Fired clay batch',
      'caption_hi': 'पकी मिट्टी का बैच',
      'product_ids': ['prod_1'],
      'media_type': 'image',
      'save_count': 4,
      'like_count': 9,
      'created_at': '2026-11-28T03:00:00Z',
    }, resolvedMedia: 'https://cdn.example.test/signed-story.jpg');

    expect(post.sellerShopId, 'shop_1');
    expect(post.productIds, ['prod_1']);
    expect(post.mediaType, SocialMediaType.image);
    expect(post.mediaUrlOrAsset, 'https://cdn.example.test/signed-story.jpg');
    expect(post.isLocalAsset, isFalse);
    expect(post.isDemo, isFalse);
    expect(post.saveCount, 4);
    expect(post.likeCount, 9);
  });
}
