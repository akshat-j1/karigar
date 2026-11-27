import 'package:material_ui/material_ui.dart';

import 'design.dart';
import 'market.dart';
import 'voice.dart';

class SellerHome extends StatefulWidget {
  const SellerHome({super.key, required this.store});
  final MarketStore store;

  @override
  State<SellerHome> createState() => _SellerHomeState();
}

class _SellerHomeState extends State<SellerHome> {
  int tab = 0;

  MarketStore get store => widget.store;
  String t(String en, String hi) => store.t(en, hi);

  Future<void> askStudio() async {
    final input = await openVoice(
      context,
      store,
      t('Try “How many orders today?”', 'जैसे “आज कितने ऑर्डर आए?”'),
    );
    if (!mounted || input == null) return;
    final count = store.ordersOn(DateTime.now()).length;
    switch (sellerIntent(input)) {
      case SellerIntent.showOrders:
        setState(() => tab = 1);
      case SellerIntent.todayOrders:
        showReply(
          t(
            'You received ${count == 1 ? '1 demo order' : '$count demo orders'} today.',
            'आज आपको $count डेमो ऑर्डर मिले।',
          ),
        );
      case SellerIntent.unknown:
        showReply(
          t(
            'Try asking for today’s order count or say “show orders”.',
            'आज के ऑर्डर की संख्या पूछें या “ऑर्डर दिखाओ” कहें।',
          ),
        );
    }
  }

  void showReply(String message) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.graphic_eq),
        title: Text(t('Studio assistant', 'स्टूडियो सहायक')),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(t('Done', 'ठीक है')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(
        key: PageStorageKey(tab),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        children: [
          Row(
            children: [
              const BrandMark(),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      brandName(store),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontFamily: 'serif',
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      t('Seller Studio', 'विक्रेता स्टूडियो'),
                      style: const TextStyle(color: muted),
                    ),
                  ],
                ),
              ),
              LanguageMenu(store: store),
            ],
          ),
          const SizedBox(height: 18),
          ...switch (tab) {
            0 => dashboard(context),
            1 => orders(context),
            _ => shop(context),
          },
        ],
      ),
    ),
    floatingActionButton: tab == 0
        ? null
        : FloatingActionButton(
            onPressed: askStudio,
            tooltip: t('Ask the studio', 'स्टूडियो से पूछें'),
            child: const Icon(Icons.mic),
          ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: tab,
      onDestinationSelected: (index) => setState(() => tab = index),
      destinations: [
        NavigationDestination(
          icon: const Icon(Icons.home_outlined),
          label: t('Home', 'होम'),
        ),
        NavigationDestination(
          icon: const Icon(Icons.inventory_2_outlined),
          label: t('Orders', 'ऑर्डर'),
        ),
        NavigationDestination(
          icon: const Icon(Icons.storefront_outlined),
          label: t('Shop', 'दुकान'),
        ),
      ],
    ),
  );

  List<Widget> dashboard(BuildContext context) {
    final today = store.ordersOn(DateTime.now());
    final sales = today.fold(0, (total, order) => total + order.product.price);
    return [
      ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            const Positioned.fill(child: CraftPhoto('hero')),
            const Positioned.fill(child: ColoredBox(color: Color(0x9d27170f))),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t('Hello, Lakshmi.', 'नमस्ते, लक्ष्मी जी।'),
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(color: Colors.white, fontFamily: 'serif'),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    MarketStore.sellerName,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    t('Sample shop', 'नमूना दुकान'),
                    style: const TextStyle(color: Color(0xffffdfc4)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      Center(
        child: DecoratedBox(
          decoration: const BoxDecoration(color: sand, shape: BoxShape.circle),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: IconButton.filled(
              onPressed: askStudio,
              tooltip: t('Ask the studio', 'स्टूडियो से पूछें'),
              style: IconButton.styleFrom(fixedSize: const Size.square(72)),
              icon: const Icon(Icons.mic, size: 34),
            ),
          ),
        ),
      ),
      const SizedBox(height: 8),
      Text(
        t('Ask your studio', 'अपने स्टूडियो से पूछें'),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 4),
      Text(
        t('Try “How many orders today?”', 'जैसे “आज कितने ऑर्डर आए?”'),
        textAlign: TextAlign.center,
        style: const TextStyle(color: muted),
      ),
      const SizedBox(height: 18),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _Metric(
              label: t('Orders today', 'आज के ऑर्डर'),
              value: '${today.length}',
              icon: Icons.inventory_2_outlined,
              color: sand,
              onTap: () => setState(() => tab = 1),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _Metric(
              label: t('Demo sales today', 'आज की डेमो बिक्री'),
              value: rupees(sales),
              icon: Icons.payments_outlined,
              color: sage,
            ),
          ),
        ],
      ),
      const SizedBox(height: 20),
      Text(
        t('My products', 'मेरे उत्पाद'),
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      SizedBox(
        height: 160,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (final item in catalog.where(
              (item) => item.shop == MarketStore.sellerName,
            ))
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: SizedBox(
                  width: 140,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: ColoredBox(
                      color: paper,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: CraftPhoto(item.photo)),
                          Padding(
                            padding: const EdgeInsets.all(8),
                            child: Text(
                              store.title(item),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ];
  }

  List<Widget> orders(BuildContext context) => [
    Text(
      t('Demo orders', 'डेमो ऑर्डर'),
      style: Theme.of(context).textTheme.headlineMedium,
    ),
    const SizedBox(height: 12),
    if (store.sellerOrders.isEmpty)
      Text(
        t(
          'Place a demo order from this shop in Buyer Mode to see it here.',
          'इस दुकान का डेमो ऑर्डर खरीदारी मोड से दें।',
        ),
      ),
    for (final order in store.sellerOrders)
      Card(
        child: ListTile(
          leading: const Icon(Icons.shopping_bag_outlined),
          title: Text(store.title(order.product)),
          subtitle: Text(
            MaterialLocalizations.of(context)
                .formatShortDate(order.placedAt.toLocal()),
          ),
          trailing: Text(rupees(order.product.price)),
        ),
      ),
  ];

  List<Widget> shop(BuildContext context) => [
    Text(
      MarketStore.sellerName,
      style: Theme.of(context).textTheme.headlineMedium,
    ),
    const SizedBox(height: 8),
    Text(
      t(
        'Sample pottery shop in the local demo.',
        'स्थानीय डेमो में मिट्टी के बर्तनों की नमूना दुकान।',
      ),
    ),
    const SizedBox(height: 18),
    FilledButton.icon(
      onPressed: () => store.switchTo(Experience.buyer),
      icon: const Icon(Icons.explore_outlined),
      label: Text(t('Open the marketplace', 'बाज़ार खोलें')),
    ),
  ];
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.onTap,
  });
  final String label, value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: color,
    borderRadius: BorderRadius.circular(20),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: ink),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            Text(label, style: const TextStyle(color: ink)),
          ],
        ),
      ),
    ),
  );
}
