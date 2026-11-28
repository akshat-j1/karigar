import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/contracts/contracts.dart';
import '../../core/market_store.dart';
import '../../core/theme/design.dart';
import '../../core/widgets/voice_sheet.dart';
import 'product_detail_page.dart';
import 'product_tile.dart';

class BuyerHome extends StatefulWidget {
  const BuyerHome({super.key, required this.store, this.onUseAccount});
  final MarketStore store;
  final VoidCallback? onUseAccount;

  @override
  State<BuyerHome> createState() => _BuyerHomeState();
}

class _BuyerHomeState extends State<BuyerHome> {
  final search = TextEditingController();
  int tab = 0;
  Category? category;

  MarketStore get store => widget.store;
  @override
  void initState() {
    super.initState();
    if (store.takeSavedNavigation()) tab = 1;
  }

  @override
  void dispose() {
    search.dispose();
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

  void openProduct(Product item) {
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (context) => ProductDetailPage(item: item, store: store),
      ),
    );
  }

  String _categoryLabel(AppLocalizations l10n, Category filter) =>
      switch (filter) {
        Category.pottery => l10n.categoryPottery,
        Category.textiles => l10n.categoryTextiles,
        Category.decor => l10n.categoryDecor,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final query = store.interpretBuyerQuery(search.text);
    final items = store.publicCatalog.where((item) {
      if (tab == 1) return store.isSaved(item);
      return (category == null || category == item.category) &&
          [
            item.id,
            item.en,
            item.hi,
            item.shop,
            item.category.en,
            item.category.hi,
          ].any((value) => value.toLowerCase().contains(query));
    }).toList();

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          key: PageStorageKey(tab),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              sliver: SliverToBoxAdapter(child: _header(context, l10n)),
            ),
            if (!store.isDemo && store.isRefreshing)
              const SliverToBoxAdapter(child: LinearProgressIndicator()),
            if (!store.isDemo && store.loadFailed)
              SliverToBoxAdapter(
                child: AppEmptyState(message: l10n.refreshError),
              ),
            if (tab == 0)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
                sliver: SliverToBoxAdapter(child: _discovery(context, l10n)),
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
                                : store.currentUser?.email ?? l10n.navProfile,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 8),
                          if (store.isDemo) Text(l10n.demoShopperSubtitle),
                          const SizedBox(height: 18),
                          FilledButton.icon(
                            onPressed: () => store.switchTo(Experience.seller),
                            icon: const Icon(Icons.storefront_outlined),
                            label: Text(l10n.openSellerStudio),
                          ),
                          if (!store.isDemo)
                            OutlinedButton(
                              onPressed: () => _signOut(l10n),
                              child: Text(l10n.signOut),
                            ),
                          if (!store.isDemo) ...[
                            const SizedBox(height: 18),
                            Text(
                              l10n.demoOrdersHeading,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            if (store.buyerOrders.isEmpty)
                              Text(l10n.buyerOrdersEmpty),
                            for (final order in store.buyerOrders)
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  order.items
                                      .map(
                                        (item) => store.t(
                                          item.productTitleEn,
                                          item.productTitleHi,
                                        ),
                                      )
                                      .join(', '),
                                ),
                                subtitle: Text(
                                  store.formatOrderDate(order.placedAt),
                                ),
                                trailing: Text(
                                  store.formatPrice(order.totalInr),
                                ),
                              ),
                          ],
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
            else if (items.isEmpty)
              SliverToBoxAdapter(
                child: AppEmptyState(
                  message: tab == 1
                      ? l10n.savedEmptyState
                      : l10n.searchEmptyState,
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                sliver: SliverMasonryGrid.count(
                  crossAxisCount: MediaQuery.sizeOf(context).width >= 720
                      ? 3
                      : 2,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 12,
                  childCount: items.length,
                  itemBuilder: (context, index) => ProductTile(
                    item: items[index],
                    store: store,
                    onTap: () => openProduct(items[index]),
                  ),
                ),
              ),
          ],
        ),
      ),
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
          ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context, AppLocalizations l10n) => Row(
    children: [
      const BrandMark(),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  l10n.appTitle,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontFamily: 'serif',
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (store.isDemo) Text(l10n.localDemoLabel),
              ],
            ),
            Text(l10n.buyerTagline, style: const TextStyle(color: muted)),
          ],
        ),
      ),
      if (!store.isDemo)
        IconButton(
          onPressed: store.isRefreshing ? null : store.refresh,
          tooltip: l10n.refreshButton,
          icon: const Icon(Icons.refresh),
        ),
      LanguageMenu(hindi: store.hindi, onSelected: store.setLanguage),
    ],
  );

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

  Widget _discovery(BuildContext context, AppLocalizations l10n) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: search,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.searchHint,
                prefixIcon: const Icon(Icons.search),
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
                        : _categoryLabel(l10n, filter),
                  ),
                  selected: category == filter,
                  onSelected: (_) => setState(() => category = filter),
                ),
              ),
          ],
        ),
      ),
      if (search.text.trim().isEmpty && category == null) ...[
        const SizedBox(height: 16),
        ClipRRect(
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
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontFamily: 'serif',
                    height: 1.15,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 20),
      Text(
        l10n.exploreMarketHeading,
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
    ],
  );
}
