import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/contracts/contracts.dart';
import '../../core/market_store.dart';
import '../../core/theme/design.dart';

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
  bool _loading = true;
  bool _failed = false;

  MarketStore get store => widget.store;

  @override
  void initState() {
    super.initState();
    _shop = store.cachedShopById(widget.shopId);
    _loading = _shop == null;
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
      setState(() {
        _shop = loaded;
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final shop = _shop;
    final title = shop?.shopName ?? widget.initialShopName ?? l10n.appTitle;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: _loading
          ? AppLoadingView(label: l10n.loadingShopLabel)
          : _failed
          ? AppErrorState(
              message: l10n.refreshError,
              retryLabel: l10n.refreshButton,
              onRetry: () => _load(force: true),
            )
          : (shop == null || !shop.isApproved)
          ? AppEmptyState(
              message: l10n.shopNotAvailable,
              icon: Icons.store_mall_directory_outlined,
            )
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          shop.shopName,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.artisanByLabel(shop.artisanName),
                          style: const TextStyle(color: muted),
                        ),
                        if (shop.city != null && shop.city!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            shop.state?.isNotEmpty == true
                                ? '${shop.city}, ${shop.state}'
                                : shop.city!,
                            style: const TextStyle(color: muted),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
