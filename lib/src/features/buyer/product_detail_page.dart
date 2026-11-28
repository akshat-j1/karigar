import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/contracts/contracts.dart';
import '../../core/market_store.dart';
import '../../core/theme/design.dart';

class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({super.key, required this.item, required this.store});

  final Product item;
  final MarketStore store;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  bool busy = false;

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
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(widget.store.title(widget.item))),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.feature),
            child: AspectRatio(
              aspectRatio: 1.08,
              child: ListingPhoto(widget.item),
            ),
          ),
          const SizedBox(height: 18),
          Text(widget.item.shop, style: const TextStyle(color: muted)),
          Text(
            widget.store.title(widget.item),
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Text(
            widget.store.formatPrice(widget.item.price),
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(color: rust),
          ),
          const SizedBox(height: 14),
          if (widget.item.isDemo)
            Text(l10n.sampleListingNote)
          else if (widget.store.t(
                widget.item.descriptionEn ?? '',
                widget.item.descriptionHi ?? '',
              )
              case final description when description.isNotEmpty)
            Text(description),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: FilledButton.icon(
            onPressed: busy ? null : buy,
            icon: const Icon(Icons.shopping_bag_outlined),
            label: Text(l10n.demoCheckoutButton),
          ),
        ),
      ),
    );
  }
}
