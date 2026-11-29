import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:karigar/src/core/contracts/contracts.dart';
import 'package:karigar/src/core/repositories/repositories.dart';
import 'package:karigar/src/features/backend/supabase/supabase_cart_repository.dart';
import 'package:karigar/src/features/backend/supabase/supabase_social_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class _FakeCatalogRepo implements CatalogRepository {
  _FakeCatalogRepo(this.items);
  final List<Product> items;

  @override
  List<Product> get currentPublicCatalog => items;

  @override
  Future<Product?> getProductById(String productId) async =>
      items.where((e) => e.id == productId).firstOrNull;

  @override
  Future<List<Product>> listPublicCatalog({
    Category? category,
    String? query,
  }) async => items;

  @override
  Future<List<String>> listSavedProductIds(String userId) async => const [];

  @override
  Future<List<Product>> listSellerProducts(String shopId) async => items;

  @override
  Future<Product> saveSellerProduct(
    Product product, {
    Product? original,
  }) async => product;

  @override
  Future<void> deleteDraftProduct(String productId) async {}

  @override
  Future<bool> toggleSavedProduct(String userId, String productId) async =>
      true;
}

sb.SupabaseClient _mockSupabase(
  Future<http.Response> Function(http.Request request) handler,
) => sb.SupabaseClient(
  'https://project.example.test',
  'public-client-key',
  authOptions: const sb.AuthClientOptions(autoRefreshToken: false),
  httpClient: MockClient(handler),
);

http.Response _json(http.Request request, Object body, [int status = 200]) =>
    http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
      request: request,
    );

void main() {
  test('SupabaseSocialRepository reads public_social_posts, signs URLs, and toggles follows', () async {
    var followed = false;
    final client = _mockSupabase((request) async {
      final path = request.url.path;
      if (path == '/rest/v1/public_social_posts') {
        return _json(request, [
          {
            'id': 'post_signed',
            'shop_id': 'shop_1',
            'author_user_id': 'seller_1',
            'caption_en': 'Signed craft story',
            'caption_hi': 'सत्यापित कहानी',
            'product_ids': ['prod_1'],
            'media_type': 'image',
            'media_path': 'seller_1/prod_1/story.jpg',
            'is_local_asset': false,
            'save_count': 2,
            'like_count': 5,
            'created_at': '2026-11-28T09:00:00Z',
          },
          {
            'id': 'post_missing_media',
            'shop_id': 'shop_1',
            'author_user_id': 'seller_1',
            'caption_en': 'Fallback media story',
            'caption_hi': 'फ़ॉलबैक कहानी',
            'product_ids': <String>[],
            'media_type': 'image',
            'media_path': 'seller_1/prod_missing/gone.jpg',
            'is_local_asset': false,
            'save_count': 0,
            'like_count': 0,
            'created_at': '2026-11-28T08:00:00Z',
          },
        ]);
      }
      if (path.contains('/storage/v1/object/sign/product-media/')) {
        if (path.contains('prod_missing')) {
          return _json(request, {
            'statusCode': '400',
            'error': 'not_found',
            'message': 'Object not found',
          }, 400);
        }
        return _json(request, {
          'signedURL': '/object/sign/product-media/signed-token',
        });
      }
      if (path == '/rest/v1/follows') {
        if (request.method == 'GET') {
          return _json(request, [
            if (followed) {'shop_id': 'shop_1'},
          ]);
        }
        if (request.method == 'DELETE') {
          final wasFollowed = followed;
          followed = false;
          return _json(request, [
            if (wasFollowed) {'shop_id': 'shop_1'},
          ]);
        }
        if (request.method == 'POST') {
          followed = true;
          return _json(request, [
            {'user_id': 'buyer_1', 'shop_id': 'shop_1'},
          ]);
        }
      }
      if (path == '/rest/v1/rpc/shop_follower_counts') {
        return _json(request, [
          {'shop_id': 'shop_1', 'follower_count': followed ? 1 : 0},
        ]);
      }
      return _json(request, {'message': 'Unexpected path $path'}, 404);
    });

    final repo = SupabaseSocialRepository(client);
    final stories = await repo.listStories();
    expect(stories, hasLength(2));
    expect(
      stories.first.mediaUrlOrAsset,
      startsWith('https://project.example.test/storage/v1/object/sign/'),
    );
    expect(stories.last.mediaUrlOrAsset, isEmpty);

    expect(await repo.listFollowedShopIds('buyer_1'), isEmpty);
    expect(await repo.toggleFollowShop('buyer_1', 'shop_1'), isTrue);
    expect(repo.currentFollowedShopIds, contains('shop_1'));
    expect(await repo.getFollowerCounts(['shop_1']), {'shop_1': 1});
    expect(await repo.toggleFollowShop('buyer_1', 'shop_1'), isFalse);
    expect(repo.currentFollowedShopIds, isEmpty);
  });

  test('SupabaseCartRepository filters against approved catalog and calls replace_cart', () async {
    final expiry = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600;
    String segment(Map<String, Object> value) =>
        base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
    final token =
        "${segment({'alg': 'HS256'})}.${segment({'exp': expiry, 'sub': 'buyer_1'})}.test";
    final savedPayloads = <List<dynamic>>[];

    final client = _mockSupabase((request) async {
      switch (request.url.path) {
        case '/auth/v1/token':
          return _json(request, {
            'access_token': token,
            'refresh_token': 'refresh',
            'token_type': 'bearer',
            'expires_in': 3600,
            'user': {
              'id': 'buyer_1',
              'email': 'buyer@karigar.example.com',
              'aud': 'authenticated',
              'app_metadata': const <String, Object>{},
              'user_metadata': const <String, Object>{},
              'created_at': '2026-11-28T01:00:00Z',
            },
          });
        case '/rest/v1/cart_items':
          return _json(request, [
            {'product_id': 'bowl', 'quantity': 2},
            {'product_id': 'delisted_item', 'quantity': 1},
          ]);
        case '/rest/v1/rpc/replace_cart':
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          savedPayloads.add(body['p_items'] as List<dynamic>);
          return _json(request, const <Object>[]);
      }
      return _json(request, {'message': 'Unexpected path'}, 404);
    });

    await client.auth.signInWithPassword(
      email: 'buyer@karigar.example.com',
      password: 'test-password-123',
    );

    const approvedBowl = Product(
      'bowl',
      'Bowl',
      'कटोरा',
      250,
      Category.pottery,
      'diyas',
      1,
      shop: 'Studio',
      shopId: 'shop_1',
      stockCount: 5,
      moderationStatus: ProductModerationStatus.approved,
      isDemo: false,
    );
    final repo = SupabaseCartRepository(
      client,
      _FakeCatalogRepo([approvedBowl]),
    );

    final loaded = await repo.loadCart('buyer_1');
    expect(loaded.items, hasLength(1));
    expect(loaded.items.single.product.id, 'bowl');
    expect(loaded.items.single.quantity, 2);

    await repo.saveCart('buyer_1', loaded);
    expect(savedPayloads.single, [
      {'product_id': 'bowl', 'quantity': 2},
    ]);
    await repo.clearCart('buyer_1');
    expect(savedPayloads.last, isEmpty);
  });
}
