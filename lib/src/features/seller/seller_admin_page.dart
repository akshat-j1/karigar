import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/contracts/contracts.dart';
import '../../core/contracts/seller_tools.dart';
import '../../core/market_store.dart';
import 'saathi_chrome.dart';

class SellerAdminPage extends StatefulWidget {
  const SellerAdminPage({super.key, required this.store});
  final MarketStore store;

  @override
  State<SellerAdminPage> createState() => _SellerAdminPageState();
}

class _SellerAdminPageState extends State<SellerAdminPage> {
  ReviewTarget _target = ReviewTarget.seller;
  late Future<List<ReviewItem>> _pending;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    _pending = Future.sync(() => widget.store.pendingReviews(_target));
  }

  Future<void> _review(ReviewItem item, bool approved) async {
    final l10n = AppLocalizations.of(context)!;
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => _ReviewReason(approved),
    );
    if (!mounted || reason == null || !widget.store.canReview) return;
    setState(() => _saving = true);
    try {
      await widget.store.review(
        item,
        approved: approved,
        reason: reason.isEmpty ? null : reason,
      );
      if (mounted) setState(_refresh);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.reviewError)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final l10n = AppLocalizations.of(context)!;
      return Scaffold(
        appBar: AppBar(
          title: Text(l10n.adminReviews),
          actions: [
            if (widget.store.canReview)
              IconButton(
                tooltip: l10n.refreshButton,
                onPressed: _saving ? null : () => setState(_refresh),
                icon: const Icon(Icons.refresh),
              ),
          ],
        ),
        bottomNavigationBar: !widget.store.canReview
            ? null
            : SaathiPersistentDock(
                screen: SellerScreenContext.admin,
                languageCode: widget.store.languageCode,
                sessionState: VoiceSessionState.idle,
                hasShop: widget.store.activeShop != null,
                hasProducts: widget.store.sellerProducts.isNotEmpty,
                onOpenSaathi: () => showSaathiHelpSheet(
                  context,
                  languageCode: widget.store.languageCode,
                  screenContext: SellerScreenContext.admin,
                  isUnknownCommand: false,
                  hasShop: widget.store.activeShop != null,
                  hasProducts: widget.store.sellerProducts.isNotEmpty,
                  onSelectChip: (chip) {
                    if (chip.destination == SellerDestination.back) {
                      Navigator.of(context).maybePop();
                    }
                  },
                  onGoBack: () => Navigator.of(context).maybePop(),
                ),
                onSelectChip: (chip) {
                  if (chip.destination == SellerDestination.back) {
                    Navigator.of(context).maybePop();
                    return;
                  }
                  showSaathiHelpSheet(
                    context,
                    languageCode: widget.store.languageCode,
                    screenContext: SellerScreenContext.admin,
                    isUnknownCommand: false,
                    hasShop: widget.store.activeShop != null,
                    hasProducts: widget.store.sellerProducts.isNotEmpty,
                    onSelectChip: (selected) {
                      if (selected.destination == SellerDestination.back) {
                        Navigator.of(context).maybePop();
                      }
                    },
                    onGoBack: () => Navigator.of(context).maybePop(),
                  );
                },
              ),
        body: !widget.store.canReview
            ? Center(child: Text(l10n.reviewError))
            : Column(
                children: [
                  SegmentedButton<ReviewTarget>(
                    selected: {_target},
                    segments: [
                      ButtonSegment(
                        value: ReviewTarget.seller,
                        label: Text(l10n.reviewSellers),
                      ),
                      ButtonSegment(
                        value: ReviewTarget.product,
                        label: Text(l10n.reviewProducts),
                      ),
                    ],
                    onSelectionChanged: _saving
                        ? null
                        : (value) => setState(() {
                            _target = value.single;
                            _refresh();
                          }),
                  ),
                  Expanded(
                    child: FutureBuilder<List<ReviewItem>>(
                      future: _pending,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        if (snapshot.hasError) {
                          return Center(child: Text(l10n.reviewError));
                        }
                        final rows = snapshot.data ?? const [];
                        if (rows.isEmpty) {
                          return Center(child: Text(l10n.reviewEmpty));
                        }
                        return ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            for (final item in rows)
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      for (final url in item.photoUrls)
                                        Image.network(
                                          url,
                                          height: 160,
                                          fit: BoxFit.contain,
                                          errorBuilder: (_, _, _) =>
                                              const SizedBox.shrink(),
                                        ),
                                      Text(
                                        item.title,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                      Text(item.subtitle),
                                      if (!item.photosAvailable)
                                        Text(l10n.reviewError),
                                      Wrap(
                                        spacing: 8,
                                        children: [
                                          FilledButton(
                                            onPressed:
                                                _saving || !item.photosAvailable
                                                ? null
                                                : () => _review(item, true),
                                            child: Text(l10n.reviewApprove),
                                          ),
                                          OutlinedButton(
                                            onPressed: _saving
                                                ? null
                                                : () => _review(item, false),
                                            child: Text(l10n.reviewReject),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
      );
    },
  );
}

class _ReviewReason extends StatefulWidget {
  const _ReviewReason(this.approved);
  final bool approved;
  @override
  State<_ReviewReason> createState() => _ReviewReasonState();
}

class _ReviewReasonState extends State<_ReviewReason> {
  final _reason = TextEditingController();
  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final decision = widget.approved ? l10n.reviewApprove : l10n.reviewReject;
    return AlertDialog(
      title: Text(decision),
      content: TextField(
        controller: _reason,
        maxLength: 300,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(labelText: l10n.reviewReason),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancelButton),
        ),
        FilledButton(
          onPressed: widget.approved || _reason.text.trim().isNotEmpty
              ? () => Navigator.pop(context, _reason.text.trim())
              : null,
          child: Text(decision),
        ),
      ],
    );
  }
}
