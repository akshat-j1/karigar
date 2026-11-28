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
  late Future<(SellerEarnings, List<KhataEntry>)> _data;
  bool _busy = false;
  late final _ownerId = widget.store.currentUser?.id;
  late final _shopId = widget.store.activeShop?.id;

  bool get _sameShop =>
      widget.store.currentUser?.id == _ownerId &&
      _shopId != null &&
      widget.store.activeShop?.id == _shopId;

  @override
  void initState() {
    super.initState();
    if (_sameShop) _load();
  }

  void _load() {
    _data = Future.sync(
      () => (widget.store.loadEarnings(), widget.store.loadKhata()).wait,
    );
  }

  Future<void> _change(Future<void> Function() action) async {
    if (_busy || !_sameShop) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() => _busy = true);
    try {
      await action();
      if (mounted && _sameShop) setState(_load);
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

  Future<void> _addEntry() async {
    final entry = await showDialog<(String, int, KhataDirection, String)?>(
      context: context,
      builder: (_) => const _KhataForm(),
    );
    if (!mounted || entry == null) return;
    final (name, amount, direction, note) = entry;
    await _change(
      () => widget.store.addKhata(
        name,
        amount,
        direction,
        note.isEmpty ? null : note,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final store = widget.store;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => !_sameShop
          ? Scaffold(appBar: AppBar(title: Text(l10n.openSellerTools)))
          : Scaffold(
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
                      subtitle: Text(
                        '${l10n.stockField} · ${product.stockCount}',
                      ),
                      trailing: IconButton(
                        tooltip: l10n.editStock,
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: _busy ? null : () => _editStock(product),
                      ),
                    ),
                  const SizedBox(height: 12),
                  FutureBuilder<(SellerEarnings, List<KhataEntry>)>(
                    future: _data,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const LinearProgressIndicator();
                      }
                      if (snapshot.hasError) return Text(l10n.toolsError);
                      final (earnings, entries) = snapshot.requireData;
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
                          const SizedBox(height: 12),
                          Text(
                            l10n.khataTitle,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          Text(l10n.khataDisclaimer),
                          OutlinedButton(
                            onPressed: _busy ? null : _addEntry,
                            child: Text(l10n.khataAdd),
                          ),
                          if (entries.isEmpty) Text(l10n.khataEmpty),
                          for (final entry in entries)
                            Card(
                              child: ListTile(
                                title: Text(
                                  '${entry.customerName} · ${store.formatPrice(entry.amount)}',
                                ),
                                subtitle: Text(
                                  [
                                    entry.direction == KhataDirection.paid
                                        ? l10n.khataPaid
                                        : l10n.khataOwed,
                                    store.formatOrderDate(entry.createdAt),
                                    ?entry.note,
                                  ].join(' · '),
                                ),
                                trailing: entry.direction == KhataDirection.paid
                                    ? null
                                    : IconButton(
                                        tooltip: l10n.khataMarkPaid,
                                        icon: const Icon(
                                          Icons.check_circle_outline,
                                        ),
                                        onPressed: _busy
                                            ? null
                                            : () => _change(
                                                () =>
                                                    store.markKhataPaid(entry),
                                              ),
                                      ),
                              ),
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

class _KhataForm extends StatefulWidget {
  const _KhataForm();
  @override
  State<_KhataForm> createState() => _KhataFormState();
}

class _KhataFormState extends State<_KhataForm> {
  final _name = TextEditingController();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  KhataDirection _direction = KhataDirection.theyOwe;
  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final amount = int.tryParse(_amount.text.trim());
    return AlertDialog(
      title: Text(l10n.khataAdd),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.khataDisclaimer),
            TextField(
              controller: _name,
              maxLength: 120,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(labelText: l10n.khataCustomer),
            ),
            TextField(
              controller: _amount,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(labelText: l10n.khataAmount),
            ),
            TextField(
              controller: _note,
              maxLength: 300,
              decoration: InputDecoration(labelText: l10n.khataNote),
            ),
            DropdownButtonFormField<KhataDirection>(
              initialValue: _direction,
              items: [
                DropdownMenuItem(
                  value: KhataDirection.theyOwe,
                  child: Text(l10n.khataOwed),
                ),
                DropdownMenuItem(
                  value: KhataDirection.paid,
                  child: Text(l10n.khataPaid),
                ),
              ],
              onChanged: (value) => setState(() => _direction = value!),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancelButton),
        ),
        FilledButton(
          onPressed:
              _name.text.trim().isNotEmpty &&
                  amount != null &&
                  SpokenAmountGuardrail.isValidPriceInr(amount)
              ? () => Navigator.pop(context, (
                  _name.text.trim(),
                  amount,
                  _direction,
                  _note.text.trim(),
                ))
              : null,
          child: Text(l10n.saveButton),
        ),
      ],
    );
  }
}
