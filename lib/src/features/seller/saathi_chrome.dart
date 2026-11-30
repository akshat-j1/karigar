import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/contracts/contracts.dart';
import '../../core/localization/localized_labels.dart';
import '../../core/theme/design.dart';
import 'seller_voice_confirmation.dart';

/// Plain-language verification summary for a seller shop.
String verificationExplanation(AppLocalizations l10n, SellerShop? shop) {
  if (shop == null) return l10n.verificationNotSubmittedDetail;
  return switch (shop.approvalStatus) {
    SellerApprovalStatus.approved => l10n.verificationApprovedDetail,
    SellerApprovalStatus.rejected =>
      shop.reviewOutcomeReason == null || shop.reviewOutcomeReason!.isEmpty
          ? l10n.verificationRejectedDetail
          : '${l10n.verificationRejectedDetail}\n${shop.reviewOutcomeReason}',
    SellerApprovalStatus.suspended =>
      shop.reviewOutcomeReason == null || shop.reviewOutcomeReason!.isEmpty
          ? l10n.verificationSuspendedDetail
          : '${l10n.verificationSuspendedDetail}\n${shop.reviewOutcomeReason}',
    SellerApprovalStatus.pending =>
      shop.verificationSubmittedAt == null
          ? l10n.verificationNotSubmittedDetail
          : l10n.verificationPendingDetail,
  };
}

String _saathiStateLabel(AppLocalizations l10n, VoiceSessionState state) =>
    switch (state) {
      VoiceSessionState.listening => l10n.saathiStateListening,
      VoiceSessionState.transcribing ||
      VoiceSessionState.interpreting ||
      VoiceSessionState.processing ||
      VoiceSessionState.executing => l10n.saathiStateThinking,
      VoiceSessionState.speaking => l10n.saathiStateSpeaking,
      _ => l10n.saathiStateIdle,
    };

IconData _saathiStateIcon(VoiceSessionState state) => switch (state) {
  VoiceSessionState.listening => Icons.mic_rounded,
  VoiceSessionState.transcribing ||
  VoiceSessionState.interpreting ||
  VoiceSessionState.processing ||
  VoiceSessionState.executing => Icons.hourglass_top_rounded,
  VoiceSessionState.speaking => Icons.volume_up_rounded,
  _ => Icons.graphic_eq_rounded,
};

/// Callback signature used by secondary seller pages delegating voice turns to [SellerHomeState].
typedef SellerSaathiRunner = Future<void> Function({
  String? prefilledCommand,
  SellerScreenContext? screenContext,
  ValueChanged<VoiceSessionState>? onStateChanged,
  Future<bool> Function(SellerNavigationTarget target)? onLocalNavigate,
});

/// Compact state badge showing live Saathi activity (`Ready` / `Listening` / `Thinking` / `Speaking`).
class SaathiStateBadge extends StatelessWidget {
  const SaathiStateBadge({super.key, required this.state});

  final VoiceSessionState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Chip(
      avatar: Icon(_saathiStateIcon(state), size: 16),
      label: Text('${l10n.saathiLabel} · ${_saathiStateLabel(l10n, state)}'),
    );
  }
}

/// Horizontal context-aware suggestion chips for the active seller screen.
class SaathiSuggestionChips extends StatelessWidget {
  const SaathiSuggestionChips({
    super.key,
    required this.screen,
    required this.languageCode,
    required this.onSelect,
    this.hasShop = true,
    this.hasProducts = true,
  });

  final SellerScreenContext screen;
  final String languageCode;
  final void Function(SellerPromptChip chip) onSelect;
  final bool hasShop;
  final bool hasProducts;

  @override
  Widget build(BuildContext context) {
    final chips = SellerDestinationRegistry.suggestionsFor(
      screen,
      hasShop: hasShop,
      hasProducts: hasProducts,
    );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < chips.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            ActionChip(
              avatar: const Icon(Icons.auto_awesome_outlined, size: 16),
              label: Text(chips[i].label(languageCode)),
              onPressed: () => onSelect(chips[i]),
            ),
          ],
        ],
      ),
    );
  }
}

/// Persistent Saathi bar with >= 48dp button, state badge, and context chips
/// shown across secondary seller screens.
class SaathiPersistentDock extends StatelessWidget {
  const SaathiPersistentDock({
    super.key,
    required this.screen,
    required this.languageCode,
    required this.sessionState,
    required this.onOpenSaathi,
    required this.onSelectChip,
    this.hasShop = true,
    this.hasProducts = true,
  });

