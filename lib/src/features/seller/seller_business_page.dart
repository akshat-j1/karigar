import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/contracts/contracts.dart';
import '../../core/contracts/seller_tools.dart';
import '../../core/market_store.dart';

class SellerBusinessPage extends StatefulWidget {
  const SellerBusinessPage({super.key, required this.store});
  final MarketStore store;

  @override
  State<SellerBusinessPage> createState() => _SellerBusinessPageState();
}

class _SellerBusinessPageState extends State<SellerBusinessPage> {
  late Future<SellerEarnings> _data;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _data = Future.sync(widget.store.loadEarnings);
  }

  Future<void> _change(Future<void> Function() action) async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) setState(_load);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.toolsError)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _editStock(Product product) async {
    final stock = await showDialog<int>(
      context: context,
      builder: (_) => _NumberForm(product),
    );
    if (mounted && stock != null) {
      await _change(() => widget.store.setSellerStock(product, stock));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final store = widget.store;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Text(l10n.openSellerTools),
          actions: [
            IconButton(
              tooltip: l10n.refreshButton,
              icon: const Icon(Icons.refresh),
              onPressed: _busy ? null : () => _change(store.refresh),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              l10n.inventoryTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            for (final product in store.sellerProducts)
              ListTile(
                title: Text(store.title(product)),
                subtitle: Text('${l10n.stockField} · ${product.stockCount}'),
                trailing: IconButton(
                  tooltip: l10n.editStock,
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: _busy ? null : () => _editStock(product),
                ),
              ),
            const SizedBox(height: 12),
            FutureBuilder<SellerEarnings>(
              future: _data,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const LinearProgressIndicator();
                }
                if (snapshot.hasError) return Text(l10n.toolsError);
                final earnings = snapshot.requireData;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.earningsTitle,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    for (final (label, amount) in [
                      (l10n.todayLabel, earnings.today),
                      (l10n.sevenDaysLabel, earnings.sevenDays),
                      (l10n.thirtyDaysLabel, earnings.thirtyDays),
                    ])
                      ListTile(
                        title: Text(label),
                        trailing: Text(store.formatPrice(amount)),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _NumberForm extends StatefulWidget {
  const _NumberForm(this.product);
  final Product product;
  @override
  State<_NumberForm> createState() => _NumberFormState();
}

class _NumberFormState extends State<_NumberForm> {
  late final _value = TextEditingController(
    text: '${widget.product.stockCount}',
  );
  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final number = int.tryParse(_value.text.trim());
    return AlertDialog(
      title: Text(l10n.editStock),
      content: TextField(
        controller: _value,
        onChanged: (_) => setState(() {}),
        keyboardType: TextInputType.number,
        decoration: InputDecoration(labelText: l10n.stockField),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancelButton),
        ),
        FilledButton(
          onPressed:
              number != null && SpokenAmountGuardrail.isValidQuantity(number)
              ? () => Navigator.pop(context, number)
              : null,
          child: Text(l10n.saveButton),
        ),
      ],
    );
  }
}
