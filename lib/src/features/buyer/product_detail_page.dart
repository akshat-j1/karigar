import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/contracts/contracts.dart';
import '../../core/localization/localized_labels.dart';
import '../../core/market_store.dart';
import '../../core/theme/design.dart';
import 'artisan_shop_page.dart';
import 'cart_page.dart';

class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({
    super.key,
    required this.item,
    required this.store,
    this.heroTag,
  });

  final Product item;
  final MarketStore store;
  final String? heroTag;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  final PageController _pageController = PageController();
  bool busy = false;
  int _photoIndex = 0;
  SellerShop? _shop;
  bool _shopLoading = false;

  @override
  void initState() {
    super.initState();
    _shop = widget.store.cachedShopById(widget.item.shopId);
    _loadShop();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadShop() async {
    if (_shop != null) return;
    setState(() => _shopLoading = true);
    try {
      final loaded = await widget.store.loadShop(widget.item.shopId);
      if (mounted) {
        setState(() {
          _shop = loaded;
          _shopLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _shopLoading = false);
    }
  }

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
      adaptiveMarketRoute(context, (_) => CartPage(store: widget.store)),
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
                  adaptiveMarketRoute(
                    navigator.context,
                    (_) => CartPage(store: widget.store),
                  ),
                );
              },
            ),
          ),
        );
    } on StateError catch (error) {
      if (!mounted) return;
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              localizedErrorMessage(l10n, error, isDemo: widget.store.isDemo),
            ),
          ),
        );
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
    if (busy || widget.store.isSavingOrder) return;
    final live = _liveItem;
    final l10n = AppLocalizations.of(context)!;
    setState(() => busy = true);
    try {
      final answer = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.confirmDemoOrderTitle),
          content: Text(
            l10n.confirmDemoOrderBody(
              widget.store.title(live),
              widget.store.formatPrice(live.price),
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
      await widget.store.checkout(live);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.demoOrderPlaced)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              localizedErrorMessage(
                l10n,
                error,
                isDemo: widget.store.isDemo,
                fallback: widget.store.isDemo
                    ? l10n.orderSaveError
                    : l10n.sharedCheckoutError,
              ),
            ),
          ),
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _openShop(Product live) {
    Navigator.push<void>(
      context,
      adaptiveMarketRoute(
        context,
        (_) => ArtisanShopPage(
          shopId: live.shopId,
          store: widget.store,
          initialShopName: live.shop,
        ),
      ),
    );
  }

  Future<void> _toggleSaved(Product live, AppLocalizations l10n) async {
    try {
      await widget.store.toggleSaved(live);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.savedUpdateError)));
      }
    }
  }

  void _stepPhoto(int delta, int count) {
    if (!_pageController.hasClients) return;
    final next = (_photoIndex + delta).clamp(0, count - 1);
    final duration = motionDuration(context);
    if (duration == Duration.zero) {
      _pageController.jumpToPage(next);
      return;
    }
    _pageController.animateToPage(
      next,
      duration: duration,
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.store,
    builder: (context, _) {
      final l10n = AppLocalizations.of(context)!;
      final live = _liveItem;
      final mediaList = live.effectiveMedia;
      final inCart = _inCartCount;
      final soldOut = live.stockCount <= 0;
      final saved = widget.store.isSaved(live);
      final wide = MediaQuery.sizeOf(context).width >= 820;

      return Scaffold(
        appBar: AppBar(
          title: Text(widget.store.title(live)),
          actions: [
            IconButton(
              onPressed: () => _toggleSaved(live, l10n),
              tooltip: saved ? l10n.removeFromSavedTooltip : l10n.saveTooltip,
              icon: Icon(
                saved ? Icons.favorite : Icons.favorite_border,
                color: saved ? rust : null,
              ),
            ),
            CartIconButton(store: widget.store, onTap: _openCart),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 980),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 5,
                          child: _carousel(
                            context,
                            l10n,
                            mediaList,
                            widget.store.title(live),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xl),
                        Expanded(
                          flex: 6,
                          child: _detailsColumn(
                            context,
                            l10n,
                            live,
                            inCart,
                            soldOut,
                          ),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _carousel(
                          context,
                          l10n,
                          mediaList,
                          widget.store.title(live),
                        ),
                        const SizedBox(height: 18),
                        _detailsColumn(context, l10n, live, inCart, soldOut),
                      ],
                    ),
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 980),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final textScale = MediaQuery.textScalerOf(context).scale(1);
                    final stackButtons =
                        constraints.maxWidth < 360 || textScale >= 1.5;
                    final cartButton = OutlinedButton.icon(
                      onPressed: busy || soldOut ? null : _addToCart,
                      icon: const Icon(Icons.add_shopping_cart),
                      label: Text(l10n.addToCartButton),
                    );
                    final checkoutButton = FilledButton.icon(
                      onPressed: busy || soldOut ? null : buy,
                      icon: const Icon(Icons.shopping_bag_outlined),
                      label: Text(l10n.demoCheckoutButton),
                    );
                    if (stackButtons) {
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          cartButton,
                          const SizedBox(height: 10),
                          checkoutButton,
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: cartButton),
                        const SizedBox(width: 10),
                        Expanded(child: checkoutButton),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _carousel(
    BuildContext context,
    AppLocalizations l10n,
    List<ProductMedia> mediaList,
    String productTitle,
  ) {
    final current = _photoIndex.clamp(0, mediaList.length - 1);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.feature),
          child: AspectRatio(
            aspectRatio: 1.05,
            child: Stack(
              children: [
                PageView.builder(
                  controller: _pageController,
                  itemCount: mediaList.length,
                  onPageChanged: (index) => setState(() => _photoIndex = index),
                  itemBuilder: (context, index) {
                    final image = MediaAttachmentView(
                      mediaList[index],
                      fallbackAltText: l10n.productPhotoSemantics(
                        productTitle,
                        index + 1,
                        mediaList.length,
                      ),
                    );
                    final reduceMotion = MediaQuery.disableAnimationsOf(
                      context,
                    );
                    if (index == 0 && widget.heroTag != null && !reduceMotion) {
                      return Hero(tag: widget.heroTag!, child: image);
                    }
                    return image;
                  },
                ),
                if (mediaList.length > 1) ...[
                  Positioned(
                    right: 12,
                    top: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xb8292019),
                        borderRadius: BorderRadius.circular(AppRadii.card),
                      ),
                      child: Text(
                        '${current + 1}/${mediaList.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  if (current > 0)
                    Positioned(
                      left: 8,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: IconButton.filledTonal(
                          tooltip: l10n.previousPhotoTooltip,
                          style: IconButton.styleFrom(
                            backgroundColor: paper,
                            foregroundColor: ink,
                          ),
                          onPressed: () => _stepPhoto(-1, mediaList.length),
                          icon: const Icon(Icons.chevron_left),
                        ),
                      ),
                    ),
                  if (current < mediaList.length - 1)
                    Positioned(
                      right: 8,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: IconButton.filledTonal(
                          tooltip: l10n.nextPhotoTooltip,
                          style: IconButton.styleFrom(
                            backgroundColor: paper,
                            foregroundColor: ink,
                          ),
                          onPressed: () => _stepPhoto(1, mediaList.length),
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
        if (mediaList.length > 1) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < mediaList.length; i++)
                AnimatedContainer(
                  duration: motionDuration(
                    context,
                    const Duration(milliseconds: 180),
                  ),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: i == current ? 18 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: i == current ? rust : sand,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _detailsColumn(
    BuildContext context,
    AppLocalizations l10n,
    Product live,
    int inCart,
    bool soldOut,
  ) {
    final description = widget.store.t(
      live.descriptionEn ?? '',
      live.descriptionHi ?? '',
    );
    final story = widget.store.t(live.storyEn ?? '', live.storyHi ?? '');
    final catLabel = categoryLabel(l10n, live.category);
    final shop = _shop;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Chip(
              label: Text(catLabel),
              backgroundColor: sand,
              side: BorderSide.none,
            ),
            if (live.isDemo)
              Chip(label: Text(l10n.sampleShopLabel), backgroundColor: paper),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          widget.store.title(live),
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontFamily: 'serif', fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              widget.store.formatPrice(live.price),
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(color: rust, fontWeight: FontWeight.bold),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: soldOut || live.stockCount <= 3 ? sand : sage,
                borderRadius: BorderRadius.circular(AppRadii.card),
              ),
              child: Text(
                soldOut
                    ? l10n.outOfStockLabel
                    : (live.stockCount <= 3
                          ? l10n.lowStockCount(live.stockCount)
                          : l10n.inStockCount(live.stockCount)),
                style: Theme.of(context).textTheme.labelMedium,
              ),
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
          ],
        ),
        const SizedBox(height: 16),
        if (description.isNotEmpty) ...[
          Text(description, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 12),
        ],
        if (live.isDemo) ...[
          Text(
            l10n.sampleListingNote,
            style: const TextStyle(color: muted, fontSize: 12),
          ),
          const SizedBox(height: 14),
        ],
        if (story.isNotEmpty) ...[
          Card(
            color: paper,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.craftStoryHeading,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(story),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        Card(
          color: paper,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadii.card),
            onTap: () => _openShop(live),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const CircleAvatar(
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
                              shop?.shopName ?? live.shop,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            if (shop != null)
                              Text(
                                [
                                  l10n.artisanByLabel(shop.artisanName),
                                  if (shop.city?.isNotEmpty == true) shop.city!,
                                ].join(' · '),
                                style: const TextStyle(
                                  color: muted,
                                  fontSize: 12,
                                ),
                              )
                            else if (_shopLoading)
                              Text(
                                l10n.loadingShopLabel,
                                style: const TextStyle(
                                  color: muted,
                                  fontSize: 12,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (MediaQuery.textScalerOf(context).scale(1) < 1.25) ...[
                        const SizedBox(width: AppSpacing.xs),
                        TextButton(
                          onPressed: () => _openShop(live),
                          child: Text(l10n.visitShopButton),
                        ),
                      ],
                    ],
                  ),
                  if (MediaQuery.textScalerOf(context).scale(1) >= 1.25) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => _openShop(live),
                        child: Text(l10n.visitShopButton),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