  final SellerScreenContext screen;
  final String languageCode;
  final VoiceSessionState sessionState;
  final VoidCallback onOpenSaathi;
  final void Function(SellerPromptChip chip) onSelectChip;
  final bool hasShop;
  final bool hasProducts;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final stateLabel = _saathiStateLabel(l10n, sessionState);
    return Material(
      color: paper,
      elevation: 4,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SaathiSuggestionChips(
                screen: screen,
                languageCode: languageCode,
                onSelect: onSelectChip,
                hasShop: hasShop,
                hasProducts: hasProducts,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: FilledButton.icon(
                        onPressed: onOpenSaathi,
                        icon: Icon(_saathiStateIcon(sessionState)),
                        label: Text('${l10n.saathiLabel} · $stateLabel'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Contextual one-time step tip shown only for the active incomplete step.
class SaathiContextualTip {
  const SaathiContextualTip({
    required this.id,
    required this.title,
    required this.body,
    required this.explanation,
    required this.example,
  });

  final String id;
  final String title;
  final String body;
  final String explanation;
  final String example;
}

/// Resolves the single contextual tip relevant to the seller's current step.
/// Completed steps (such as `create_shop` once a shop exists, or `add_product`
/// once products exist) are skipped automatically.
SaathiContextualTip resolveContextualTip(
  AppLocalizations l10n, {
  required SellerScreenContext screen,
  required bool hasShop,
  required bool hasProducts,
}) {
  if (!hasShop) {
    return SaathiContextualTip(
      id: 'create_shop',
      title: l10n.tipCreateShopTitle,
      body: l10n.tipCreateShopBody,
      explanation: l10n.tipCreateShopExplain,
      example: l10n.tipCreateShopExample,
    );
  }
  if (!hasProducts) {
    return SaathiContextualTip(
      id: 'add_product',
      title: l10n.tipAddProductTitle,
      body: l10n.tipAddProductBody,
      explanation: l10n.tipAddProductExplain,
      example: l10n.tipAddProductExample,
    );
  }
  return switch (screen) {
    SellerScreenContext.orders => SaathiContextualTip(
      id: 'manage_orders',
      title: l10n.tipOrdersTitle,
      body: l10n.tipOrdersBody,
      explanation: l10n.tipOrdersExplain,
      example: l10n.tipOrdersExample,
    ),
    SellerScreenContext.shop => SaathiContextualTip(
      id: 'manage_shop',
      title: l10n.tipShopTitle,
      body: l10n.tipShopBody,
      explanation: l10n.tipShopExplain,
      example: l10n.tipShopExample,
    ),
    _ => SaathiContextualTip(
      id: 'voice_commands',
      title: l10n.tipVoiceTitle,
      body: l10n.tipVoiceBody,
      explanation: l10n.tipVoiceExplain,
      example: l10n.tipVoiceExample,
    ),
  };
}

/// Opens a focused explanation sheet for [tip] only (never a repeating global tour).
Future<void> showSaathiTipExplainSheet(
  BuildContext context,
  SaathiContextualTip tip, {
  VoidCallback? onGotIt,
}) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (sheetContext) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            tip.title,
            style: Theme.of(sheetContext).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(tip.explanation),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: sand,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              tip.example,
              style: Theme.of(sheetContext).textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () {
              onGotIt?.call();
              Navigator.pop(sheetContext);
            },
            child: Text(AppLocalizations.of(sheetContext)!.tipGotItButton),
          ),
        ],
      ),
    ),
  ),
);

/// Inline one-time contextual tip with Got it and Explain actions.
class SaathiContextualTipCard extends StatelessWidget {
  const SaathiContextualTipCard({
    super.key,
    required this.tip,
    required this.onGotIt,
    required this.onExplain,
  });

  final SaathiContextualTip tip;
  final VoidCallback onGotIt;
  final VoidCallback onExplain;

