import 'package:material_ui/material_ui.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

import 'design.dart';
import 'market.dart';
import 'voice.dart';

class BuyerHome extends StatefulWidget {
  const BuyerHome({super.key, required this.store});
  final MarketStore store;

  @override
  State<BuyerHome> createState() => _BuyerHomeState();
}

class _BuyerHomeState extends State<BuyerHome> {
  final search = TextEditingController();
  int tab = 0;
  Category? category;

  MarketStore get store => widget.store;
  String t(String en, String hi) => store.t(en, hi);

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> voiceSearch() async {
    final transcript = await openVoice(
      context,
      store,
      t('Try “show me diyas”', 'जैसे “दीये दिखाओ”'),
    );
    if (!mounted || transcript == null) return;
    setState(() {
      tab = 0;
      category = null;
      search.text = transcript;
    });
  }

  @override
  Widget build(BuildContext context) {
    final query = buyerQuery(search.text);
    final items = catalog.where((item) {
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
              sliver: SliverToBoxAdapter(child: header(context)),
            ),
            if (tab == 0)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
                sliver: SliverToBoxAdapter(child: discovery(context)),
              ),
            if (tab == 2)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverToBoxAdapter(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            t('Demo shopper', 'डेमो खरीदार'),
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            t(
                              'Explore the marketplace or open the sample shop’s studio.',
                              'बाज़ार देखें या नमूना दुकान का स्टूडियो खोलें।',
                            ),
                          ),
                          const SizedBox(height: 18),
                          FilledButton.icon(
                            onPressed: () => store.switchTo(Experience.seller),
                            icon: const Icon(Icons.storefront_outlined),
                            label: Text(
                              t(
                                'Open Seller Studio',
                                'विक्रेता स्टूडियो खोलें',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              )
            else if (items.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(30),
                  child: Center(
                    child: Text(
                      tab == 1
                          ? t(
                              'Save a product to find it here.',
                              'पसंद की चीज़ें यहाँ सहेजें।',
                            )
                          : t(
                              'No matches. Try another search.',
                              'कोई उत्पाद नहीं मिला। कुछ और खोजें।',
                            ),
                    ),
                  ),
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
                  itemBuilder: (context, index) =>
                      _Tile(item: items[index], store: store),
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
            label: t('Discover', 'खोजें'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.favorite_border),
            label: t('Saved', 'पसंद'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            label: t('Profile', 'प्रोफ़ाइल'),
          ),
        ],
      ),
    );
  }

  Widget header(BuildContext context) => Row(
    children: [
      const BrandMark(),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              brandName(store),
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontFamily: 'serif', fontWeight: FontWeight.bold),
            ),
            Text(
              t('The handmade market', 'हस्तकला का बाज़ार'),
              style: const TextStyle(color: muted),
            ),
          ],
        ),
      ),
      LanguageMenu(store: store),
    ],
  );

  Widget discovery(BuildContext context) => Column(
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
                hintText: t(
                  'Find something handmade',
                  'हाथ से बनी चीज़ें खोजें',
                ),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: search.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () => setState(search.clear),
                        tooltip: t('Clear search', 'खोज हटाएँ'),
                        icon: const Icon(Icons.close),
                      ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            onPressed: voiceSearch,
            tooltip: t('Search by voice', 'बोलकर खोजें'),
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
                        ? t('All crafts', 'सभी')
                        : t(filter.en, filter.hi),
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
          borderRadius: BorderRadius.circular(24),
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
                  t(
                    'From the maker’s\nhands to yours.',
                    'कारीगर के हाथों से\nआपके घर तक।',
                  ),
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
        t('Explore the market', 'बाज़ार देखें'),
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
    ],
  );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.item, required this.store});
  final Product item;
  final MarketStore store;

  @override
  Widget build(BuildContext context) => Material(
    color: paper,
    borderRadius: BorderRadius.circular(18),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => showProduct(context, store, item),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: item.ratio,
            child: Stack(
              children: [
                Positioned.fill(child: CraftPhoto(item.photo)),
                Positioned(
                  top: 6,
                  right: 6,
                  child: IconButton.filledTonal(
                    style: IconButton.styleFrom(
                      backgroundColor: paper,
                      foregroundColor: rust,
                    ),
                    onPressed: () => store.toggleSaved(item),
                    tooltip: store.isSaved(item)
                        ? store.t('Remove from saved', 'पसंद से हटाएँ')
                        : store.t('Save', 'पसंद करें'),
                    icon: Icon(
                      store.isSaved(item)
                          ? Icons.favorite
                          : Icons.favorite_border,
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
                Text(
                  item.shop,
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
                const SizedBox(height: 5),
                Text(
                  rupees(item.price),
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

void showProduct(BuildContext context, MarketStore store, Product item) {
  Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (context) => _ProductPage(item: item, store: store),
    ),
  );
}

class _ProductPage extends StatefulWidget {
  const _ProductPage({required this.item, required this.store});
  final Product item;
  final MarketStore store;

  @override
  State<_ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends State<_ProductPage> {
  bool busy = false;

  String t(String en, String hi) => widget.store.t(en, hi);

  Future<void> buy() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final answer = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(t('Confirm demo order', 'डेमो ऑर्डर की पुष्टि करें')),
          content: Text(
            '${widget.store.title(widget.item)} · ${rupees(widget.item.price)}\n'
            '${t('No payment will be collected.', 'कोई भुगतान नहीं लिया जाएगा।')}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(t('Cancel', 'रद्द करें')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(t('Place order', 'ऑर्डर दें')),
            ),
          ],
        ),
      );
      if (!mounted || answer != true) return;
      await widget.store.checkout(widget.item);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t('Demo order placed', 'डेमो ऑर्डर मिल गया'))),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t(
              'Could not save the order. Try again.',
              'ऑर्डर सहेजा नहीं गया। फिर कोशिश करें।',
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.store.title(widget.item))),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: AspectRatio(
            aspectRatio: 1.08,
            child: CraftPhoto(widget.item.photo),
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
          rupees(widget.item.price),
          style: Theme.of(context).textTheme.titleLarge?.copyWith(color: rust),
        ),
        const SizedBox(height: 14),
        Text(
          t(
            'Sample listing for the marketplace demo.',
            'बाज़ार डेमो के लिए नमूना उत्पाद।',
          ),
        ),
      ],
    ),
    bottomNavigationBar: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: FilledButton.icon(
          onPressed: busy ? null : buy,
          icon: const Icon(Icons.shopping_bag_outlined),
          label: Text(t('Demo checkout', 'डेमो चेकआउट')),
        ),
      ),
    ),
  );
}
