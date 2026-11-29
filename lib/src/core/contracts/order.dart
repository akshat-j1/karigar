/// Lifecycle status for a demo or persisted marketplace order.
enum OrderStatus {
  demoPlaced,
  pending,
  confirmed,
  packed,
  shipped,
  delivered,
  cancelled,
}

/// Payment status kept distinct from fulfillment status.
enum PaymentStatus { simulated, pending, paid, failed, refunded }

/// Typed line item belonging to an [Order].
class OrderItem {
  const OrderItem({
    required this.id,
    required this.productId,
    required this.productTitleEn,
    required this.productTitleHi,
    required this.shopId,
    required this.shopName,
    required this.unitPriceInr,
    this.sellerUserId,
    this.quantity = 1,
    this.photo,
  });

  final String id;
  final String productId;
  final String productTitleEn;
  final String productTitleHi;
  final String shopId;
  final String shopName;
  final int unitPriceInr;
  final String? sellerUserId;
  final int quantity;
  final String? photo;

  int get lineTotalInr => unitPriceInr * quantity;

  Map<String, dynamic> toJson() => {
    'id': id,
    'productId': productId,
    'productTitleEn': productTitleEn,
    'productTitleHi': productTitleHi,
    'shopId': shopId,
    'shopName': shopName,
    'unitPriceInr': unitPriceInr,
    if (sellerUserId != null) 'sellerUserId': sellerUserId,
    'quantity': quantity,
    if (photo != null) 'photo': photo,
  };

  factory OrderItem.fromJson(Map<String, dynamic> json) => OrderItem(
    id: json['id'] as String,
    productId: json['productId'] as String,
    productTitleEn: json['productTitleEn'] as String,
    productTitleHi: json['productTitleHi'] as String,
    shopId: json['shopId'] as String,
    shopName: json['shopName'] as String,
    unitPriceInr: (json['unitPriceInr'] as num).toInt(),
    sellerUserId: json['sellerUserId'] as String?,
    quantity: (json['quantity'] as num?)?.toInt() ?? 1,
    photo: json['photo'] as String?,
  );
}

/// Typed contract for a buyer order containing one or more [OrderItem]s.
class Order {
  const Order({
    required this.id,
    required this.buyerUserId,
    required this.shopId,
    required this.shopName,
    required this.items,
    required this.placedAt,
    this.sellerUserId,
    this.status = OrderStatus.demoPlaced,
    this.paymentStatus = PaymentStatus.simulated,
    this.isDemo = true,
  });

  final String id;
  final String buyerUserId;
  final String shopId;
  final String shopName;
  final List<OrderItem> items;
  final DateTime placedAt;
  final String? sellerUserId;
  final OrderStatus status;
  final PaymentStatus paymentStatus;
  final bool isDemo;

  int get totalInr => items.fold(0, (sum, item) => sum + item.lineTotalInr);
  int get totalQuantity => items.fold(0, (sum, item) => sum + item.quantity);
  String get shortReference {
    final compact = id.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
    if (id.startsWith('demo_ord_')) {
      final timestamp = id.split('_')[2];
      return timestamp.length > 8
          ? timestamp.substring(timestamp.length - 8)
          : timestamp;
    }
    return compact.length <= 8
        ? compact
        : compact.substring(compact.length - 8);
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'buyerUserId': buyerUserId,
    if (sellerUserId != null) 'sellerUserId': sellerUserId,
    'shopId': shopId,
    'shopName': shopName,
    'items': items.map((item) => item.toJson()).toList(),
    'placedAt': placedAt.toUtc().toIso8601String(),
    'status': status.name,
    'paymentStatus': paymentStatus.name,
    'isDemo': isDemo,
  };

  factory Order.fromJson(Map<String, dynamic> json) => Order(
    id: json['id'] as String,
    buyerUserId: json['buyerUserId'] as String,
    sellerUserId: json['sellerUserId'] as String?,
    shopId: json['shopId'] as String,
    shopName: json['shopName'] as String,
    items: (json['items'] as List<dynamic>)
        .map((item) => OrderItem.fromJson(item as Map<String, dynamic>))
        .toList(),
    placedAt: DateTime.parse(json['placedAt'] as String),
    status:
        OrderStatus.values.asNameMap()[json['status']] ??
        OrderStatus.demoPlaced,
    paymentStatus:
        PaymentStatus.values.asNameMap()[json['paymentStatus']] ??
        PaymentStatus.simulated,
    isDemo: (json['isDemo'] as bool?) ?? true,
  );
}

/// A seller-visible order line rendered from the checkout snapshot.
class SellerOrderLine {
  const SellerOrderLine(this.orderId, this.item, this.placedAt);

  final String orderId;
  final OrderItem item;
  final DateTime placedAt;

  int get totalInr => item.lineTotalInr;
}
