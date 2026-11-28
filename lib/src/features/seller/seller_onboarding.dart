import 'dart:async';

import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/contracts/contracts.dart';
import '../../core/localization/language_capabilities.dart';
import '../../core/market_store.dart';
import '../../core/widgets/voice_sheet.dart';

Future<void> showSellerOnboarding(
  BuildContext context,
  MarketStore store, {
  bool speakPrompts = false,
}) => showDialog<void>(
  context: context,
  builder: (_) => _SellerOnboarding(store, speakPrompts: speakPrompts),
);

class _SellerOnboarding extends StatefulWidget {
  const _SellerOnboarding(this.store, {required this.speakPrompts});
  final MarketStore store;
  final bool speakPrompts;
  @override
  State<_SellerOnboarding> createState() => _SellerOnboardingState();
}

class _SellerOnboardingState extends State<_SellerOnboarding> {
  late final _fields = [
    TextEditingController(text: widget.store.activeShop?.shopName),
    TextEditingController(text: widget.store.activeShop?.artisanName),
    TextEditingController(text: widget.store.activeShop?.city),
  ];
  late Category _category =
      widget.store.activeShop?.categories.firstOrNull ?? Category.pottery;
  int _step = 0;
  bool _busy = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (widget.speakPrompts) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_announce());
      });
    }
  }

  List<String> _prompts(AppLocalizations l10n) => [
    l10n.shopNameField,
    l10n.artisanNameField,
    l10n.sellerCity,
    l10n.categoryField,
  ];

  Future<void> _announce() async {
    final store = widget.store;
    if (!widget.speakPrompts ||
        (store.languageCode != 'en' && store.languageCode != 'hi')) {
      return;
    }
    final step = _step;
    final prompt = _prompts(AppLocalizations.of(context)!)[step];
    try {
      await store.ttsService.stop();
      if (mounted && step == _step) {
        await store.ttsService.speak(prompt, languageCode: store.languageCode);
      }
    } catch (_) {
      // The text prompt remains available.
    }
  }

  @override
  void dispose() {
    if (widget.speakPrompts) {
      unawaited(widget.store.ttsService.stop().catchError((Object _) {}));
    }
    for (final field in _fields) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _next() async {
    if (_step < _fields.length) {
      setState(() => _step++);
      unawaited(_announce());
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.store.submitVerification(
        shopName: _fields[0].text.trim(),
        artisanName: _fields[1].text.trim(),
        city: _fields[2].text.trim(),
        craft: _category,
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          _failed = true;
          _busy = false;
        });
      }
    }
  }

  Future<void> _speak(String prompt) async {
    final step = _step;
    await widget.store.ttsService.stop().catchError((Object _) {});
    if (!mounted || step != _step) return;
    final value = await openVoiceSheet(
      context,
      speechService: widget.store.speechCapture,
      languageCode: widget.store.languageCode,
      hint: prompt,
      usesProviderCheck: !widget.store.isDemo,
    );
    if (!mounted || value == null || _step != step) return;
    if (step < _fields.length) {
      setState(
        () => _fields[step].text = value.characters.take(120).toString(),
      );
    } else {
      final text = value.toLowerCase();
      final category = Category.values
          .where(
            (item) =>
                text.contains(item.en.toLowerCase()) ||
                text.contains(item.hi) ||
                switch (item) {
                  Category.pottery =>
                    text.contains('मिट्टी') || text.contains('mitti'),
                  Category.textiles =>
                    text.contains('कपड़े') || text.contains('kapda'),
                  Category.decor =>
                    text.contains('सजावट') || text.contains('decor'),
                },
          )
          .firstOrNull;
      if (category != null) {
        setState(() => _category = category);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final labels = _prompts(l10n);
    final writing = _step < _fields.length;
    return AlertDialog(
      title: Text(l10n.sellerVerification),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.simulatedVerification),
            const SizedBox(height: 12),
            if (writing)
              TextField(
                key: ValueKey(_step),
                controller: _fields[_step],
                maxLength: 120,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: labels[_step],
                  suffixIcon:
                      LanguageCapabilities.supportsVoiceCapture(
                        widget.store.languageCode,
                      )
                      ? IconButton(
                          icon: const Icon(Icons.mic_none),
                          tooltip: l10n.useMicrophoneButton,
                          onPressed: () => _speak(labels[_step]),
                        )
                      : null,
                ),
              )
            else ...[
              DropdownButtonFormField<Category>(
                key: ValueKey(_category),
                initialValue: _category,
                decoration: InputDecoration(labelText: l10n.categoryField),
                items: [
                  for (final craft in Category.values)
                    DropdownMenuItem(
                      value: craft,
                      child: Text(switch (craft) {
                        Category.pottery => l10n.categoryPottery,
                        Category.textiles => l10n.categoryTextiles,
                        Category.decor => l10n.categoryDecor,
                      }),
                    ),
                ],
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _category = value!),
              ),
              if (LanguageCapabilities.supportsVoiceCapture(
                widget.store.languageCode,
              ))
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _speak(l10n.categoryField),
                  icon: const Icon(Icons.mic_none),
                  label: Text(l10n.useMicrophoneButton),
                ),
              const SizedBox(height: 12),
              Text(l10n.sampleIdPlaceholder),
            ],
            if (_failed) Text(l10n.sellerSaveError),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy
              ? null
              : () {
                  if (_step == 0) {
                    Navigator.pop(context);
                  } else {
                    setState(() => _step--);
                    unawaited(_announce());
                  }
                },
          child: Text(
            _step == 0
                ? l10n.cancelButton
                : MaterialLocalizations.of(context).backButtonTooltip,
          ),
        ),
        FilledButton(
          onPressed: _busy || writing && _fields[_step].text.trim().isEmpty
              ? null
              : _next,
          child: Text(writing ? l10n.continueButton : l10n.submitVerification),
        ),
      ],
    );
  }
}
