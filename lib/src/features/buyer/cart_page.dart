import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/contracts/contracts.dart';
import '../../core/localization/localized_labels.dart';
import '../../core/market_store.dart';
import '../../core/theme/design.dart';
import 'order_receipt_dialog.dart';

class CartIconButton extends StatelessWidget {
  const CartIconButton({super.key, required this.store, required this.onTap});

  final MarketStore store;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final l10n = AppLocalizations.of(context)!;
      final count = store.cart.totalItems;
      return Semantics(
        label: l10n.cartButtonSemantics(count),
        button: true,
        child: IconButton(
          onPressed: onTap,
          tooltip: l10n.cartTooltip,
          icon: Badge.count(
            count: count,
            isLabelVisible: count > 0,
            backgroundColor: rust,
            textColor: Colors.white,
            child: const Icon(Icons.shopping_cart_outlined),
          ),
        ),
      );
    },
  );
}

class CartPage extends StatefulWidget {
  const CartPage({super.key, required this.store});

  final MarketStore store;

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  final List<Order> _placedOrders = [];
  Map<String, Object> _failedByShopId = const {};
  bool _busy = false;

  MarketStore get store => widget.store;

  int _availableStock(Product item) {
    final live = store.publicCatalog
        .where((entry) => entry.id == item.id)
        .firstOrNull;
    return (live ?? item).stockCount;
  }

