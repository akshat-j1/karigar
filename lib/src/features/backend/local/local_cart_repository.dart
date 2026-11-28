import 'dart:convert';
import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/contracts/contracts.dart';
import '../../../core/repositories/repositories.dart';
import 'seed_data.dart' as seed;

/// [SharedPreferences]-backed local implementation of [CartRepository].
///
/// Falls back to in-memory storage when constructed without [prefs] in tests.
class LocalCartRepository implements CartRepository {
  LocalCartRepository({
    this.prefs,
    this.catalog,
    this.knownProducts,
    this.isDemo = true,
  }) {
    _hydrate();
  }

  static const _cartKey = 'cart';
  final SharedPreferences? prefs;
  final CatalogRepository? catalog;
  final List<Product>? knownProducts;
  final bool isDemo;
  late Cart _cart = Cart(isDemo: isDemo);
  bool _writing = false;

  void _hydrate() {
    final prefs = this.prefs;
    if (prefs == null) return;
    final rawEntries = prefs.getStringList(_cartKey);
    if (rawEntries == null) {
      _cart = Cart(isDemo: isDemo);
      return;
    }
    final available = _availableProducts();
    final merged = <String, CartItem>{};
    for (final entry in rawEntries) {
      try {
        final decoded = jsonDecode(entry);
        if (decoded is! Map<String, dynamic>) continue;
        final productId = decoded['productId'];
        final quantity = (decoded['quantity'] as num?)?.toInt();
        if (productId is! String ||
            quantity == null ||
            quantity <= 0 ||
            quantity > Cart.maxLineQuantity) {
          continue;
        }
        final product = available[productId];
        if (product == null || product.stockCount <= 0) continue;
        final existingQty = merged[productId]?.quantity ?? 0;
        final capped = math.min(
          existingQty + quantity,
          math.min(product.stockCount, Cart.maxLineQuantity),
        );
        if (capped <= 0) continue;
        merged[productId] = CartItem(product: product, quantity: capped);
        if (merged.length >= Cart.maxLines) break;
      } catch (_) {
        // Skip malformed persisted entries rather than failing startup.
      }
    }
    _cart = Cart(items: List.unmodifiable(merged.values), isDemo: isDemo);
  }

  Map<String, Product> _availableProducts() {
    final source =
        knownProducts ?? catalog?.currentPublicCatalog ?? seed.catalog;
    return {for (final item in source) item.id: item};
  }

  @override
  Cart get cachedCart => _cart;

  @override
  Future<Cart> loadCart(String userId) async {
    _hydrate();
    return _cart;
  }

  @override
  Future<Cart> saveCart(String userId, Cart cart) async {
    if (cart.items.length > Cart.maxLines) {
      throw ArgumentError('Cart supports at most ${Cart.maxLines} lines');
    }
    for (final item in cart.items) {
      if (item.quantity <= 0 || item.quantity > Cart.maxLineQuantity) {
        throw ArgumentError.value(
          item.quantity,
          'quantity',
          'Cart line quantity must be between 1 and ${Cart.maxLineQuantity}',
        );
      }
    }
    final normalized = Cart(
      items: List.unmodifiable(cart.items),
      isDemo: isDemo,
    );
    final prefs = this.prefs;
    if (prefs != null) {
      if (_writing) throw StateError('A cart update is already in progress');
      _writing = true;
      try {
        final encoded = normalized.items
            .map(
              (item) => jsonEncode({
                'productId': item.product.id,
                'quantity': item.quantity,
              }),
            )
            .toList(growable: false);
        if (!await prefs.setStringList(_cartKey, encoded)) {
          throw StateError('Unable to save cart');
        }
      } finally {
        _writing = false;
      }
    }
    _cart = normalized;
    return _cart;
  }

  @override
  Future<void> clearCart(String userId) async {
    await saveCart(userId, Cart(isDemo: isDemo));
  }
}
