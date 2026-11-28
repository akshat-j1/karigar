import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/contracts/contracts.dart';
import '../../core/market_store.dart';
import '../../core/theme/design.dart';

class StoryCard extends StatelessWidget {
  const StoryCard({
    super.key,
    required this.post,
    required this.store,
    this.shopName,
    this.onOpenShop,
    this.onOpenProduct,
    this.width = 252,
  });

  final SocialPost post;
  final MarketStore store;
  final String? shopName;
  final VoidCallback? onOpenShop;
  final VoidCallback? onOpenProduct;
  final double width;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final hasMedia = post.mediaUrlOrAsset.trim().isNotEmpty;
    final caption = store.storyCaption(post);
    final following = store.isFollowingShop(post.sellerShopId);

    return SizedBox(
      width: width,
      child: Material(
        color: paper,
        borderRadius: BorderRadius.circular(AppRadii.card),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpenProduct ?? onOpenShop,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 132,
                width: double.infinity,
                child: hasMedia
                    ? MediaAttachmentView(
                        ProductMedia(
                          id: post.id,
                          productId:
                              post.productIds.firstOrNull ?? post.sellerShopId,
                          urlOrAsset: post.mediaUrlOrAsset,
                          isLocalAsset: post.isLocalAsset,
                          aspectRatio: 1.4,
                        ),
                        maxLogicalWidth: width,
                      )
                    : const ColoredBox(
                        color: sand,
                        child: Center(
                          child: Icon(
                            Icons.auto_stories_outlined,
                            color: rust,
                            size: 28,
                          ),
                        ),
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (shopName != null && shopName!.isNotEmpty) ...[
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: onOpenShop,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: kMinInteractiveDimension,
                                ),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    shopName!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: rust,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (following)
                            Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: Icon(
                                Icons.check_circle,
                                size: 15,
                                color: rust,
                                semanticLabel: l10n.followingShopButton,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                    ],
                    Text(
                      caption,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (onOpenProduct != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        l10n.viewLinkedCraftButton,
                        style: const TextStyle(
                          color: rust,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
