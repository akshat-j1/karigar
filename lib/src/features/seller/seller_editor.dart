import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/contracts/contracts.dart';
import '../../core/market_store.dart';

Future<void> showSellerEditor(
  BuildContext context,
  MarketStore store, {
  required bool shop,
  Product? existingProduct,
  bool focusPrice = false,
}) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (context) => _SellerEditor(
    store: store,
    shop: shop,
    existingProduct: existingProduct,
    focusPrice: focusPrice,
  ),
);

Future<void> showSellerShopEditor(BuildContext context, MarketStore store) =>
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _ShopSettingsDialog(store: store),
    );

class _SellerEditor extends StatefulWidget {
  const _SellerEditor({
    required this.store,
    required this.shop,
    this.existingProduct,
    this.focusPrice = false,
  });

  final MarketStore store;
  final bool shop;
  final Product? existingProduct;
  final bool focusPrice;

  @override
  State<_SellerEditor> createState() => _SellerEditorState();
}

class _SellerEditorState extends State<_SellerEditor> {
  final _form = GlobalKey<FormState>();
  late final _first = TextEditingController(
    text: widget.existingProduct?.en ?? '',
  );
  late final _second = TextEditingController(
    text: widget.existingProduct?.hi ?? '',
  );
  late final _price = TextEditingController(
    text: widget.existingProduct != null
        ? '${widget.existingProduct!.price}'
        : '',
  );
  late final _stock = TextEditingController(
    text: widget.existingProduct != null
        ? '${widget.existingProduct!.stockCount}'
        : '',
  );
  late final _description = TextEditingController(
    text: widget.existingProduct?.descriptionEn ?? '',
  );
  late Category _category =
      widget.existingProduct?.category ?? Category.pottery;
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
      } else if (widget.existingProduct case final existing?) {
        final description = _description.text.trim();
        await widget.store.updateProduct(
          existing,
          titleEn: _first.text.trim(),
          titleHi: _second.text.trim(),
          category: _category,
          price: int.parse(_price.text.trim()),
          stock: int.parse(_stock.text.trim()),
          description: description.isEmpty ? null : description,
        );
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

  Future<void> _deleteDraft(Product existing) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteDraftConfirmTitle),
        content: Text(l10n.deleteDraftConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancelButton),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.deleteDraftButton),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await widget.store.deleteDraftProduct(existing);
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
    final existing = widget.existingProduct;
    final maxLength = widget.shop ? 120 : 160;
    final canDeleteDraft =
        existing != null &&
        (existing.moderationStatus == ProductModerationStatus.draft ||
            existing.moderationStatus ==
                ProductModerationStatus.pendingReview ||
            existing.moderationStatus == ProductModerationStatus.rejected);
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: Text(
          widget.shop
              ? l10n.createShop
              : existing != null
              ? l10n.editProductTitle
              : l10n.createProduct,
        ),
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
                  _field(
                    l10n.priceField,
                    _price,
                    l10n,
                    min: 1,
                    autofocus: widget.focusPrice,
                  ),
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
          if (canDeleteDraft)
            TextButton(
              onPressed: _busy ? null : () => _deleteDraft(existing),
              child: Text(l10n.deleteDraftButton),
            ),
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
    bool autofocus = false,
  }) => TextFormField(
    controller: controller,
    enabled: !_busy,
    autofocus: autofocus,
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

class _ShopSettingsDialog extends StatefulWidget {
  const _ShopSettingsDialog({required this.store});

  final MarketStore store;

  @override
  State<_ShopSettingsDialog> createState() => _ShopSettingsDialogState();
}

class _ShopSettingsDialogState extends State<_ShopSettingsDialog> {
  final _form = GlobalKey<FormState>();
  late final _shop = widget.store.activeShop!;
  late final _shopName = TextEditingController(text: _shop.shopName);
  late final _artisanName = TextEditingController(text: _shop.artisanName);
  late final _city = TextEditingController(text: _shop.city ?? '');
  late final _state = TextEditingController(text: _shop.state ?? '');
  late final _descEn = TextEditingController(text: _shop.descriptionEn ?? '');
  late final _descHi = TextEditingController(text: _shop.descriptionHi ?? '');
  bool _busy = false;
  bool _failed = false;

  bool get _locked =>
      _shop.approvalStatus == SellerApprovalStatus.approved ||
      (_shop.approvalStatus == SellerApprovalStatus.pending &&
          _shop.verificationSubmittedAt != null);

  @override
  void dispose() {
    _shopName.dispose();
    _artisanName.dispose();
    _city.dispose();
    _state.dispose();
    _descEn.dispose();
    _descHi.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await widget.store.updateShopDetails(
        shopName: _shopName.text,
        artisanName: _artisanName.text,
        city: _city.text,
        state: _state.text,
        descriptionEn: _descEn.text,
        descriptionHi: _descHi.text,
      );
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
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: Text(l10n.editShopTitle),
        content: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_locked) ...[
                  Text(l10n.verificationLockedNote),
                  const SizedBox(height: 8),
                ],
                TextFormField(
                  controller: _shopName,
                  enabled: !_busy && !_locked,
                  maxLength: 120,
                  decoration: InputDecoration(labelText: l10n.shopNameField),
                  validator: (value) => (value?.trim().isEmpty ?? true)
                      ? l10n.fieldRequired
                      : null,
                ),
                TextFormField(
                  controller: _artisanName,
                  enabled: !_busy && !_locked,
                  maxLength: 120,
                  decoration: InputDecoration(labelText: l10n.artisanNameField),
                  validator: (value) => (value?.trim().isEmpty ?? true)
                      ? l10n.fieldRequired
                      : null,
                ),
                TextFormField(
                  controller: _city,
                  enabled: !_busy && !_locked,
                  maxLength: 120,
                  decoration: InputDecoration(labelText: l10n.sellerCity),
                ),
                TextFormField(
                  controller: _state,
                  enabled: !_busy,
                  maxLength: 120,
                  decoration: InputDecoration(labelText: l10n.shopStateField),
                ),
                TextFormField(
                  controller: _descEn,
                  enabled: !_busy,
                  maxLength: 300,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: l10n.shopDescriptionEnField,
                  ),
                ),
                TextFormField(
                  controller: _descHi,
                  enabled: !_busy,
                  maxLength: 300,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: l10n.shopDescriptionHiField,
                  ),
                ),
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
}
