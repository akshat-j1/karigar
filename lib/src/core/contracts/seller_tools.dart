import 'order.dart';

enum ReviewTarget { seller, product }

class ReviewItem {
  const ReviewItem({
    required this.id,
    required this.target,
    required this.title,
    this.subtitle = '',
    this.photoUrls = const [],
    this.photosAvailable = true,
    this.submissionVersion,
    this.productRevision,
  });
  final String id;
  final ReviewTarget target;
  final String title;
  final String subtitle;
  final List<String> photoUrls;
  final bool photosAvailable;
  final String? submissionVersion;
  final int? productRevision;
}

class SellerEarnings {
  const SellerEarnings({
    required this.today,
    required this.sevenDays,
    required this.thirtyDays,
  });
  final int today;
  final int sevenDays;
  final int thirtyDays;
}

enum KhataDirection { theyOwe, paid }

class KhataEntry {
  const KhataEntry({
    required this.id,
    required this.customerName,
    required this.amount,
    required this.direction,
    required this.createdAt,
    this.note,
  });
  final String id;
  final String customerName;
  final int amount;
  final KhataDirection direction;
  final DateTime createdAt;
  final String? note;
}

List<OrderStatus> nextSellerOrderStatuses(OrderStatus status) =>
    switch (status) {
      OrderStatus.demoPlaced ||
      OrderStatus.pending => [OrderStatus.confirmed, OrderStatus.cancelled],
      OrderStatus.confirmed => [OrderStatus.packed, OrderStatus.cancelled],
      OrderStatus.packed => [OrderStatus.shipped, OrderStatus.cancelled],
      OrderStatus.shipped => [OrderStatus.delivered, OrderStatus.cancelled],
      _ => const [],
    };
