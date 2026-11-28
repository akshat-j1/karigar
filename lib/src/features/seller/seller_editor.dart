import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/contracts/contracts.dart';
import '../../core/market_store.dart';

Future<void> showSellerEditor(
  BuildContext context,
  MarketStore store, {
  required bool shop,
}) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (context) => _SellerEditor(store: store, shop: shop),
);

class _SellerEditor extends StatefulWidget {
  const _SellerEditor({required this.store, required this.shop});

  final MarketStore store;
  final bool shop;

  @override
  State<_SellerEditor> createState() => _SellerEditorState();
}

class _SellerEditorState extends State<_SellerEditor> {
  final _form = GlobalKey<FormState>();
  final _first = TextEditingController();
  final _second = TextEditingController();
  final _price = TextEditingController();
  final _stock = TextEditingController();
  final _description = TextEditingController();
  Category _category = Category.pottery;
  bool _busy = false;
  bool _failed = false;

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    _price.dispose();
    _stock.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      if (widget.shop) {
        await widget.store.createShop(_first.text.trim(), _second.text.trim());
      } else {
        final description = _description.text.trim();
        await widget.store.createProduct(
          titleEn: _first.text.trim(),
          titleHi: _second.text.trim(),
          category: _category,
          price: int.parse(_price.text.trim()),
          stock: int.parse(_stock.text.trim()),
          description: description.isEmpty ? null : description,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final maxLength = widget.shop ? 120 : 160;
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: Text(widget.shop ? l10n.createShop : l10n.createProduct),
        content: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _field(
                  widget.shop ? l10n.shopNameField : l10n.productTitleEnField,
                  _first,
                  l10n,
                  maxLength: maxLength,
                ),
                _field(
                  widget.shop
                      ? l10n.artisanNameField
                      : l10n.productTitleHiField,
                  _second,
                  l10n,
                  maxLength: maxLength,
                ),
                if (!widget.shop) ...[
                  DropdownButtonFormField<Category>(
                    initialValue: _category,
                    decoration: InputDecoration(labelText: l10n.categoryField),
                    items: [
                      for (final category in Category.values)
                        DropdownMenuItem(
                          value: category,
                          child: Text(switch (category) {
                            Category.pottery => l10n.categoryPottery,
                            Category.textiles => l10n.categoryTextiles,
                            Category.decor => l10n.categoryDecor,
                          }),
                        ),
                    ],
                    onChanged: _busy ? null : (value) => _category = value!,
                  ),
                  _field(l10n.priceField, _price, l10n, min: 1),
                  _field(l10n.stockField, _stock, l10n, min: 0),
                  TextFormField(
                    controller: _description,
                    enabled: !_busy,
                    maxLength: 300,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: l10n.voiceDescription,
                    ),
                  ),
                ],
                if (_failed) Text(l10n.sellerSaveError),
                if (_busy) const LinearProgressIndicator(),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
            child: Text(l10n.cancelButton),
          ),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: Text(l10n.saveButton),
          ),
        ],
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller,
    AppLocalizations l10n, {
    int? maxLength,
    int? min,
  }) => TextFormField(
    controller: controller,
    enabled: !_busy,
    maxLength: maxLength,
    keyboardType: min == null ? TextInputType.text : TextInputType.number,
    decoration: InputDecoration(labelText: label),
    validator: (raw) {
      final value = raw?.trim() ?? '';
      if (value.isEmpty) return l10n.fieldRequired;
      if (min == null) return null;
      final number = int.tryParse(value);
      return number == null || number < min || number > 2147483647
          ? l10n.invalidNumber
          : null;
    },
  );
}
