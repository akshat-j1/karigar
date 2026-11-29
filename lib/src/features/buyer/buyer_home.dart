import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/contracts/contracts.dart';
<<<<<<< HEAD
import '../../core/localization/localized_labels.dart';
=======
>>>>>>> origin/main
import '../../core/market_store.dart';
import '../../core/theme/design.dart';
import '../../core/widgets/voice_sheet.dart';
import 'artisan_shop_page.dart';
import 'cart_page.dart';
import 'order_receipt_dialog.dart';
import 'product_detail_page.dart';
import 'product_tile.dart';
import 'story_card.dart';

class BuyerHome extends StatefulWidget {
  const BuyerHome({super.key, required this.store, this.onUseAccount});
  final MarketStore store;
  final VoidCallback? onUseAccount;

  @override
  State<BuyerHome> createState() => _BuyerHomeState();
}

class _BuyerHomeState extends State<BuyerHome> {
  final search = TextEditingController();
<<<<<<< HEAD
=======
  final searchFocus = FocusNode();
>>>>>>> origin/main
  int tab = 0;
  Category? category;
  bool followingOnly = false;
  late int _lastMarketVersion;

  MarketStore get store => widget.store;
  @override
  void initState() {
    super.initState();
    _lastMarketVersion = widget.store.marketVersion;
    widget.store.addListener(_onStoreChanged);
    if (store.takeSavedNavigation()) tab = 1;
  }

