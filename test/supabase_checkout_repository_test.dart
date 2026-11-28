import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:karigar/src/core/contracts/contracts.dart';
import 'package:karigar/src/features/backend/supabase/supabase_auth_repository.dart';
import 'package:karigar/src/features/backend/supabase/supabase_order_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

void main() {
  test('checkout reads committed lines and retries with the same key', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final keys = <String>[];
    var orderReads = 0;
    final expiry = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600;
    String segment(Map<String, Object> value) =>
        base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
    final token =
        "${segment({'alg': 'HS256'})}.${segment({'exp': expiry, 'sub': 'buyer'})}.test";
    final client = sb.SupabaseClient(
      'https://project.example.test',
      'public-client-key',
      authOptions: const sb.AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        http.Response jsonResponse(Object body, [int status = 200]) =>
            http.Response(
              jsonEncode(body),
              status,
              headers: {'content-type': 'application/json; charset=utf-8'},
              request: request,
            );
        switch (request.url.path) {
          case '/auth/v1/token':
            return jsonResponse({
              'access_token': token,
              'refresh_token': 'fixture-refresh',
              'token_type': 'bearer',
              'expires_in': 3600,
              'user': {
                'id': 'buyer',
                'email': 'buyer@example.test',
                'aud': 'authenticated',
                'app_metadata': const <String, Object>{},
                'user_metadata': const <String, Object>{},
                'created_at': '2026-11-28T01:00:00Z',
              },
            });
          case '/rest/v1/rpc/place_order':
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            keys.add(body['p_idempotency_key'] as String);
            expect(body['p_items'], [
              {'product_id': 'bowl', 'quantity': 1},
            ]);
            expect(request.url.queryParameters['select'], 'id');
            return jsonResponse({'id': 'placed'});
          case '/rest/v1/orders':
            expect(request.url.queryParameters['id'], 'eq.placed');
            expect(request.url.queryParameters['select'], '*,order_items(*)');
            orderReads++;
            if (orderReads == 1) {
              return jsonResponse({
                'message': 'Read failed',
                'code': 'P0001',
              }, 400);
            }
            return jsonResponse({
              'id': 'placed',
              'buyer_user_id': 'buyer',
              'seller_user_id': 'seller',
              'shop_id': 'shop',
              'shop_name': 'River Studio',
              'placed_at': '2026-11-28T01:00:00Z',
              'order_items': [
                {
                  'id': 'line',
                  'product_id': 'bowl',
                  'shop_id': 'shop',
                  'seller_user_id': 'seller',
                  'shop_name': 'River Studio',
                  'product_title_en': 'Bowl',
                  'product_title_hi': 'कटोरा',
                  'unit_price_inr': 250,
                  'quantity': 1,
                },
              ],
            });
        }
        fail('Unexpected request to ${request.url.path}');
      }),
    );
    addTearDown(client.dispose);
    await SupabaseAuthRepository(client)
        .signIn('buyer@example.test', 'fixture');
    const product = Product(
      'bowl',
      'Bowl',
      'कटोरा',
      1,
      Category.pottery,
      '',
      1,
      shopId: 'shop',
      sellerUserId: 'seller',
      isDemo: false,
    );
    await expectLater(
      SupabaseOrderRepository(
        client,
        prefs,
      ).placeSingleProductOrder(buyerUserId: 'buyer', product: product),
      throwsA(isA<sb.PostgrestException>()),
    );
    final repository = SupabaseOrderRepository(client, prefs);
    final order = await repository.placeSingleProductOrder(
      buyerUserId: 'buyer',
      product: product,
    );
    expect(keys, [keys.first, keys.first]);
    expect(order.items.single.unitPriceInr, 250);
    expect(repository.cachedOrders.single.id, 'placed');
  });
}
