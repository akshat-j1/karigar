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

/// A contextual, step-scoped tip shown once per incomplete seller milestone.
class SaathiTip {
  const SaathiTip({
    required this.id,
    required this.title,
    required this.summary,
    required this.explanation,
    required this.example,
  });

  final String id;
  final Map<String, String> title;
  final Map<String, String> summary;
  final Map<String, String> explanation;
  final Map<String, String> example;

  String _pick(Map<String, String> values, String languageCode) =>
      values[languageCode] ?? values['en'] ?? values.values.first;

  String localizedTitle(String languageCode) => _pick(title, languageCode);
  String localizedSummary(String languageCode) => _pick(summary, languageCode);
  String localizedExplanation(String languageCode) =>
      _pick(explanation, languageCode);
  String localizedExample(String languageCode) => _pick(example, languageCode);
}

/// Resolves the single active contextual tip for the seller's current step.
abstract final class SaathiTipCatalog {
  static const createShop = SaathiTip(
    id: 'create_shop',
    title: {
      'en': 'Step 1 · Name your shop',
      'hi': 'चरण 1 · अपनी दुकान बनाएँ',
      'mr': 'पायरी 1 · तुमचे दुकान तयार करा',
    },
    summary: {
      'en': 'Start by telling Saathi your shop name and city.',
      'hi': 'शुरू करने के लिए साथी को अपनी दुकान का नाम और शहर बताएं।',
      'mr': 'सुरू करण्यासाठी साथीला तुमच्या दुकानाचे नाव आणि शहर सांगा.',
    },
    explanation: {
      'en': 'Hold or tap the mic and tell Saathi your shop name, city, and craft. Saathi fills the form step by step and asks before saving.',
      'hi': 'माइक दबाकर साथी को अपनी दुकान का नाम, शहर और काम बताएं। साथी एक-एक करके जानकारी भरेगा और सेव करने से पहले पूछेगा।',
      'mr': 'माइक दाबून साथीला दुकानाचे नाव, शहर आणि कला सांगा. साथी एक-एक तपशील भरेल आणि जतन करण्यापूर्वी विचारेल.',
    },
    example: {
      'en': "Say: 'Create my new shop Meera Pottery in Jaipur'",
      'hi': "बोलें: 'नमस्ते साथी, मेरी नई दुकान बनानी है'",
      'mr': "म्हणा: 'नमस्कार साथी, मला नवीन दुकान सुरू करायचे आहे'",
    },
  );

  static const addProduct = SaathiTip(
    id: 'add_product',
    title: {
      'en': 'Step 2 · Add your first craft',
      'hi': 'चरण 2 · अपना पहला सामान जोड़ें',
      'mr': 'पायरी 2 · तुमची पहिली वस्तू जोडा',
    },
    summary: {
      'en': 'Describe one handmade item by voice — price, stock, and category.',
      'hi': 'बोलकर अपना पहला सामान जोड़ें — नाम, कीमत, स्टॉक और कैटेगरी।',
      'mr': 'बोलून तुमची पहिली वस्तू जोडा — नाव, किंमत, स्टॉक आणि वर्ग.',
    },
    explanation: {
      'en': 'Tell Saathi the item name, price, quantity, and category in any mix of Hindi or English. You can fix any step mid-way before confirming.',
      'hi': 'सामान का नाम, कीमत, पीस और कैटेगरी हिंदी या हिंग्लिश में बोलें। आप पुष्टि करने से पहले बीच में कोई भी बात बदल सकते हैं।',
      'mr': 'वस्तूचे नाव, किंमत, नग आणि वर्ग बोला. तुम्ही पुष्टी करण्यापूर्वी कधीही दुरुस्ती करू शकता.',
    },
    example: {
      'en': "Say: 'Naya product add karo, kaali mitti ka kulhad'",
      'hi': "बोलें: 'एक नया प्रोडक्ट जोड़ो, हाथ से बना मिट्टी का कुल्हड़'",
      'mr': "म्हणा: 'नवीन वस्तू जोडा, हाताने बनवलेले मातीचे कुल्हड'",
    },
  );