  @override
  void didUpdateWidget(covariant BuyerHome oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.store != widget.store) {
      oldWidget.store.removeListener(_onStoreChanged);
      _lastMarketVersion = widget.store.marketVersion;
      widget.store.addListener(_onStoreChanged);
    }
  }

  void _onStoreChanged() {
    if (store.marketVersion == _lastMarketVersion) return;
    setState(() => _lastMarketVersion = store.marketVersion);
  }

  @override
  void dispose() {
    widget.store.removeListener(_onStoreChanged);
    search.dispose();
<<<<<<< HEAD
=======
    searchFocus.dispose();
>>>>>>> origin/main
    super.dispose();
  }

  Future<void> voiceSearch() async {
    final l10n = AppLocalizations.of(context)!;
    final transcript = await openVoiceSheet(
      context,
      speechService: store.speechCapture,
      languageCode: store.languageCode,
      hint: l10n.voiceSearchPromptHint,
      usesProviderCheck: !store.isDemo,
    );
    if (!mounted || transcript == null) return;
    if (store.isSavedVoiceRequest(transcript)) {
      setState(() => tab = 1);
      return;
    }
    setState(() {
      tab = 0;
      category = null;
      search.text = transcript;
    });
  }

  void openProduct(Product item, {String? heroTag}) {
    Navigator.push<void>(
      context,
      adaptiveMarketRoute(
        context,
        (context) =>
            ProductDetailPage(item: item, store: store, heroTag: heroTag),
      ),
    );
  }

  void openCart() {
    Navigator.push<void>(
      context,
      adaptiveMarketRoute(context, (context) => CartPage(store: store)),
    );
  }

  void openShop(String shopId, String shopName) {
    Navigator.push<void>(
      context,
      adaptiveMarketRoute(
        context,
        (context) => ArtisanShopPage(
          shopId: shopId,
          store: store,
          initialShopName: shopName,
        ),
      ),
    );
  }

  String _storyShopName(SocialPost post) {
    final cached = store.cachedShopById(post.sellerShopId);
    if (cached != null) return cached.shopName;
    for (final studio in store.featuredStudios) {
      if (studio.id == post.sellerShopId) return studio.name;
    }
    return '';
  }

  Product? _storyProduct(SocialPost post) {
    for (final id in post.productIds) {
      for (final item in store.publicCatalog) {
        if (item.id == id) return item;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final query = store.interpretBuyerQuery(search.text);
    final items = store.publicCatalog.where((item) {
      if (tab == 1) return store.isSaved(item);
      if (followingOnly && !store.isFollowingShop(item.shopId)) return false;
      if (category != null && category != item.category) return false;
      if (query.isEmpty) return true;
      return [
        item.id,
        item.en,
        item.hi,
        item.shop,
        item.category.en,
        item.category.hi,
        item.descriptionEn ?? '',
        item.descriptionHi ?? '',
        item.storyEn ?? '',
        item.storyHi ?? '',
      ].any((value) => value.toLowerCase().contains(query));
    }).toList();
    final stories = store.socialStories.where((post) {
      if (followingOnly && !store.isFollowingShop(post.sellerShopId)) {
        return false;
      }
      if (query.isEmpty) return true;
      return [
        post.captionEn,
        post.captionHi,
        _storyShopName(post),
      ].any((value) => value.toLowerCase().contains(query));
    }).toList();

    final showSkeletons =
        tab == 0 && !store.isDemo && store.isRefreshing && items.isEmpty;
    final showBlockingError =
        tab == 0 && !store.isDemo && store.loadFailed && items.isEmpty;
    final hasActiveFilters =
        search.text.trim().isNotEmpty || category != null || followingOnly;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
<<<<<<< HEAD
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
=======
              padding: const EdgeInsets.fromLTRB(16, 11, 12, 8),
>>>>>>> origin/main
              child: _header(context, l10n),
            ),
            if (tab == 0)
              Padding(
<<<<<<< HEAD
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
=======
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
>>>>>>> origin/main
                child: _filterControls(context, l10n),
              ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: store.refresh,
                child: CustomScrollView(
                  key: PageStorageKey(tab),
                  physics: const AlwaysScrollableScrollPhysics(),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    if (!store.isDemo && store.isRefreshing)
                      const SliverToBoxAdapter(
                        child: LinearProgressIndicator(),
                      ),
                    if (!store.isDemo && store.loadFailed && items.isNotEmpty)
                      SliverToBoxAdapter(
                        child: AppErrorState(
                          message: l10n.refreshError,
                          retryLabel: l10n.retryButton,
                          onRetry: store.refresh,
                        ),
                      ),
                    if (tab == 0)
                      SliverPadding(
<<<<<<< HEAD
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
=======
                        padding: const EdgeInsets.fromLTRB(16, 5, 16, 16),
>>>>>>> origin/main
                        sliver: SliverToBoxAdapter(
                          child: _promoAndHeading(context, l10n),
                        ),
                      ),
                    if (tab == 2)
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        sliver: SliverToBoxAdapter(
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    store.isDemo
                                        ? l10n.demoShopperTitle
                                        : store.currentUser?.email ??
                                              l10n.navProfile,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge,
                                  ),
                                  const SizedBox(height: 8),
                                  if (store.isDemo)
                                    Text(l10n.demoShopperSubtitle),
                                  const SizedBox(height: 18),
                                  FilledButton.icon(
                                    onPressed: () =>
                                        store.switchTo(Experience.seller),
                                    icon: const Icon(Icons.storefront_outlined),
                                    label: Text(l10n.openSellerStudio),
                                  ),
                                  if (!store.isDemo)
                                    OutlinedButton(
                                      onPressed: () => _signOut(l10n),
                                      child: Text(l10n.signOut),
                                    ),
                                  const SizedBox(height: 18),
                                  Text(
                                    l10n.buyerOrdersHeading,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                  const SizedBox(height: 8),
                                  if (store.buyerOrders.isEmpty)
                                    Text(l10n.buyerOrdersEmpty),
                                  for (final order in store.buyerOrders)
                                    OrderSummaryCard(
                                      store: store,
                                      order: order,
                                      onTap: () => showBuyerOrderReceipt(
                                        context,
                                        store,
                                        order,
                                      ),
                                    ),
                                  if (widget.onUseAccount != null)
                                    TextButton(
                                      onPressed: widget.onUseAccount,
                                      child: Text(l10n.useAccount),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      )
                    else if (showBlockingError)
                      SliverToBoxAdapter(
                        child: AppErrorState(
                          message: l10n.refreshError,
                          retryLabel: l10n.retryButton,
                          onRetry: store.refresh,
                        ),
                      )
                    else if (showSkeletons)
                      SliverPadding(
<<<<<<< HEAD
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                        sliver: SliverMasonryGrid.count(
                          crossAxisCount:
                              MediaQuery.sizeOf(context).width >= 720 ? 3 : 2,
                          mainAxisSpacing: 14,
                          crossAxisSpacing: 12,
=======
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        sliver: SliverMasonryGrid.count(
                          crossAxisCount: switch (MediaQuery.sizeOf(context)
                              .width) {
                            >= 900 => 4,
                            >= 400 => 3,
                            _ => 2,
                          },
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 10,
>>>>>>> origin/main
                          childCount: 4,
                          itemBuilder: (context, index) => _CatalogSkeletonTile(
                            aspectRatio: index.isEven ? 0.82 : 1.0,
                          ),
                        ),
                      )
                    else if (items.isEmpty)
                      SliverToBoxAdapter(
                        child: Column(
                          children: [
                            AppEmptyState(
                              message: tab == 1
                                  ? l10n.savedEmptyState
                                  : (followingOnly
                                        ? l10n.followingEmptyState
                                        : l10n.searchEmptyState),
                            ),
                            if (tab == 0 && hasActiveFilters)
                              OutlinedButton(
                                onPressed: () => setState(() {
                                  search.clear();
                                  category = null;
                                  followingOnly = false;
                                }),
                                child: Text(l10n.clearFiltersButton),
                              ),
                          ],
                        ),
                      )
                    else
                      SliverPadding(
<<<<<<< HEAD
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                        sliver: SliverMasonryGrid.count(
                          crossAxisCount:
                              MediaQuery.sizeOf(context).width >= 720 ? 3 : 2,
                          mainAxisSpacing: 14,
                          crossAxisSpacing: 12,
=======
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        sliver: SliverMasonryGrid.count(
                          crossAxisCount: switch (MediaQuery.sizeOf(context)
                              .width) {
                            >= 900 => 4,
                            >= 400 => 3,
                            _ => 2,
                          },
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 10,
>>>>>>> origin/main
                          childCount: items.length,
                          itemBuilder: (context, index) {
                            final item = items[index];
                            final tag = 'discover-${item.id}';
                            return RepaintBoundary(
                              child: ProductTile(
                                item: item,
                                store: store,
                                heroTag: tag,
                                onTap: () => openProduct(item, heroTag: tag),
                                onOpenShop: () =>
                                    openShop(item.shopId, item.shop),
                              ),
                            );
                          },
                        ),
                      ),
                    if (tab == 0 &&
                        category == null &&
                        (stories.isNotEmpty ||
                            (!store.isDemo && store.socialLoadFailed)))
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      l10n.artisanStoriesHeading,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                  if (!store.isDemo && store.socialLoadFailed)
                                    TextButton(
                                      onPressed: store.refreshSocial,
                                      child: Text(l10n.retryButton),
                                    ),
                                ],
                              ),
                              if (stories.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: IntrinsicHeight(
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        for (
                                          var index = 0;
                                          index < stories.length;
                                          index++
                                        ) ...[
                                          if (index > 0)
                                            const SizedBox(width: 12),
                                          Builder(
                                            builder: (context) {
                                              final post = stories[index];
                                              final shopName = _storyShopName(
                                                post,
                                              );
                                              final product = _storyProduct(
                                                post,
                                              );
                                              return RepaintBoundary(
                                                child: StoryCard(
                                                  post: post,
                                                  store: store,
                                                  shopName: shopName,
                                                  onOpenShop: () => openShop(
                                                    post.sellerShopId,
                                                    shopName,
                                                  ),
                                                  onOpenProduct: product == null
                                                      ? null
                                                      : () => openProduct(
                                                          product,
                                                        ),
                                                ),
                                              );
                                            },
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    if (tab == 0 &&
                        search.text.trim().isEmpty &&
                        category == null &&
                        !followingOnly &&
                        store.featuredStudios.isNotEmpty)
                      SliverPadding(
<<<<<<< HEAD
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
=======
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
>>>>>>> origin/main
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.artisanStudiosHeading,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final studio in store.featuredStudios)
                                    ActionChip(
                                      avatar: const Icon(
                                        Icons.storefront_outlined,
                                        size: 16,
                                        color: rust,
                                      ),
                                      backgroundColor: paper,
                                      label: Text(studio.name),
                                      onPressed: () =>
                                          openShop(studio.id, studio.name),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
<<<<<<< HEAD
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (index) => setState(() => tab = index),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.explore_outlined),
            label: l10n.navDiscover,
          ),
          NavigationDestination(
            icon: const Icon(Icons.favorite_border),
            label: l10n.navSaved,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            label: l10n.navProfile,
=======
      bottomNavigationBar: MarketBottomBar(
        voiceTooltip: l10n.voiceSearchTooltip,
        onVoice: voiceSearch,
        actions: [
          MarketBottomAction(
            label: store.languageCode == 'hi' ? 'होम' : 'Home',
            icon: Icons.home_outlined,
            selectedIcon: Icons.home_rounded,
            selected: tab == 0,
            onTap: () => setState(() => tab = 0),
          ),
          MarketBottomAction(
            label: l10n.navSaved,
            icon: Icons.explore_outlined,
            selectedIcon: Icons.explore,
            selected: tab == 1,
            onTap: () => setState(() => tab = 1),
          ),
          MarketBottomAction(
            label: store.languageCode == 'hi' ? 'क्रिएटर हब' : 'Creator Hub',
            icon: Icons.add_business_outlined,
            selectedIcon: Icons.add_business,
            onTap: () => store.switchTo(Experience.seller),
          ),
          MarketBottomAction(
            label: l10n.navProfile,
            icon: Icons.person_outline,
            selectedIcon: Icons.person,
            selected: tab == 2,
            onTap: () => setState(() => tab = 2),
>>>>>>> origin/main
          ),
        ],
      ),
    );
  }

<<<<<<< HEAD
  Widget _header(BuildContext context, AppLocalizations l10n) =>
      MarketBrandHeader(
        title: l10n.appTitle,
        subtitle: l10n.buyerTagline,
        badge: store.isDemo ? l10n.localDemoLabel : null,
        actions: [
          CartIconButton(store: store, onTap: openCart),
          if (!store.isDemo)
            IconButton(
              onPressed: store.isRefreshing ? null : store.refresh,
              tooltip: l10n.refreshButton,
              icon: const Icon(Icons.refresh),
            ),
          LanguageMenu(
            languageCode: store.languageCode,
            onSelected: store.setLanguageCode,
          ),
        ],
      );
=======
  Widget _header(BuildContext context, AppLocalizations l10n) => LayoutBuilder(
    builder: (context, constraints) => Row(
      children: [
        Expanded(child: BolDukaanBrand(compact: constraints.maxWidth < 380)),
        LanguageMenu(
          languageCode: store.languageCode,
          compact: constraints.maxWidth < 380,
          onSelected: store.setLanguageCode,
        ),
        CartIconButton(store: store, onTap: openCart),
        IconButton(
          onPressed: () =>
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(l10n.refreshButton))),
          tooltip: l10n.refreshButton,
          icon: const Icon(Icons.notifications_none_rounded),
        ),
      ],
    ),
  );
>>>>>>> origin/main

  Future<void> _signOut(AppLocalizations l10n) async {
    try {
      await store.signOut();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.authError)));
      }
    }
  }

  Widget _filterControls(BuildContext context, AppLocalizations l10n) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: search,
<<<<<<< HEAD
=======
              focusNode: searchFocus,
>>>>>>> origin/main
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.searchHint,
<<<<<<< HEAD
                prefixIcon: const Icon(Icons.search),
=======
                prefixIcon: const Icon(Icons.search_rounded, size: 26),
>>>>>>> origin/main
                suffixIcon: search.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () => setState(search.clear),
                        tooltip: l10n.clearSearchTooltip,
                        icon: const Icon(Icons.close),
                      ),
              ),
            ),
          ),
          const SizedBox(width: 8),
