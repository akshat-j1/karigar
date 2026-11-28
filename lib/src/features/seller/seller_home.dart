import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/contracts/contracts.dart';
import '../../core/market_store.dart';
import '../../core/theme/design.dart';
import '../../core/widgets/voice_sheet.dart';
import 'seller_metric_card.dart';
import 'seller_editor.dart';

class SellerHome extends StatefulWidget {
  const SellerHome({super.key, required this.store, this.onUseAccount});
  final MarketStore store;
  final VoidCallback? onUseAccount;

  @override
  State<SellerHome> createState() => _SellerHomeState();
}

class _SellerHomeState extends State<SellerHome> {
  int tab = 0;

  MarketStore get store => widget.store;

  Future<void> askStudio() async {
    final l10n = AppLocalizations.of(context)!;
    final input = await openVoiceSheet(
      context,
      speechService: store.speechCapture,
      languageCode: store.languageCode,
      hint: l10n.sellerVoicePromptHint,
    );
    if (!mounted || input == null) return;
    final response = await store.askSellerStudio(input);
    if (!mounted) return;
    final count = store.ordersOn(DateTime.now()).length;
    switch (response.action) {
      case VoiceActionType.navigateToOrders:
        setState(() => tab = 1);
      case VoiceActionType.replyOnly:
        showReply(l10n.sellerTodayOrdersReply(count));
      case VoiceActionType.requestClarification:
      case VoiceActionType.requestConfirmation:
        showReply(response.localizedMessage(store.hindi));
      case VoiceActionType.showGuidance:
      case VoiceActionType.none:
      case VoiceActionType.filterCatalog:
      case VoiceActionType.navigateToSaved:
      case VoiceActionType.openProductDraft:
        showReply(l10n.sellerUnknownIntentReply);
    }
  }