  static const checkBusiness = SaathiTip(
    id: 'check_business',
    title: {
      'en': 'Step 3 · Ask about orders & prices',
      'hi': 'चरण 3 · ऑर्डर और कीमत पूछें',
      'mr': 'पायरी 3 · ऑर्डर आणि किंमत विचारा',
    },
    summary: {
      'en':
          'Ask Saathi for today’s orders, low stock, or price updates anytime.',
      'hi': 'आज के ऑर्डर, स्टॉक या कीमत बदलने के लिए कभी भी साथी से पूछें।',
      'mr': 'आजच्या ऑर्डर, स्टॉक किंवा किंमत बदलासाठी कधीही साथीला विचारा.',
    },
    explanation: {
      'en': 'Saathi reads live counts from your orders and khata. Price or stock updates always show a confirmation card first.',
      'hi': 'साथी आपके असली ऑर्डर और खाते से जानकारी बताता है। कीमत या स्टॉक बदलने से पहले हमेशा आपसे पुष्टि ली जाती है।',
      'mr': 'साथी तुमच्या खऱ्या ऑर्डर आणि खात्यातून माहिती देतो. किंमत किंवा स्टॉक बदलण्यापूर्वी नेहमी पुष्टी घेतली जाते.',
    },
    example: {
      'en': "Say: 'How many orders came today?'",
      'hi': "बोलें: 'आज कितने ऑर्डर आए?'",
      'mr': "म्हणा: 'आज किती ऑर्डर आल्या?'",
    },
  );

  /// Returns the tip for the seller's active step, skipping completed steps.
  static SaathiTip currentStepTip({
    required bool hasShop,
    required bool hasProducts,
  }) {
    if (!hasShop) return createShop;
    if (!hasProducts) return addProduct;
    return checkBusiness;
  }

  /// Returns a contextual tip only if the current step has not been seen yet.
  static SaathiTip? pendingTip({
    required bool hasShop,
    required bool hasProducts,
    required bool Function(String tipId) isSeen,
  }) {
    final tip = currentStepTip(hasShop: hasShop, hasProducts: hasProducts);
    return isSeen(tip.id) ? null : tip;
  }
}

