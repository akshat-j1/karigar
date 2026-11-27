import 'product.dart';

/// Typed line item inside a buyer shopping [Cart].
class CartItem {
  const CartItem({required this.product, this.quantity = 1});

  final Product product;
  final int quantity;

  int get lineTotalInr => product.price * quantity;

  CartItem copyWith({Product? product, int? quantity}) => CartItem(
    product: product ?? this.product,
    quantity: quantity ?? this.quantity,
  );
}

/// Typed buyer cart state.
class Cart {
  const Cart({this.items = const [], this.isDemo = true});

  final List<CartItem> items;
  final bool isDemo;

  bool get isEmpty => items.isEmpty;
  int get totalItems => items.fold(0, (sum, item) => sum + item.quantity);
  int get subtotalInr => items.fold(0, (sum, item) => sum + item.lineTotalInr);

  Cart addItem(Product product, {int quantity = 1}) {
    if (quantity <= 0) return this;
    final next = <CartItem>[];
    var updated = false;
    for (final existing in items) {
      if (existing.product.id == product.id) {
        next.add(existing.copyWith(quantity: existing.quantity + quantity));
        updated = true;
      } else {
        next.add(existing);
      }
    }
    if (!updated) {
      next.add(CartItem(product: product, quantity: quantity));
    }
    return Cart(items: List.unmodifiable(next), isDemo: isDemo);
  }

  Cart updateQuantity(String productId, int quantity) {
    if (quantity <= 0) return removeItem(productId);
    final next = items
        .map(
          (item) => item.product.id == productId
              ? item.copyWith(quantity: quantity)
              : item,
        )
        .toList();
    return Cart(items: List.unmodifiable(next), isDemo: isDemo);
  }

  Cart removeItem(String productId) {
    final next = items.where((item) => item.product.id != productId).toList();
    return Cart(items: List.unmodifiable(next), isDemo: isDemo);
  }

  Cart clear() => Cart(items: const [], isDemo: isDemo);
}
