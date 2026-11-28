import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/contracts/contracts.dart';
import '../../core/market_store.dart';
import '../../core/theme/design.dart';
import 'cart_page.dart';
import 'product_detail_page.dart';
import 'product_tile.dart';

class ArtisanShopPage extends StatefulWidget {
  const ArtisanShopPage({
    super.key,
    required this.shopId,
    required this.store,
    this.initialShopName,
  });

  final String shopId;
  final MarketStore store;
  final String? initialShopName;

  @override
  State<ArtisanShopPage> createState() => _ArtisanShopPageState();
}

class _ArtisanShopPageState extends State<ArtisanShopPage> {
  SellerShop? _shop;
  List<Product> _products = const [];
  bool _loading = true;
  bool _failed = false;

  MarketStore get store => widget.store;

  @override
  void initState() {
    super.initState();
    _initForShop();
  }

  @override
  void didUpdateWidget(covariant ArtisanShopPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.shopId != widget.shopId || oldWidget.store != widget.store) {
      _initForShop();
    }
  }

  void _initForShop() {
    _shop = store.cachedShopById(widget.shopId);
    _products = _shop != null && _shop!.isApproved
        ? store.publicCatalog
              .where((item) => item.isOfferedForSale(_shop!))
              .toList(growable: false)
        : const [];
    _load();
  }

  Future<void> _load({bool force = false}) async {
    if (!mounted) return;
    setState(() {
      _loading = _shop == null || force;
      _failed = false;
    });
    try {
      final loaded = await store.loadShop(widget.shopId, forceRefresh: force);
      if (!mounted) return;
      if (loaded == null || !loaded.isApproved) {
        setState(() {
          _shop = loaded;
          _products = const [];
          _loading = false;
        });
        return;
      }
      final items = await store.loadPublicShopProducts(
        loaded,
        forceRefresh: force,
      );
      if (!mounted) return;
      setState(() {
        _shop = loaded;
        _products = items;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  void _openProduct(Product item) {
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => ProductDetailPage(item: item, store: store),
      ),
    );
  }

  void _openCart() {
    Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => CartPage(store: store)),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder: (context, _) {
      final l10n = AppLocalizations.of(context)!;
      final shop = _shop;
      final title = shop?.shopName ?? widget.initialShopName ?? l10n.appTitle;
      final liveProducts = shop == null || !shop.isApproved
          ? const <Product>[]
          : _products
                .where((item) => item.isOfferedForSale(shop))
                .toList(growable: false);

      return Scaffold(
        appBar: AppBar(
          title: Text(title),
          actions: [
            CartIconButton(store: store, onTap: _openCart),
            LanguageMenu(hindi: store.hindi, onSelected: store.setLanguage),
          ],
        ),
        body: _loading
            ? AppLoadingView(label: l10n.loadingShopLabel)
            : _failed
            ? AppErrorState(
                message: l10n.refreshError,
                retryLabel: l10n.retryButton,
                onRetry: () => _load(force: true),
              )
            : (shop == null || !shop.isApproved)
            ? AppEmptyState(
                message: l10n.shopNotAvailable,
                icon: Icons.store_mall_directory_outlined,
              )
            : RefreshIndicator(
                onRefresh: () => _load(force: true),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 980),
                    child: CustomScrollView(
                      slivers: [
                        SliverPadding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          sliver: SliverToBoxAdapter(
                            child: _shopHeader(
                              context,
                              l10n,
                              shop,
                              liveProducts,
                            ),
                          ),
                        ),
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.sm,
                              ),
                              child: Text(
                                l10n.shopProductsHeading,
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ),
                        if (liveProducts.isEmpty)
                          SliverToBoxAdapter(
                            child: AppEmptyState(
                              message: l10n.shopProductsEmpty,
                              icon: Icons.inventory_2_outlined,
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                            sliver: SliverMasonryGrid.count(
                              crossAxisCount:
                                  MediaQuery.sizeOf(context).width >= 720
                                  ? 3
                                  : 2,
                              mainAxisSpacing: 14,
                              crossAxisSpacing: 12,
                              childCount: liveProducts.length,
                              itemBuilder: (context, index) => ProductTile(
                                item: liveProducts[index],
                                store: store,
                                onTap: () => _openProduct(liveProducts[index]),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
      );
    },
  );

  Widget _shopHeader(
    BuildContext context,
    AppLocalizations l10n,
    SellerShop shop,
    List<Product> products,
  ) {
    final description = store.t(
      shop.descriptionEn ?? '',
      shop.descriptionHi ?? '',
    );
    final galleryMedia = [
      for (var i = 0; i < shop.imageAssets.length; i++)
        ProductMedia(
          id: '${shop.id}_asset_$i',
          productId: shop.id,
          urlOrAsset: shop.imageAssets[i],
          isLocalAsset: true,
        ),
      if (shop.imageAssets.isEmpty)
        for (final item in products) ...item.media.take(1),
    ];

    return Card(
      color: paper,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (galleryMedia.isNotEmpty) ...[
              SizedBox(
                height: 150,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: galleryMedia.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (context, index) => ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.card),
                    child: SizedBox(
                      width: 210,
                      height: 150,
                      child: MediaAttachmentView(galleryMedia[index]),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CircleAvatar(
                  radius: 24,
                  backgroundColor: sand,
                  foregroundColor: rust,
                  child: Icon(Icons.storefront_outlined),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        shop.shopName,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              fontFamily: 'serif',
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          l10n.artisanByLabel(shop.artisanName),
                          if (shop.city?.isNotEmpty == true)
                            shop.state?.isNotEmpty == true
                                ? '${shop.city}, ${shop.state}'
                                : shop.city!,
                        ].join(' · '),
                        style: const TextStyle(color: muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (shop.categories.isNotEmpty || shop.isDemo) ...[
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final cat in shop.categories)
                    Chip(
                      label: Text(store.t(cat.en, cat.hi)),
                      backgroundColor: sand,
                      side: BorderSide.none,
                    ),
                  if (shop.isDemo)
                    Chip(
                      label: Text(l10n.sampleShopLabel),
                      backgroundColor: cream,
                    ),
                ],
              ),
            ],
            if (description.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(description),
            ],
          ],
        ),
      ),
    );
  }
}
