import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/contracts/contracts.dart';
import '../../core/market_store.dart';
import '../../core/theme/design.dart';

class ProductTile extends StatelessWidget {
  const ProductTile({
    super.key,
    required this.item,
    required this.store,
    required this.onTap,
    this.onOpenShop,
    this.heroTag,
  });

  final Product item;
  final MarketStore store;
  final VoidCallback onTap;
  final VoidCallback? onOpenShop;
  final String? heroTag;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final saved = store.isSaved(item);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final tileLogicalWidth = MediaQuery.sizeOf(context).width >= 720
        ? 300.0
        : (MediaQuery.sizeOf(context).width / 2).clamp(150.0, 320.0);
    final photo = ListingPhoto(
      item,
      semanticLabel: store.title(item),
      maxLogicalWidth: tileLogicalWidth,
    );
    return Material(
      color: paper,
      borderRadius: BorderRadius.circular(AppRadii.card),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: item.ratio,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: heroTag != null && !reduceMotion
                        ? Hero(tag: heroTag!, child: photo)
                        : photo,
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: IconButton.filledTonal(
                      style: IconButton.styleFrom(
                        backgroundColor: paper,
                        foregroundColor: rust,
                      ),
                      onPressed: () => _toggleSaved(context, l10n),
                      tooltip: saved
                          ? l10n.removeFromSavedTooltip
                          : l10n.saveTooltip,
                      icon: Icon(
                        saved ? Icons.favorite : Icons.favorite_border,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    store.title(item),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  if (onOpenShop != null)
                    Semantics(
                      button: true,
                      excludeSemantics: true,
                      label: l10n.visitShopSemantics(item.shop),
                      child: InkWell(
                        onTap: onOpenShop,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: kMinInteractiveDimension,
                          ),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            widthFactor: 1,
                            child: Text(
                              item.shop,
                              style: const TextStyle(
                                color: muted,
                                fontSize: 12,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    Text(
                      item.shop,
                      style: const TextStyle(color: muted, fontSize: 12),
                    ),
                  const SizedBox(height: 5),
                  Text(
                    store.formatPrice(item.price),
                    style: const TextStyle(
                      color: rust,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleSaved(BuildContext context, AppLocalizations l10n) async {
    try {
      await store.toggleSaved(item);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.savedUpdateError)));
      }
    }
  }
}
