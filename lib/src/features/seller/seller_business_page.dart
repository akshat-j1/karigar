import 'dart:async';

import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/contracts/contracts.dart';
import '../../core/contracts/seller_tools.dart';
import '../../core/market_store.dart';
import '../../core/widgets/voice_sheet.dart';
import 'saathi_chrome.dart';

class SellerBusinessPage extends StatefulWidget {
  const SellerBusinessPage({
    super.key,
    required this.store,
    this.initialSection,
    this.highlightCustomer,
    this.onAskSaathi,
  });

  final MarketStore store;
  final SellerToolsSection? initialSection;
  final String? highlightCustomer;
  final SellerSaathiRunner? onAskSaathi;

  @override
  State<SellerBusinessPage> createState() => _SellerBusinessPageState();
}

class _SellerBusinessPageState extends State<SellerBusinessPage> {
  late Future<(SellerEarnings, List<KhataEntry>)> _data;
  bool _busy = false;
  VoiceSessionState _saathiState = VoiceSessionState.idle;
  late String? _customerFilter = widget.highlightCustomer;
  late final _ownerId = widget.store.currentUser?.id;
  late final _shopId = widget.store.activeShop?.id;
  final _inventoryKey = GlobalKey();
  final _earningsKey = GlobalKey();
  final _khataKey = GlobalKey();

  bool get _sameShop =>
      widget.store.currentUser?.id == _ownerId &&
      _shopId != null &&
      widget.store.activeShop?.id == _shopId;