<<<<<<< HEAD
          IconButton.filled(
            onPressed: voiceSearch,
            tooltip: l10n.voiceSearchTooltip,
            icon: const Icon(Icons.mic_none),
          ),
        ],
      ),
      const SizedBox(height: 10),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final filter in [null, ...Category.values])
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(
                    filter == null
                        ? l10n.allCraftsFilter
                        : categoryLabel(l10n, filter),
                  ),
                  selected: !followingOnly && category == filter,
                  onSelected: (_) => setState(() {
                    category = filter;
                    if (filter == null) followingOnly = false;
                  }),
                ),
              ),
            FilterChip(
              avatar: Icon(
                followingOnly ? Icons.favorite : Icons.favorite_border,
                size: 16,
                color: rust,
              ),
              label: Text(l10n.followingFilterLabel),
              selected: followingOnly,
              onSelected: (value) => setState(() => followingOnly = value),
=======
          Container(
            width: 54,
            height: 54,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xffed8a5f), rustDark],
              ),
              boxShadow: [
                BoxShadow(
                  color: Color(0x2c9d4526),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: IconButton(
              onPressed: voiceSearch,
              tooltip: l10n.voiceSearchTooltip,
              color: Colors.white,
              icon: const Icon(Icons.mic_rounded, size: 27),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      SizedBox(
        height: 102,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            _CraftCategoryCard(
              label: l10n.allCraftsFilter,
              symbol: '▦',
              selected: category == null && !followingOnly,
              onTap: () => setState(() {
                category = null;
                followingOnly = false;
              }),
            ),
            const SizedBox(width: 9),
            _CraftCategoryCard(
              label: l10n.categoryPottery,
              symbol: '🏺',
              selected: category == Category.pottery,
              onTap: () => setState(() {
                category = Category.pottery;
                followingOnly = false;
              }),
            ),
            const SizedBox(width: 9),
            _CraftCategoryCard(
              label: store.languageCode == 'hi' ? 'हथकरघा' : 'Handloom',
              symbol: '🧶',
              selected: false,
              onTap: () => setState(() {
                category = Category.textiles;
                followingOnly = false;
              }),
            ),
            const SizedBox(width: 9),
            _CraftCategoryCard(
              label: l10n.categoryTextiles,
              symbol: '🥻',
              selected: category == Category.textiles,
              onTap: () => setState(() {
                category = Category.textiles;
                followingOnly = false;
              }),
            ),
            const SizedBox(width: 9),
            _CraftCategoryCard(
              label: l10n.categoryDecor,
              symbol: '🪔',
              selected: category == Category.decor,
              onTap: () => setState(() {
                category = Category.decor;
                followingOnly = false;
              }),
            ),
            const SizedBox(width: 9),
            _CraftCategoryCard(
              label: store.languageCode == 'hi' ? 'चित्रकला' : 'Art',
              symbol: '🎨',
              selected: false,
              onTap: () => setState(() {
                category = Category.decor;
                followingOnly = false;
              }),
            ),
            const SizedBox(width: 8),
            Center(
              child: FilterChip(
                avatar: Icon(
                  followingOnly ? Icons.favorite : Icons.favorite_border,
                  size: 16,
                  color: rust,
                ),
                label: Text(l10n.followingFilterLabel),
                selected: followingOnly,
                onSelected: (value) => setState(() => followingOnly = value),
                backgroundColor: paper,
                selectedColor: peach,
              ),
>>>>>>> origin/main
            ),
          ],
        ),
      ),
    ],
  );

  Widget _promoAndHeading(BuildContext context, AppLocalizations l10n) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (search.text.trim().isEmpty && category == null) ...[
            ClipRRect(
<<<<<<< HEAD
              borderRadius: BorderRadius.circular(AppRadii.feature),
              child: Stack(
                children: [
                  const Positioned.fill(child: CraftPhoto('hero')),
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xe5251710), Color(0x22251710)],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 26,
                    ),
                    child: Text(
                      l10n.heroBannerTitle,
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            color: Colors.white,
                            fontFamily: 'serif',
                            height: 1.15,
                          ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
          Text(
            l10n.exploreMarketHeading,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
=======
              borderRadius: BorderRadius.circular(26),
              child: SizedBox(
                height: 196,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const CraftPhoto('hero', alignment: Alignment.center),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [Color(0xe52b170f), Color(0x182b170f)],
                          stops: [0.0, 0.88],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 22, 100, 30),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          l10n.heroBannerTitle,
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(
                                color: Colors.white,
                                fontFamily: 'serif',
                                fontSize: 29,
                                height: 1.12,
                              ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 24,
                      bottom: 20,
                      child: Container(
                        width: 92,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xffe8794b),
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 15,
                      right: 0,
                      left: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var index = 0; index < 3; index++)
                            Container(
                              width: 9,
                              height: 9,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(
                                  alpha: index == 0 ? 1 : 0.55,
                                ),
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
          ],
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 2),
            child: Text(
              l10n.exploreMarketHeading,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800, fontFamily: 'serif'),
            ),
>>>>>>> origin/main
          ),
        ],
      );
}

<<<<<<< HEAD
=======
class _CraftCategoryCard extends StatelessWidget {
  const _CraftCategoryCard({
    required this.label,
    required this.symbol,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String symbol;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? peach : const Color(0xffffeee4),
    borderRadius: BorderRadius.circular(22),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        width: 88,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? const Color(0xffe8a180) : Colors.transparent,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              symbol,
              style: TextStyle(
                fontSize: symbol == '▦' ? 32 : 30,
                color: rustDark,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              label,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: ink,
                fontSize: 11,
                height: 1.15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

>>>>>>> origin/main
class _CatalogSkeletonTile extends StatelessWidget {
  const _CatalogSkeletonTile({required this.aspectRatio});

  final double aspectRatio;

  @override
  Widget build(BuildContext context) => Material(
    color: paper,
    borderRadius: BorderRadius.circular(AppRadii.card),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: aspectRatio,
          child: const ColoredBox(color: sand),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              SizedBox(height: 14, width: 110, child: ColoredBox(color: sand)),
              SizedBox(height: 6),
              SizedBox(height: 12, width: 72, child: ColoredBox(color: cream)),
            ],
          ),
        ),
      ],
    ),
  );
}
