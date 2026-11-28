import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/contracts/contracts.dart';
import '../../core/market_store.dart';
import '../../core/theme/design.dart';
import 'cart_page.dart';

class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({super.key, required this.item, required this.store});

  final Product item;
  final MarketStore store;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  bool busy = false;

  Product get _liveItem =>
      widget.store.publicCatalog
          .where((entry) => entry.id == widget.item.id)
          .firstOrNull ??
      widget.item;

  int get _inCartCount =>
      widget.store.cart.items
          .where((entry) => entry.product.id == widget.item.id)
          .firstOrNull
          ?.quantity ??
      0;

  void _openCart() {
    Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => CartPage(store: widget.store)),
    );
  }

  Future<void> _addToCart() async {
    if (busy || widget.store.isSavingOrder) return;
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => busy = true);
    try {
      await widget.store.addToCart(_liveItem);
      if (!mounted) return;
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(l10n.addedToCart),
            action: SnackBarAction(
              label: l10n.viewCartButton,
              onPressed: () {
                if (!navigator.mounted) return;
                navigator.push<void>(
                  MaterialPageRoute(
                    builder: (_) => CartPage(store: widget.store),
                  ),
                );
              },
            ),
          ),
        );
    } on StateError {
      if (!mounted) return;
      messenger
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(l10n.cartStockLimitReached)));
    } catch (_) {
      if (!mounted) return;
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              widget.store.isDemo
                  ? l10n.orderSaveError
                  : l10n.sharedCheckoutError,
            ),
          ),
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> buy() async {
    if (busy) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() => busy = true);
    try {
      final answer = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.confirmDemoOrderTitle),
          content: Text(
            l10n.confirmDemoOrderBody(
              widget.store.title(widget.item),
              widget.store.formatPrice(widget.item.price),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancelButton),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.placeOrderButton),
            ),
          ],
        ),
      );
      if (!mounted || answer != true) return;
      await widget.store.checkout(widget.item);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.demoOrderPlaced)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.store.isDemo
                ? l10n.orderSaveError
                : l10n.sharedCheckoutError,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.store,
    builder: (context, _) {
      final l10n = AppLocalizations.of(context)!;
      final live = _liveItem;
      final inCart = _inCartCount;
      final soldOut = live.stockCount <= 0;
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.store.title(live)),
          actions: [CartIconButton(store: widget.store, onTap: _openCart)],
        ),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.feature),
              child: AspectRatio(aspectRatio: 1.08, child: ListingPhoto(live)),
            ),
            const SizedBox(height: 18),
            Text(live.shop, style: const TextStyle(color: muted)),
            Text(
              widget.store.title(live),
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  widget.store.formatPrice(live.price),
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(color: rust),
                ),
                if (inCart > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: sage,
                      borderRadius: BorderRadius.circular(AppRadii.card),
                    ),
                    child: Text(
                      l10n.inCartCount(inCart),
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ),
                if (soldOut)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: sand,
                      borderRadius: BorderRadius.circular(AppRadii.card),
                    ),
                    child: Text(
                      l10n.outOfStockLabel,
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (live.isDemo)
              Text(l10n.sampleListingNote)
            else if (widget.store.t(
                  live.descriptionEn ?? '',
                  live.descriptionHi ?? '',
                )
                case final description when description.isNotEmpty)
              Text(description),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: busy || soldOut ? null : _addToCart,
                    icon: const Icon(Icons.add_shopping_cart),
                    label: Text(l10n.addToCartButton),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: busy || soldOut ? null : buy,
                    icon: const Icon(Icons.shopping_bag_outlined),
                    label: Text(l10n.demoCheckoutButton),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
