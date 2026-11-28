import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/contracts/contracts.dart';
import '../../core/market_store.dart';
import '../../core/theme/design.dart';

String orderStatusLabel(AppLocalizations l10n, OrderStatus status) =>
    switch (status) {
      OrderStatus.confirmed => l10n.orderConfirmed,
      OrderStatus.packed => l10n.orderPacked,
      OrderStatus.shipped => l10n.orderShipped,
      OrderStatus.delivered => l10n.orderDelivered,
      OrderStatus.cancelled => l10n.orderCancelled,
      _ => l10n.statusPending,
    };

Future<void> showBuyerOrderReceipt(
  BuildContext context,
  MarketStore store,
  Order order,
) => showDialog<void>(
  context: context,
  builder: (context) => _BuyerOrderReceiptDialog(store: store, order: order),
);

class OrderSummaryCard extends StatelessWidget {
  const OrderSummaryCard({
    super.key,
    required this.store,
    required this.order,
    this.onTap,
  });

  final MarketStore store;
  final Order order;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.card),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      order.shopName,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: order.status == OrderStatus.cancelled
                          ? sand
                          : sage,
                      borderRadius: BorderRadius.circular(AppRadii.card),
                    ),
                    child: Text(
                      orderStatusLabel(l10n, order.status),
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                order.items
                    .map((item) {
                      final title = store.t(
                        item.productTitleEn,
                        item.productTitleHi,
                      );
                      return item.quantity > 1
                          ? '$title × ${item.quantity}'
                          : title;
                    })
                    .join(', '),
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${store.formatOrderDate(order.placedAt)} · ${l10n.cartItemCount(order.totalQuantity)}',
                      style: const TextStyle(color: muted, fontSize: 12),
                    ),
                  ),
                  Text(
                    store.formatPrice(order.totalInr),
                    style: const TextStyle(
                      color: rust,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BuyerOrderReceiptDialog extends StatelessWidget {
  const _BuyerOrderReceiptDialog({required this.store, required this.order});

  final MarketStore store;
  final Order order;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.orderReceiptTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              order.shopName,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${l10n.orderStatusLabel}: ${orderStatusLabel(l10n, order.status)}',
            ),
            Text(
              '${l10n.orderReferenceLabel}: ${order.id}',
              style: const TextStyle(color: muted, fontSize: 12),
            ),
            Text(
              store.formatOrderDate(order.placedAt),
              style: const TextStyle(color: muted, fontSize: 12),
            ),
            const Divider(height: 20),
            for (final item in order.items)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        '${store.t(item.productTitleEn, item.productTitleHi)} × ${item.quantity}',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(store.formatPrice(item.lineTotalInr)),
                  ],
                ),
              ),
            const Divider(height: 20),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.subtotalLabel,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                Text(
                  store.formatPrice(order.totalInr),
                  style: const TextStyle(
                    color: rust,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${l10n.orderPaymentLabel}: ${l10n.demoPaymentSimulated}',
              style: const TextStyle(color: muted, fontSize: 12),
            ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.doneButton),
        ),
      ],
    );
  }
}