  @override
  Widget build(BuildContext context) => Card(
    color: sand,
    margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.lightbulb_outline_rounded, color: rustDark),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tip.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(tip.body),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            alignment: WrapAlignment.end,
            children: [
              OutlinedButton(
                onPressed: onExplain,
                child: Text(AppLocalizations.of(context)!.tipExplainButton),
              ),
              FilledButton(
                onPressed: onGotIt,
                child: Text(AppLocalizations.of(context)!.tipGotItButton),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// "I'm lost" / contextual help sheet listing screen capabilities and
/// tappable actions so sellers never hit a dead end.
Future<void> showSaathiHelpSheet(
  BuildContext context, {
  required String languageCode,
  required SellerScreenContext screenContext,
  required bool isUnknownCommand,
  required bool hasShop,
  required bool hasProducts,
  required void Function(SellerPromptChip chip) onSelectChip,
  required VoidCallback onGoBack,
}) {
  final l10n = AppLocalizations.of(context)!;
  final chips = SellerDestinationRegistry.suggestionsFor(
    screenContext,
    hasShop: hasShop,
    hasProducts: hasProducts,
  );
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.saathiHelpTitle,
                style: Theme.of(sheetContext).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              if (isUnknownCommand) ...[
                Text(l10n.saathiUnknownWithOptions),
                const SizedBox(height: 10),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final chip in chips)
                    ActionChip(
                      avatar: const Icon(Icons.arrow_forward_rounded, size: 16),
                      label: Text(chip.label(languageCode)),
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        onSelectChip(chip);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  onGoBack();
                },
                icon: const Icon(Icons.arrow_back_rounded),
                label: Text(l10n.saathiGoBackLabel),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Interactive step checklist and localized summary card rendered for
/// multi-turn Saathi tasks (shared across VoiceSheet and SellerHome).
class SaathiStepChecklist extends StatelessWidget {
  const SaathiStepChecklist({
    super.key,
    required this.steps,
    required this.formatPrice,
    this.replyText,
    this.liveTranscript,
    this.summaryText,
    this.onTapStep,
    this.canConfirm = false,
    this.onConfirm,
    this.onChange,
  });

  final List<VoiceTaskStep> steps;
  final String Function(int amountInr) formatPrice;
  final String? replyText;
  final String? liveTranscript;
  final String? summaryText;
  final void Function(String fieldKey)? onTapStep;
  final bool canConfirm;
  final VoidCallback? onConfirm;
  final VoidCallback? onChange;

  String _formatStepValue(AppLocalizations l10n, String key, Object value) {
    if (key == 'category') {
      final cat = Category.values.asNameMap()['$value'];
      if (cat != null) return categoryLabel(l10n, cat);
    }
    if ((key == 'price' || key == 'amount') && value is int) {
      return formatPrice(value);
    }
    if (key == 'city' && value == 'Jaipur') {
      return l10n.demoJaipur;
    }
    return '$value';
  }

  String _fieldLabel(AppLocalizations l10n, String key) => switch (key) {
    'city' => l10n.sellerCity,
    _ => voiceFieldLabel(l10n, key),
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Card(
      color: paper,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (liveTranscript != null &&
                liveTranscript!.trim().isNotEmpty) ...[
              Text(
                '“${liveTranscript!.trim()}”',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontStyle: FontStyle.italic,
                  color: muted,
                ),
              ),
              const SizedBox(height: 4),
            ],
            if (replyText != null && replyText!.trim().isNotEmpty) ...[
              Text(replyText!, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 6),
            ],
            for (final step in steps)
              InkWell(
                onTap: onTapStep == null ? null : () => onTapStep!(step.key),
                borderRadius: BorderRadius.circular(8),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  margin: const EdgeInsets.symmetric(vertical: 2),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: step.status == VoiceStepStatus.corrected
                        ? sand
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        step.status == VoiceStepStatus.missing
                            ? Icons.radio_button_unchecked
                            : Icons.check_circle_outline,
                        size: 16,
                        color: step.status == VoiceStepStatus.corrected
                            ? theme.colorScheme.primary
                            : null,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          [
                            _fieldLabel(l10n, step.key),
                            if (step.value case final val?
                                when '$val'.trim().isNotEmpty)
                              _formatStepValue(l10n, step.key, val),
                          ].join(' · '),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (steps.isNotEmpty && onTapStep != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  l10n.saathiTapStepHint,
                  style: theme.textTheme.labelSmall?.copyWith(color: muted),
                ),
              ),
            if (summaryText != null && summaryText!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: sand,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.saathiSummaryHeading,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(summaryText!),
                  ],
                ),
              ),
            ],
            if (canConfirm && (onConfirm != null || onChange != null)) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  if (onChange != null)
                    OutlinedButton(
                      onPressed: onChange,
                      child: Text(l10n.voiceChangeButton),
                    ),
                  if (onConfirm != null)
                    FilledButton(
                      onPressed: onConfirm,
                      child: Text(l10n.voiceConfirm),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