/// Opens a focused explanation sheet for the *current* seller step only.
Future<void> showSaathiTipExplanationSheet(
  BuildContext context, {
  required SaathiTip tip,
  required String languageCode,
  VoidCallback? onGotIt,
}) {
  final isHindi = languageCode.startsWith('hi');
  final isMarathi = languageCode.startsWith('mr');
  final gotItLabel = isHindi
      ? 'समझ गया'
      : isMarathi
      ? 'समजले'
      : 'Got it';
  return showModalBottomSheet<void>(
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
              tip.localizedTitle(languageCode),
              style: Theme.of(sheetContext).textTheme.headlineSmall,
            ),
            const SizedBox(height: 10),
            Text(tip.localizedExplanation(languageCode)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: sand,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                tip.localizedExample(languageCode),
                style: Theme.of(sheetContext).textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                Navigator.pop(sheetContext);
                onGotIt?.call();
              },
              child: Text(gotItLabel),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Non-blocking single-step contextual tip card with Got it and Explain actions.
class SaathiContextualTipCard extends StatelessWidget {
  const SaathiContextualTipCard({
    super.key,
    required this.tip,
    required this.languageCode,
    required this.onGotIt,
    required this.onExplain,
    this.onSpeakStep,
  });

  final SaathiTip tip;
  final String languageCode;
  final VoidCallback onGotIt;
  final VoidCallback onExplain;
  final void Function(String text)? onSpeakStep;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isHindi = languageCode.startsWith('hi');
    final isMarathi = languageCode.startsWith('mr');
    final gotItLabel = isHindi
        ? 'समझ गया'
        : isMarathi
        ? 'समजले'
        : 'Got it';
    final explainLabel = isHindi
        ? 'समझाएं'
        : isMarathi
        ? 'समजावून सांगा'
        : 'Explain';
    final summary = tip.localizedSummary(languageCode);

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
                    tip.localizedTitle(languageCode),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (onSpeakStep != null)
                  IconButton(
                    tooltip: l10n.saathiLabel,
                    onPressed: () => onSpeakStep!(summary),
                    icon: const Icon(Icons.volume_up_outlined),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(summary),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              alignment: WrapAlignment.end,
              children: [
                OutlinedButton(onPressed: onExplain, child: Text(explainLabel)),
                FilledButton(onPressed: onGotIt, child: Text(gotItLabel)),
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
  final displayedChips = (isUnknownCommand ? chips.take(3) : chips.take(5))
      .toList(growable: false);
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
                  for (final chip in displayedChips)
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

/// Persistent Saathi conversational panel showing live transcript, Saathi
/// reply, live step checklist with tap-to-correct, and summary confirmation.
class SaathiTaskChecklistPanel extends StatelessWidget {
  const SaathiTaskChecklistPanel({
    super.key,
    required this.progress,
    required this.languageCode,
    required this.formatPrice,
    this.transcript,
    this.replyText,
    this.summaryText,
    this.onTapStep,
    this.onConfirm,
    this.onChange,
    this.onCancel,
  });

  final VoiceTaskProgress progress;
  final String languageCode;
  final String Function(int inr) formatPrice;
  final String? transcript;
  final String? replyText;
  final String? summaryText;
  final void Function(String stepKey)? onTapStep;
  final VoidCallback? onConfirm;
  final VoidCallback? onChange;
  final VoidCallback? onCancel;

  String _stepLabel(AppLocalizations l10n, String key) =>
      progress.intent == 'createShop' && key == 'name'
      ? l10n.shopNameField
      : voiceFieldLabel(l10n, key);

  String? _formatSlotValue(AppLocalizations l10n, String key, Object? value) {
    if (value == null) return null;
    switch (key) {
      case 'category':
        final matched = Category.values.asNameMap()['$value'];
        return matched == null ? '$value' : categoryLabel(l10n, matched);
      case 'price':
      case 'amount':
        return value is int ? formatPrice(value) : '$value';
      case 'city':
        return value == 'Jaipur' ? l10n.demoJaipur : '$value';
      default:
        return '$value';
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isHindi = languageCode.startsWith('hi');
    final isMarathi = languageCode.startsWith('mr');
    final changeLabel = isHindi
        ? 'बदलो'
        : isMarathi
        ? 'बदला'
        : 'Change';
    final updatedTag = isHindi
        ? 'बदला गया'
        : isMarathi
        ? 'सुधारित'
        : 'Updated';

    return Card(
      color: paper,
      elevation: 1,
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.checklist_rounded, color: rustDark, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    progress.confirmationNeeded
                        ? (isHindi
                              ? 'सारांश जांचें'
                              : isMarathi
                              ? 'सारांश तपासा'
                              : 'Review summary')
                        : l10n.saathiLabel,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                if (onCancel != null)
                  IconButton(
                    tooltip: MaterialLocalizations.of(context)
                        .cancelButtonLabel,
                    onPressed: onCancel,
                    icon: const Icon(Icons.close_rounded, size: 18),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            if (transcript != null && transcript!.trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                '${isHindi ? 'आपने कहा' : 'You'}: $transcript',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: muted),
              ),
            ],
            if (replyText != null && replyText!.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                replyText!,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
            const SizedBox(height: 8),
            for (final stepKey in progress.steps)
              _buildStepRow(context, l10n, stepKey, updatedTag: updatedTag),
            if (summaryText != null && summaryText!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(summaryText!, style: Theme.of(context).textTheme.bodyMedium),
            ],
            if (progress.confirmationNeeded) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  if (onChange != null)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onChange,
                        child: Text(changeLabel),
                      ),
                    ),
                  if (onChange != null && onConfirm != null)
                    const SizedBox(width: 10),
                  if (onConfirm != null)
                    Expanded(
                      child: FilledButton(
                        onPressed: onConfirm,
                        child: Text(l10n.voiceConfirm),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStepRow(
    BuildContext context,
    AppLocalizations l10n,
    String stepKey, {
    required String updatedTag,
  }) {
    final value = _formatSlotValue(l10n, stepKey, progress.slots[stepKey]);
    final isFilled = value != null && value.isNotEmpty;
    final isCorrected =
        progress.correctedSlots.contains(stepKey) ||
        progress.changedSlots.contains(stepKey);

    return InkWell(
      onTap: onTapStep == null ? null : () => onTapStep!(stepKey),
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: motionDuration(context, const Duration(milliseconds: 220)),
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: isCorrected
              ? peach.withValues(alpha: 0.45)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(
              isFilled
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked,
              size: 18,
              color: isFilled ? rustDark : muted,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                isFilled
                    ? '${_stepLabel(l10n, stepKey)}: $value'
                    : _stepLabel(l10n, stepKey),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: isFilled ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            if (isCorrected && isFilled)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: sand,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  updatedTag,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