  void showReply(String message) {
    final l10n = AppLocalizations.of(context)!;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.graphic_eq),
        title: Text(l10n.studioAssistantTitle),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.doneButton),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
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
                        l10n.appTitle,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontFamily: 'serif',
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        l10n.sellerStudioSubtitle,
                        style: const TextStyle(color: muted),
                      ),
                    ],
                  ),
                ),
                if (store.isDemo)
                  Text(l10n.localDemoLabel)
                else
                  IconButton(
                    onPressed: store.isRefreshing ? null : store.refresh,
                    tooltip: l10n.refreshButton,
                    icon: const Icon(Icons.refresh),
                  ),
                LanguageMenu(hindi: store.hindi, onSelected: store.setLanguage),
              ],
            ),
            const SizedBox(height: 18),
            if (!store.isDemo && store.isRefreshing)
              const LinearProgressIndicator(),
            if (!store.isDemo && store.loadFailed) Text(l10n.refreshError),
            ...switch (tab) {
              0 => _dashboard(context, l10n),
              1 => _orders(context, l10n),
              _ => _shop(context, l10n),
            },
          ],
        ),
      ),
      floatingActionButton: tab == 0
          ? null
          : FloatingActionButton(
              onPressed: askStudio,
              tooltip: l10n.askStudioTooltip,
              child: const Icon(Icons.mic),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (index) => setState(() => tab = index),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            label: l10n.navHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.inventory_2_outlined),
            label: l10n.navOrders,
          ),
          NavigationDestination(
            icon: const Icon(Icons.storefront_outlined),
            label: l10n.navShop,
          ),
        ],
      ),
    );
  }

  List<Widget> _dashboard(BuildContext context, AppLocalizations l10n) {
    final today = store.ordersOn(DateTime.now());
    final sales = today.fold(0, (total, order) => total + order.totalInr);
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
                    store.isDemo
                        ? l10n.sellerGreeting
                        : store.activeShop?.artisanName ??
                              l10n.sellerStudioSubtitle,
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(color: Colors.white, fontFamily: 'serif'),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    store.activeShop?.shopName ?? l10n.navShop,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  if (store.isDemo)
                    Text(
                      l10n.sampleShopLabel,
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
              tooltip: l10n.askStudioTooltip,
              style: IconButton.styleFrom(fixedSize: const Size.square(72)),
              icon: const Icon(Icons.mic, size: 34),
            ),
          ),
        ),
      ),
      const SizedBox(height: 8),
      Text(
        l10n.askYourStudioHeading,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 4),
      Text(
        l10n.sellerVoicePromptHint,
        textAlign: TextAlign.center,
        style: const TextStyle(color: muted),
      ),
      const SizedBox(height: 18),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: SellerMetricCard(
              label: l10n.ordersTodayLabel,
              value: '${today.length}',
              icon: Icons.inventory_2_outlined,
              color: sand,
              onTap: () => setState(() => tab = 1),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SellerMetricCard(
              label: l10n.demoSalesTodayLabel,
              value: store.formatPrice(sales),
              icon: Icons.payments_outlined,
              color: sage,
            ),
          ),
        ],
      ),
      const SizedBox(height: 20),
      Text(
        l10n.myProductsHeading,
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      if (!store.isDemo)
        FilledButton.icon(
          onPressed:
              store.isRefreshing || store.loadFailed && store.activeShop == null
              ? null
              : () => showSellerEditor(
                  context,
                  store,
                  shop: store.activeShop == null,
                ),
          icon: const Icon(Icons.add),
          label: Text(
            store.activeShop == null ? l10n.createShop : l10n.createProduct,
          ),
        ),
      SizedBox(
        height: store.isDemo ? 160 : 204,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (final item in store.sellerProducts)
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
                          Expanded(child: ListingPhoto(item)),
                          Padding(
                            padding: const EdgeInsets.all(8),
                            child: Text(
                              store.title(item),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (!store.isDemo)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                              child: Text(switch (item.moderationStatus) {
                                ProductModerationStatus.draft =>
                                  l10n.statusDraft,
                                ProductModerationStatus.pendingReview =>
                                  l10n.statusPending,
                                ProductModerationStatus.approved =>
                                  l10n.statusApproved,
                                ProductModerationStatus.rejected =>
                                  l10n.statusRejected,
                                ProductModerationStatus.removed =>
                                  l10n.statusRemoved,
                              }),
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

  List<Widget> _orders(BuildContext context, AppLocalizations l10n) => [
    Text(
      l10n.demoOrdersHeading,
      style: Theme.of(context).textTheme.headlineMedium,
    ),
    const SizedBox(height: 12),
    if (store.sellerOrders.isEmpty) Text(l10n.sellerOrdersEmpty),
    for (final order in store.sellerOrders)
      Card(
        child: ListTile(
          leading: const Icon(Icons.shopping_bag_outlined),
          title: Text(
            store.t(order.item.productTitleEn, order.item.productTitleHi),
          ),
          subtitle: Text(
            MaterialLocalizations.of(context)
                .formatShortDate(order.placedAt.toLocal()),
          ),
          trailing: Text(store.formatPrice(order.totalInr)),
        ),
      ),
  ];

  List<Widget> _shop(BuildContext context, AppLocalizations l10n) => [
    Text(
      store.activeShop?.shopName ?? l10n.navShop,
      style: Theme.of(context).textTheme.headlineMedium,
    ),
    const SizedBox(height: 8),
    if (store.isDemo) Text(l10n.samplePotteryDescription),
    if (!store.isDemo)
      if (store.activeShop case final shop?)
        Text(switch (shop.approvalStatus) {
          SellerApprovalStatus.pending => l10n.statusPending,
          SellerApprovalStatus.approved => l10n.statusApproved,
          SellerApprovalStatus.rejected => l10n.statusRejected,
          SellerApprovalStatus.suspended => l10n.statusSuspended,
        }),
    const SizedBox(height: 18),
    FilledButton.icon(
      onPressed: () => store.switchTo(Experience.buyer),
      icon: const Icon(Icons.explore_outlined),
      label: Text(l10n.openMarketplaceButton),
    ),
    if (!store.isDemo)
      OutlinedButton(
        onPressed: () => _signOut(l10n),
        child: Text(l10n.signOut),
      ),
    if (widget.onUseAccount != null)
      TextButton(onPressed: widget.onUseAccount, child: Text(l10n.useAccount)),
  ];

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
}