  @override
  void initState() {
    super.initState();
    if (_sameShop) _load();
    if (widget.initialSection != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final targetKey = switch (widget.initialSection!) {
          SellerToolsSection.inventory => _inventoryKey,
          SellerToolsSection.earnings => _earningsKey,
          SellerToolsSection.khata => _khataKey,
        };
        final ctx = targetKey.currentContext;
        if (ctx != null) {
          unawaited(Scrollable.ensureVisible(ctx));
        }
      });
    }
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

  Future<bool> _handleToolsNavigation(SellerNavigationTarget target) async {
    switch (target.destination) {
      case SellerDestination.stock:
        _scrollToSection(SellerToolsSection.inventory);
        return true;
      case SellerDestination.earnings:
        _scrollToSection(SellerToolsSection.earnings);
        return true;
      case SellerDestination.khata:
        setState(() => _customerFilter = target.customerQuery);
        _scrollToSection(SellerToolsSection.khata);
        return true;
      case SellerDestination.back:
      case SellerDestination.close:
        if (mounted) await Navigator.of(context).maybePop();
        return true;
      case SellerDestination.home:
      case SellerDestination.orders:
      case SellerDestination.products:
      case SellerDestination.verification:
        if (mounted) await Navigator.of(context).maybePop();
        return false;
      default:
        return false;
    }
  }

  void _scrollToSection(SellerToolsSection section) {
    final key = switch (section) {
      SellerToolsSection.inventory => _inventoryKey,
      SellerToolsSection.earnings => _earningsKey,
      SellerToolsSection.khata => _khataKey,
    };
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = key.currentContext;
      if (ctx != null) unawaited(Scrollable.ensureVisible(ctx));
    });
  }

  Future<void> _handleSaathi([String? command]) async {
    if (widget.onAskSaathi != null) {
      await widget.onAskSaathi!(
        prefilledCommand: command,
        screenContext: SellerScreenContext.tools,
        onStateChanged: (state) {
          if (mounted) setState(() => _saathiState = state);
        },
        onLocalNavigate: _handleToolsNavigation,
      );
      if (mounted && _sameShop) setState(_load);
      return;
    }
    final l10n = AppLocalizations.of(context)!;
    setState(() => _saathiState = VoiceSessionState.listening);
    final result = command != null
        ? VoiceSheetResult(transcript: command, source: VoiceInputSource.typed)
        : await openVoiceInputSheet(
            context,
            speechService: widget.store.speechCapture,
            languageCode: widget.store.languageCode,
            hint: l10n.sellerVoicePromptHint,
            usesProviderCheck: !widget.store.isDemo,
          );
    if (!mounted) return;
    if (result == null) {
      setState(() => _saathiState = VoiceSessionState.idle);
      return;
    }
    setState(() => _saathiState = VoiceSessionState.interpreting);
    try {
      final response = await widget.store.askSellerStudio(
        result.transcript,
        source: result.source,
      );
      if (!mounted) return;
      final nav = response.navigationTarget;
      if (nav?.destination == SellerDestination.back ||
          nav?.destination == SellerDestination.close ||
          nav?.destination == SellerDestination.home) {
        Navigator.of(context).pop();
        return;
      }
      if (nav?.destination == SellerDestination.khata &&
          nav?.customerQuery != null) {
        setState(() => _customerFilter = nav!.customerQuery);
        return;
      }
      if (response.action == VoiceActionType.showHelp) {
        await showSaathiHelpSheet(
          context,
          languageCode: widget.store.languageCode,
          screenContext: SellerScreenContext.tools,
          isUnknownCommand: response.intentName != 'help',
          hasShop: widget.store.activeShop != null,
          hasProducts: widget.store.sellerProducts.isNotEmpty,
          onSelectChip: (chip) =>
              unawaited(_handleSaathi(chip.command(widget.store.languageCode))),
          onGoBack: () => Navigator.of(context).maybePop(),
        );
        return;
      }
      final msg = response.localizedMessage(widget.store.hindi);
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.studioAssistantTitle),
          content: Text(msg.isEmpty ? l10n.voiceToolNotFound : msg),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(l10n.doneButton),
            ),
          ],
        ),
      );
    } finally {
      if (mounted) setState(() => _saathiState = VoiceSessionState.idle);
    }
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
              bottomNavigationBar: SaathiPersistentDock(
                screen: SellerScreenContext.tools,
                languageCode: store.languageCode,
                sessionState: _saathiState,
                hasShop: store.activeShop != null,
                hasProducts: store.sellerProducts.isNotEmpty,
                onOpenSaathi: () => unawaited(_handleSaathi()),
                onSelectChip: (chip) {
                  if (chip.destination == SellerDestination.back ||
                      chip.destination == SellerDestination.home) {
                    Navigator.of(context).maybePop();
                    return;
                  }
                  unawaited(_handleSaathi(chip.command(store.languageCode)));
                },
              ),
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    l10n.inventoryTitle,
                    key: _inventoryKey,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  if (store.sellerProducts.isEmpty) ...[
                    const SizedBox(height: 6),
                    Text(l10n.inventoryEmptySaathi),
                    const SizedBox(height: 6),
                    OutlinedButton.icon(
                      onPressed: () => unawaited(
                        _handleSaathi(
                          store.hindi
                              ? 'नया उत्पाद जोड़ो'
                              : 'add a new product',
                        ),
                      ),
                      icon: const Icon(Icons.graphic_eq_rounded),
                      label: Text(l10n.askStudioTooltip),
                    ),
                  ],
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
                      final receivedTotal = entries
                          .where((e) => e.direction == KhataDirection.paid)
                          .fold<int>(0, (sum, e) => sum + e.amount);
                      final outstandingTotal = entries
                          .where((e) => e.direction == KhataDirection.theyOwe)
                          .fold<int>(0, (sum, e) => sum + e.amount);
                      final filter = _customerFilter?.trim().toLowerCase();
                      final visibleEntries = filter == null || filter.isEmpty
                          ? entries
                          : entries
                                .where(
                                  (e) => e.customerName.toLowerCase().contains(
                                    filter,
                                  ),
                                )
                                .toList();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            l10n.earningsTitle,
                            key: _earningsKey,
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
                            key: _khataKey,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          Text(l10n.khataDisclaimer),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              Chip(
                                label: Text(
                                  l10n.khataReceivedTotal(
                                    store.formatPrice(receivedTotal),
                                  ),
                                ),
                              ),
                              Chip(
                                label: Text(
                                  l10n.khataOutstandingTotal(
                                    store.formatPrice(outstandingTotal),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (_customerFilter != null &&
                              _customerFilter!.trim().isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  l10n.khataCustomerFilter(_customerFilter!),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      setState(() => _customerFilter = null),
                                  child: Text(l10n.clearFiltersButton),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 6),
                          OutlinedButton(
                            onPressed: _busy ? null : _addEntry,
                            child: Text(l10n.khataAdd),
                          ),
                          if (visibleEntries.isEmpty) Text(l10n.khataEmpty),
                          for (final entry in visibleEntries)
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
    final valid =
        _name.text.trim().isNotEmpty &&
        amount != null &&
        SpokenAmountGuardrail.isValidPriceInr(amount);
    return AlertDialog(
      title: Text(l10n.khataAdd),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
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
            TextField(
              controller: _note,
              maxLength: 300,
              decoration: InputDecoration(labelText: l10n.khataNote),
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
          onPressed: valid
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
