import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/contracts/contracts.dart';
import '../../core/contracts/seller_tools.dart';
import '../../core/market_store.dart';

String sellerOrderStatus(AppLocalizations l10n, OrderStatus status) =>
    switch (status) {
      OrderStatus.confirmed => l10n.orderConfirmed,
      OrderStatus.packed => l10n.orderPacked,
      OrderStatus.shipped => l10n.orderShipped,
      OrderStatus.delivered => l10n.orderDelivered,
      OrderStatus.cancelled => l10n.orderCancelled,
      _ => l10n.statusPending,
    };

Future<void> showSellerOrder(
  BuildContext context,
  MarketStore store,
  Order order,
) => showDialog<void>(
  context: context,
  builder: (_) => _SellerOrder(store, order),
);

class _SellerOrder extends StatefulWidget {
  const _SellerOrder(this.store, this.order);
  final MarketStore store;
  final Order order;
  @override
  State<_SellerOrder> createState() => _SellerOrderState();
}

class _SellerOrderState extends State<_SellerOrder> {
  bool _busy = false;
  bool _failed = false;

  Future<void> _transition(OrderStatus status) async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await widget.store.transitionSellerOrder(widget.order, status);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final store = widget.store;
    final order = widget.order;
    return AlertDialog(
      title: Text(l10n.sellerOrderDetails),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(sellerOrderStatus(l10n, order.status)),
            Text(l10n.demoOrdersHeading),
            for (final item in order.items)
              Text(
                '${store.t(item.productTitleEn, item.productTitleHi)} × ${item.quantity} · ${store.formatPrice(item.lineTotalInr)}',
              ),
            Text(store.formatPrice(order.totalInr)),
            if (_failed) Text(l10n.toolsError),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(l10n.doneButton),
        ),
        for (final next in nextSellerOrderStatuses(order.status))
          OutlinedButton(
            onPressed: _busy ? null : () => _transition(next),
            child: Text(sellerOrderStatus(l10n, next)),
          ),
      ],
    );
  }
}