  Future<void> _updateQuantity(CartItem item, int nextQuantity) async {
    if (_busy || store.isSavingOrder) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() => _busy = true);
    try {
      await store.updateCartQuantity(item.product.id, nextQuantity);
      if (mounted && _failedByShopId.containsKey(item.product.shopId)) {
        final nextErrors = Map<String, Object>.from(_failedByShopId)
          ..remove(item.product.shopId);
        setState(() => _failedByShopId = nextErrors);
      }
    } on StateError catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              localizedErrorMessage(l10n, error, isDemo: store.isDemo),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.toolsError)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _removeItem(CartItem item) async {
    if (_busy || store.isSavingOrder) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() => _busy = true);
    try {
      await store.removeFromCart(item.product.id);
      if (mounted && _failedByShopId.containsKey(item.product.shopId)) {
        final nextErrors = Map<String, Object>.from(_failedByShopId)
          ..remove(item.product.shopId);
        setState(() => _failedByShopId = nextErrors);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.toolsError)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clearCart() async {
    if (_busy || store.isSavingOrder) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() => _busy = true);
    try {
      await store.clearCart();
      if (mounted) setState(() => _failedByShopId = const {});
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.toolsError)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _checkout() async {
    if (_busy || store.isSavingOrder || store.cart.isEmpty) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() => _busy = true);
    try {
      final result = await store.checkoutCart();
      if (!mounted) return;
      setState(() {
        _placedOrders.insertAll(0, result.orders);
        _failedByShopId = result.errorsByShopId;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            store.isDemo ? l10n.orderSaveError : l10n.sharedCheckoutError,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder: (context, _) {
      final l10n = AppLocalizations.of(context)!;
      final cart = store.cart;
      final shopGroups = cart.splitByShop();
      final busy = _busy || store.isSavingOrder;
      final hasRetry = _failedByShopId.isNotEmpty;
      final compactAppBar =
          MediaQuery.sizeOf(context).width < 460 &&
          MediaQuery.textScalerOf(context).scale(1) >= 1.25;

      return Scaffold(
        appBar: AppBar(
          title: Text(l10n.cartTitle),
          actions: [
            if (!cart.isEmpty)
              if (compactAppBar)
                IconButton(
                  tooltip: l10n.clearCartButton,
                  onPressed: busy ? null : _clearCart,
                  icon: const Icon(Icons.delete_sweep_outlined),
                )
              else
                TextButton(
                  onPressed: busy ? null : _clearCart,
                  child: Text(l10n.clearCartButton),
                ),
            LanguageMenu(
              languageCode: store.languageCode,
              onSelected: store.setLanguageCode,
            ),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                if (busy) ...[
                  const LinearProgressIndicator(),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (_placedOrders.isNotEmpty)
                  _receiptsCard(context, l10n, cart.isEmpty && !hasRetry),
                if (cart.isEmpty && _placedOrders.isEmpty)
                  Column(
                    children: [
                      AppEmptyState(message: l10n.emptyCartMessage),
                      FilledButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(l10n.browseMarketButton),
                      ),
                    ],
                  ),
                if (!cart.isEmpty) ...[
                  _demoBanner(context, l10n),
                  const SizedBox(height: AppSpacing.md),
                  for (final group in shopGroups)
                    _shopGroupCard(context, l10n, group, busy),
                ],
              ],
            ),
          ),
        ),
        bottomNavigationBar: cart.isEmpty
            ? null
            : _checkoutSummaryBar(
                context,
                l10n,
                cart,
                shopGroups.length,
                busy,
                hasRetry,
              ),
      );
    },
  );

  Widget _demoBanner(BuildContext context, AppLocalizations l10n) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: AppSpacing.sm,
    ),
    decoration: BoxDecoration(
      color: sand,
      borderRadius: BorderRadius.circular(AppRadii.card),
    ),
    child: Row(
      children: [
        const Icon(Icons.info_outline, color: ink, size: 20),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            l10n.demoCheckoutNotice,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );

  Widget _receiptsCard(
    BuildContext context,
    AppLocalizations l10n,
    bool allDone,
  ) => Card(
    color: paper,
    margin: const EdgeInsets.only(bottom: AppSpacing.lg),
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                allDone ? Icons.check_circle_outline : Icons.warning_amber,
                color: rust,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  allDone
                      ? l10n.checkoutCompleteTitle
                      : l10n.checkoutPartialTitle,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          if (!allDone) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.checkoutPartialHint,
              style: const TextStyle(color: muted),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.demoPaymentSimulated,
            style: const TextStyle(color: muted, fontSize: 12),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final order in _placedOrders)
            OrderSummaryCard(
              store: store,
              order: order,
              onTap: () => showBuyerOrderReceipt(context, store, order),
            ),
          if (allDone)
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.continueShoppingButton),
            ),
        ],
      ),
    ),
  );

  Widget _shopGroupCard(
    BuildContext context,
    AppLocalizations l10n,
    Cart group,
    bool busy,
  ) {
    final first = group.items.first.product;
    final shopError = _failedByShopId[first.shopId];
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.storefront_outlined, color: rust, size: 20),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    first.shop,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                Text(
                  store.formatPrice(group.subtotalInr),
                  style: const TextStyle(
                    color: rust,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            if (shopError != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: sand,
                  borderRadius: BorderRadius.circular(AppRadii.card),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.checkoutShopFailed(first.shop),
                      style: const TextStyle(
                        color: rust,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (_specificShopFailureDetail(l10n, shopError)
                        case final detail?) ...[
                      const SizedBox(height: 4),
                      Text(
                        detail,
                        style: const TextStyle(color: rust, fontSize: 12),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const Divider(height: 20),
            for (final item in group.items)
              _cartItemRow(context, l10n, item, busy),
          ],
        ),
      ),
    );
  }

  Widget _cartItemRow(
    BuildContext context,
    AppLocalizations l10n,
    CartItem item,
    bool busy,
  ) {
    final maxStock = _availableStock(item.product);
    final canIncrement = !busy && item.quantity < maxStock;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 64,
              height: 64,
              child: ListingPhoto(item.product, maxLogicalWidth: 64),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  store.title(item.product),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  store.formatPrice(item.product.price),
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    IconButton(
                      tooltip: l10n.decreaseQuantityTooltip,
                      onPressed: busy
                          ? null
                          : () => _updateQuantity(item, item.quantity - 1),
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text(
                      '${item.quantity}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    IconButton(
                      tooltip: l10n.increaseQuantityTooltip,
                      onPressed: canIncrement
                          ? () => _updateQuantity(item, item.quantity + 1)
                          : null,
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                    IconButton(
                      tooltip: l10n.removeFromCartTooltip,
                      onPressed: busy ? null : () => _removeItem(item),
                      icon: const Icon(Icons.delete_outline, color: muted),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            store.formatPrice(item.lineTotalInr),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _checkoutSummaryBar(
    BuildContext context,
    AppLocalizations l10n,
    Cart cart,
    int shopCount,
    bool busy,
    bool hasRetry,
  ) => Material(
    color: paper,
    elevation: 4,
    child: SafeArea(
      top: false,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: 4,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      l10n.separateShopOrdersNote(shopCount),
                      style: const TextStyle(color: muted, fontSize: 12),
                    ),
                    Wrap(
                      spacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '${l10n.subtotalLabel}:',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          store.formatPrice(cart.subtotalInr),
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: rust,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.demoCheckoutNotice,
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
                const SizedBox(height: AppSpacing.sm),
                FilledButton.icon(
                  onPressed: busy ? null : _checkout,
                  icon: const Icon(Icons.shopping_bag_outlined),
                  label: Text(
                    hasRetry
                        ? l10n.retryRemainingShopsButton
                        : l10n.checkoutAllShopsButton,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  String? _specificShopFailureDetail(AppLocalizations l10n, Object error) {
    final mapped = localizedErrorMessage(
      l10n,
      error,
      isDemo: store.isDemo,
      fallback: '',
    );
    return mapped.isEmpty ? null : mapped;
  }
}
