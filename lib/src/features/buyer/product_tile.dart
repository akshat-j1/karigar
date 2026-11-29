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
    final screenWidth = MediaQuery.sizeOf(context).width;
    final columnCount = screenWidth >= 900 ? 4 : (screenWidth >= 400 ? 3 : 2);
    final tileLogicalWidth = ((screenWidth - 42) / columnCount).clamp(
      110.0,
      320.0,
    );
    final photo = ListingPhoto(
      item,
      semanticLabel: store.title(item),
      maxLogicalWidth: tileLogicalWidth,
    );

    return Material(
      color: paper,
      borderRadius: BorderRadius.circular(21),
      clipBehavior: Clip.antiAlias,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(21),
          border: Border.all(color: const Color(0x16a34425)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0d5a3428),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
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
                      top: 7,
                      right: 7,
                      child: Material(
                        color: const Color(0xdffffbf6),
                        shape: const CircleBorder(),
                        child: IconButton(
                          constraints: const BoxConstraints.tightFor(
                            width: 48,
                            height: 48,
                          ),
                          padding: EdgeInsets.zero,
                          onPressed: () => _toggleSaved(context, l10n),
                          tooltip: saved
                              ? l10n.removeFromSavedTooltip
                              : l10n.saveTooltip,
                          color: saved ? rust : ink,
                          icon: Icon(
                            saved ? Icons.favorite : Icons.favorite_border,
                            size: 21,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(11, 8, 7, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      store.title(item),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        height: 1.2,
                      ),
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
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 3),
                    Text(
                      store.formatPrice(item.price),
                      style: const TextStyle(
                        color: rustDark,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        height: 1.15,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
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
