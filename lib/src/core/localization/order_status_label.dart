import 'package:karigar/l10n/app_localizations.dart';

import '../contracts/contracts.dart';

String orderStatusLabel(AppLocalizations l10n, OrderStatus status) =>
    switch (status) {
      OrderStatus.confirmed => l10n.orderConfirmed,
      OrderStatus.packed => l10n.orderPacked,
      OrderStatus.shipped => l10n.orderShipped,
      OrderStatus.delivered => l10n.orderDelivered,
      OrderStatus.cancelled => l10n.orderCancelled,
      _ => l10n.statusPending,
    };
