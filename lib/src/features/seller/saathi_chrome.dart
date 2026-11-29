import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/contracts/contracts.dart';
import '../../core/theme/design.dart';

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

/// Inline, non-blocking 3-step guided tour for first-time sellers.
class SaathiTourCard extends StatefulWidget {
  const SaathiTourCard({super.key, required this.onComplete, this.onSpeakStep});

  final VoidCallback onComplete;
  final void Function(String text)? onSpeakStep;

  @override
  State<SaathiTourCard> createState() => _SaathiTourCardState();
}

class _SaathiTourCardState extends State<SaathiTourCard> {
  int _step = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final steps = [
      l10n.saathiTourStep1,
      l10n.saathiTourStep2,
      l10n.saathiTourStep3,
    ];
    final currentText = steps[_step];
    return Card(
      color: sand,
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.graphic_eq_rounded, color: rustDark),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${l10n.saathiTourTitle} (${_step + 1}/3)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton(
                  onPressed: widget.onComplete,
                  child: Text(l10n.skipTourButton),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(currentText),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              alignment: WrapAlignment.end,
              children: [
                if (widget.onSpeakStep != null)
                  IconButton(
                    tooltip: l10n.saathiLabel,
                    onPressed: () => widget.onSpeakStep!(currentText),
                    icon: const Icon(Icons.volume_up_outlined),
                  ),
                FilledButton(
                  onPressed: () {
                    if (_step < steps.length - 1) {
                      setState(() => _step++);
                    } else {
                      widget.onComplete();
                    }
                  },
                  child: Text(
                    _step < steps.length - 1
                        ? l10n.nextStepButton
                        : l10n.doneButton,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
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
