import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/contracts/contracts.dart';
import '../../core/contracts/seller_tools.dart';
import '../../core/localization/language_capabilities.dart';
import '../../core/localization/localized_labels.dart';
import '../../core/market_store.dart';
import '../../core/repositories/voice_service.dart';
import '../../core/theme/design.dart';
import '../../core/widgets/demo_reset_logo.dart';
import '../../core/widgets/push_to_talk.dart';
import '../../core/widgets/voice_sheet.dart';
import 'saathi_chrome.dart';
import 'seller_metric_card.dart';
import 'seller_editor.dart';
import 'seller_admin_page.dart';
import 'seller_business_page.dart';
import 'seller_order_dialog.dart';
import 'seller_onboarding.dart';
import 'seller_photo_dialog.dart';
import 'seller_voice_confirmation.dart';

class SellerHome extends StatefulWidget {
  const SellerHome({
    super.key,
    required this.store,
    this.onUseAccount,
    this.onContinueInDemo,
  });
  final MarketStore store;
  final VoidCallback? onUseAccount;
  final VoidCallback? onContinueInDemo;

  @override
  State<SellerHome> createState() => _SellerHomeState();
}

class _SellerHomeState extends State<SellerHome> {
  int tab = 0;

  MarketStore get store => widget.store;

  bool _voiceBusy = false;
  bool _simpleMode = false;
  bool _handsFree = false;
  bool _ordersTodayOnly = false;
  VoiceSessionState _saathiState = VoiceSessionState.idle;
  int _replyGeneration = 0;
  String? _deferredSpeakText;
  final _replyAudio = ValueNotifier((
    debug: '',
    retry: false,
    failed: false,
    missingVoice: false,
  ));
  final _scroll = ScrollController();
  final _productsSectionKey = GlobalKey();
  late int _lastMarketVersion;
  PushToTalkController? _pushToTalk;
  VoiceTaskProgress? _activeTaskProgress;
  String? _activeTranscript;
  String? _activeSaathiReply;
  String? _activeSummaryText;
  String? _activeConversationToken;
  String? _activeClarifyToken;
  VoiceResponse? _activePendingConfirmation;

  SellerScreenContext get _currentScreenContext => switch (tab) {
    1 => SellerScreenContext.orders,
    2 => SellerScreenContext.shop,
    _ => SellerScreenContext.home,
  };

  @override
  void initState() {
    super.initState();
    _lastMarketVersion = widget.store.marketVersion;
    widget.store.addListener(_onStoreChanged);
  }

  @override
  void didUpdateWidget(covariant SellerHome oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.store != widget.store) {
      oldWidget.store.removeListener(_onStoreChanged);
      _lastMarketVersion = widget.store.marketVersion;
      widget.store.addListener(_onStoreChanged);
    }
  }

  void _onStoreChanged() {
    if (store.marketVersion == _lastMarketVersion) return;
    setState(() => _lastMarketVersion = store.marketVersion);
  }

  @override
  void dispose() {
    _pushToTalk?.dispose();
    widget.store.removeListener(_onStoreChanged);
    ++_replyGeneration;
    _replyAudio.dispose();
    _scroll.dispose();
    unawaited(store.ttsService.stop().catchError((Object _) {}));
    super.dispose();
  }

  void _unlockAudioOnGesture() {
    final tts = store.ttsService;
    if (tts is TtsGestureUnlocker) {
      (tts as TtsGestureUnlocker).unlockOnUserGesture();
    }
  }

  void _startHoldToTalk() {
    if (_voiceBusy ||
        _saathiState == VoiceSessionState.speaking ||
        _pushToTalk?.isActive == true) {
      return;
    }
    _unlockAudioOnGesture();
    _pushToTalk?.dispose();
    _pushToTalk = PushToTalkController(
      context: context,
      speechService: store.speechCapture,
      languageCode: store.languageCode,
      onStateChanged: _setSaathiState,
      onErrorMessage: (msg) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(msg)));
      },
      onResult: (result) => askStudio(directResult: result),
    );
    unawaited(_pushToTalk!.startHold());
  }

  void _endHoldToTalk() {
    unawaited(_pushToTalk?.endHold());
  }

  bool get _isSaathiActiveForTips => const {
    VoiceSessionState.listening,
    VoiceSessionState.transcribing,
    VoiceSessionState.interpreting,
    VoiceSessionState.processing,
    VoiceSessionState.executing,
    VoiceSessionState.speaking,
  }.contains(_saathiState);

  Future<void> _openCurrentStepHelp({bool markSeenOnAck = false}) {
    final tip = SaathiTipCatalog.currentStepTip(
      hasShop: store.activeShop != null,
      hasProducts: store.sellerProducts.isNotEmpty,
    );
    return showSaathiTipExplanationSheet(
      context,
      tip: tip,
      languageCode: store.languageCode,
      onGotIt: markSeenOnAck
          ? () => unawaited(store.markTipSeen(tip.id))
          : null,
    );
  }

  void _clearTaskSession() {
    if (!mounted) return;
    setState(() {
      _activeTaskProgress = null;
      _activeTranscript = null;
      _activeSaathiReply = null;
      _activeSummaryText = null;
      _activeConversationToken = null;
      _activeClarifyToken = null;
      _activePendingConfirmation = null;
    });
  }

  Future<void> _confirmActiveTask() async {
    if (_voiceBusy) return;
    setState(() => _voiceBusy = true);
    try {
      await _performConfirmActiveTask();
    } finally {
      if (mounted) setState(() => _voiceBusy = false);
    }
  }

  Future<void> _performConfirmActiveTask() async {
    final l10n = AppLocalizations.of(context)!;
    final pending = _activePendingConfirmation;
    final pendingId = pending?.confirmation?.pendingActionId;
    if (pending == null || pendingId == null) return;
    try {
      final result = await store.confirmSellerVoice(pendingId, confirmed: true);
      if (!mounted) return;
      _clearTaskSession();
      final reply =
          result.demoTurn?.reply ??
          (pending.sellerIntent == SellerIntent.createShop ||
                  pending.sellerIntent == SellerIntent.createProduct
              ? l10n.voiceSavedForReview
              : pending.sellerIntent == SellerIntent.transitionOrder
              ? l10n.orderTransitionSaved
              : l10n.voiceBusinessSaved);
      await _reply(reply);
    } catch (error) {
      if (mounted) {
        await _reply(
          localizedErrorMessage(
            l10n,
            error,
            isDemo: store.isDemo,
            fallback: l10n.voiceTryTyped,
          ),
        );
      }
    }
  }

  Future<void> _cancelActiveTask() async {
    if (_voiceBusy) return;
    setState(() => _voiceBusy = true);
    try {
      await _performCancelActiveTask();
    } finally {
      if (mounted) setState(() => _voiceBusy = false);
    }
  }

  Future<void> _performCancelActiveTask() async {
    final l10n = AppLocalizations.of(context)!;
    final pendingId = _activePendingConfirmation?.confirmation?.pendingActionId;
    try {
      if (pendingId != null) {
        await store.confirmSellerVoice(pendingId, confirmed: false);
      }
      if (!mounted) return;
      _clearTaskSession();
      final isHindi = store.languageCode.startsWith('hi');
      await _reply(
        isHindi ? 'ठीक है, कुछ नहीं बदला।' : 'Okay, nothing changed.',
      );
    } catch (error) {
      if (mounted) {
        _clearTaskSession();
        await _reply(
          localizedErrorMessage(
            l10n,
            error,
            isDemo: store.isDemo,
            fallback: l10n.voiceTryTyped,
          ),
        );
      }
    }
  }

  Future<void> _onTapChecklistStep(String stepKey) async {
    final l10n = AppLocalizations.of(context)!;
    final isHindi = store.languageCode.startsWith('hi');
    final fieldLabel =
        _activeTaskProgress?.intent == 'createShop' && stepKey == 'name'
        ? l10n.shopNameField
        : voiceFieldLabel(l10n, stepKey);
    final controller = TextEditingController();
    final updated = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isHindi ? '$fieldLabel बदलें' : 'Update $fieldLabel'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textInputAction: TextInputAction.send,
          onSubmitted: (v) => Navigator.pop(dialogContext, v),
          decoration: InputDecoration(
            labelText: fieldLabel,
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              MaterialLocalizations.of(dialogContext).cancelButtonLabel,
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: Text(isHindi ? 'भेजें' : 'Send'),
          ),
        ],
      ),
    );
    controller.dispose();
    final value = updated?.trim();
    if (!mounted || value == null || value.isEmpty) return;
    final command = store.isScriptedDemo ? value : '$stepKey: $value';
    await askStudio(
      directResult: VoiceSheetResult(
        transcript: command,
        source: VoiceInputSource.typed,
      ),
    );
  }

  static bool _isDirectConfirmPhrase(String input) {
    final normalized = input.trim().toLowerCase();
    return RegExp(
      r'^(?:yes|yes confirm|confirm|ok|okay|haan|han|haan bana do|haan jodo|haan jod do|haan kar do|हाँ|हाँ बना दो|हाँ जोड़ दो|हाँ कर दो|हो|हो करा)$',
    ).hasMatch(normalized);
  }

  static bool _isDirectCancelPhrase(String input) {
    final normalized = input.trim().toLowerCase();
    return RegExp(r'^(?:no|cancel|stop|bas|rehne do|रहने दो|रुको|बस|रद्द)$')
        .hasMatch(normalized);
  }

  void _setSaathiState(
    VoiceSessionState state, [
    ValueChanged<VoiceSessionState>? onStateChanged,
  ]) {
    if (mounted) setState(() => _saathiState = state);
    onStateChanged?.call(state);
    if (state != VoiceSessionState.listening && _deferredSpeakText != null) {
      final deferred = _deferredSpeakText!;
      _deferredSpeakText = null;
      unawaited(_speak(deferred));
    }
  }

  void _finishVoiceTurn(ValueChanged<VoiceSessionState>? onStateChanged) {
    if (mounted) setState(() => _voiceBusy = false);
    _setSaathiState(VoiceSessionState.idle, onStateChanged);
  }

  Future<void> askStudio({
    String? prefilledCommand,
    VoiceSheetResult? directResult,
    SellerScreenContext? screenContext,
    ValueChanged<VoiceSessionState>? onStateChanged,
    Future<bool> Function(SellerNavigationTarget target)? onLocalNavigate,
  }) async {
    if (_voiceBusy ||
        _saathiState == VoiceSessionState.speaking ||
        _pushToTalk?.isActive == true) {
      return;
    }
    _unlockAudioOnGesture();
    final l10n = AppLocalizations.of(context)!;
    const limits = VoiceSessionConfig();
    if (mounted) setState(() => _voiceBusy = true);
    _setSaathiState(
      directResult == null && prefilledCommand == null
          ? VoiceSessionState.listening
          : VoiceSessionState.interpreting,
      onStateChanged,
    );
    var failures = 0;
    var idleTurns = 0;
    String? clarify = directResult != null ? _activeClarifyToken : null;
    String? continuation = directResult != null
        ? _activeConversationToken
        : null;
    VoiceRevision? edit;
    var hint = l10n.sellerVoicePromptHint;
    var errorFallback = l10n.voiceTryTyped;
    var pendingPrefill = prefilledCommand;
    DemoVoiceTurn? guidance;
    var awaitingDemoConfirmation = false;
    var pendingDirectResult = directResult;
    try {
      var automaticTurns = 0;
      while (true) {
        if (!mounted) return;
        final automatic =
            _handsFree &&
            LanguageCapabilities.supportsVoiceCapture(store.languageCode) &&
            automaticTurns < limits.maxHandsFreeTurns &&
            failures < limits.maxFailuresBeforeManual &&
            idleTurns < limits.maxHandsFreeIdleTurns;
        if (automatic) automaticTurns++;
        final revision = edit;
        final prefill = pendingPrefill;
        pendingPrefill = null;
        final direct = pendingDirectResult;
        pendingDirectResult = null;
        final sheetResult = revision != null
            ? VoiceSheetResult(
                transcript: revision.transcript,
                source: VoiceInputSource.typed,
              )
            : direct ??
                  (prefill != null
                      ? VoiceSheetResult(
                          transcript: prefill,
                          source: VoiceInputSource.touchChoice,
                        )
                      : await openVoiceInputSheet(
                          context,
                          speechService: store.speechCapture,
                          languageCode: store.languageCode,
                          hint: hint,
                          usesProviderCheck: !store.isDemo,
                          onCaptureFailure: () => failures++,
                          config: VoiceSessionConfig(
                            handsFreeEnabled: automatic,
                          ),
                          guidance: guidance == null
                              ? null
                              : _demoGuidance(
                                  l10n,
                                  guidance,
                                  awaitingDemoConfirmation,
                                ),
                        ));
        edit = null;
        if (!mounted || sheetResult == null) return;
        final isDirectTurn = direct != null;
        _setSaathiState(VoiceSessionState.interpreting, onStateChanged);
        final input = sheetResult.transcript;
        if (isDirectTurn &&
            _activePendingConfirmation != null &&
            !store.isScriptedDemo) {
          if (_isDirectConfirmPhrase(input)) {
            await _performConfirmActiveTask();
            return;
          }
          if (_isDirectCancelPhrase(input)) {
            await _performCancelActiveTask();
            return;
          }
        }
        final response = await store.askSellerStudio(
          input,
          source: sheetResult.source,
          clarifyToken: clarify,
          conversationToken: continuation,
          pendingSlot: _activeTaskProgress?.pendingSlot,
          lastQuestion: _activeTaskProgress?.lastQuestion,
          replaceTranscript: revision?.replaceTranscript ?? false,
        );
        if (!mounted) return;
        if (response.demoTurn case final turn?) {
          final pendingId = response.confirmation?.pendingActionId;
          if (response.intentName == 'confirm' ||
              response.intentName == 'cancel') {
            _clearTaskSession();
            if (pendingId != null) {
              final result = await store.confirmSellerVoice(
                pendingId,
                confirmed: response.intentName == 'confirm',
              );
              if (mounted) {
                await _reply(result.demoTurn?.reply ?? l10n.voiceBusinessSaved);
              }
            } else {
              await _reply(turn.reply);
            }
            return;
          }
          if (turn.steps.isEmpty) {
            _clearTaskSession();
            await _reply(turn.reply);
            return;
          }
          guidance = turn;
          awaitingDemoConfirmation = pendingId != null;
          final demoProgress = VoiceTaskProgress(
            intent: response.intentName,
            steps: turn.steps.keys.toList(),
            slots: turn.steps,
            changedSlots: turn.changed,
            correctedSlots: turn.changed,
            confirmationNeeded: pendingId != null,
            pendingActionId: pendingId,
            replyText: turn.reply,
          );
          if (mounted) {
            setState(() {
              _activeTaskProgress = demoProgress;
              _activeTranscript = input;
              _activeSaathiReply = turn.reply;
              _activeSummaryText = turn.summary;
              _activePendingConfirmation = pendingId != null ? response : null;
            });
          }
          if (!await _speak(turn.reply, onStateChanged: onStateChanged) &&
              mounted) {
            await showReply(turn.reply);
          }
          if (turn.summary case final summary? when mounted) {
            if (!await _speak(summary, onStateChanged: onStateChanged) &&
                mounted) {
              await showReply(summary);
            }
          }
          if (isDirectTurn) return;
          continue;
        }
        if (response.isSimpleMode || response.isSimulated && !store.isDemo) {
          setState(() => _simpleMode = true);
        }
        if (response.kind == VoiceResponseKind.retry) {
          await _reply(l10n.voiceTryTyped);
          return;
        }
        if (response.intentName == 'topicSwitch' ||
            response.intentName == 'actionRefused' ||
            response.intentName == 'verifyInStudio') {
          hint = switch (response.intentName) {
            'topicSwitch' => l10n.voiceTopicSwitch,
            'verifyInStudio' => l10n.voiceVerifyInStudio,
            _ => l10n.voiceActionRefused,
          };
          continuation = response.conversationToken;
          clarify = null;
          if (continuation != null) {
            if (!await _speak(hint, onStateChanged: onStateChanged) &&
                mounted) {
              await showReply(hint);
            }
            continue;
          }
          await _reply(hint);
          return;
        }
        if (response.intentName == 'dailyVoiceQuota') {
          await _reply(l10n.voiceDailyQuota);
          return;
        }
        if (response.clarification case final question?) {
          clarify = question.clarifyToken;
          continuation = response.conversationToken;
          hint = l10n.voiceClarify(
            voiceFieldLabel(l10n, question.pendingSlot ?? question.field),
          );
          if (response.taskProgress != null && mounted) {
            setState(() {
              _activeTaskProgress = response.taskProgress;
              _activeTranscript = input;
              _activeSaathiReply = hint;
              _activeSummaryText = null;
              _activeClarifyToken = clarify;
              _activeConversationToken = continuation;
              _activePendingConfirmation = null;
            });
          }
          if (!await _speak(hint, onStateChanged: onStateChanged) && mounted) {
            await showReply(hint);
          }
          if (isDirectTurn) return;
          continue;
        }
        if (response.confirmation case final confirmation?
            when !response.isSimulated ||
                (store.isDemo &&
                    response.sellerIntent == SellerIntent.transitionOrder)) {
          if (isDirectTurn && response.taskProgress != null) {
            final isHindi = store.languageCode.startsWith('hi');
            final isMarathi = store.languageCode.startsWith('mr');
            final summaryPrompt = isHindi
                ? 'यह रहा सारांश। सेव कर दूँ?'
                : isMarathi
                ? 'हा सारांश आहे. जतन करू का?'
                : 'Here is the summary. Should I save it?';
            setState(() {
              _activeTaskProgress = response.taskProgress;
              _activeTranscript = input;
              _activeSaathiReply = summaryPrompt;
              _activeSummaryText = null;
              _activeClarifyToken = null;
              _activeConversationToken = response.conversationToken;
              _activePendingConfirmation = response;
            });
            if (!await _speak(summaryPrompt, onStateChanged: onStateChanged) &&
                mounted) {
              await showReply(summaryPrompt);
            }
            return;
          }
          final demoTransition =
              store.isDemo &&
              response.sellerIntent == SellerIntent.transitionOrder;
          final orderRef = response.parameters['orderRef'] as String?;
          final demoOrder = demoTransition && orderRef != null
              ? _matchOrder(orderRef)
              : null;
          if (demoTransition && demoOrder == null) {
            await _reply(l10n.voiceToolNotFound);
            return;
          }
          final decision = await reviewVoiceAction(context, response, input);
          if (!mounted) return;
          if (decision is VoiceRevision || decision == VoiceEdit.speak) {
            clarify = null;
            continuation = response.conversationToken;
            edit = decision is VoiceRevision ? decision : null;
            hint = l10n.voiceSpeakCorrection;
            continue;
          }
          if (demoTransition && decision == true) {
            final statusName = response.parameters['nextStatus'] as String?;
            final nextStatus = OrderStatus.values.asNameMap()[statusName];
            final order = store.sellerOrderRecords
                .where((candidate) => candidate.id == demoOrder!.id)
                .firstOrNull;
            if (order != null &&
                nextStatus != null &&
                nextSellerOrderStatuses(order.status).contains(nextStatus)) {
              await store.transitionSellerOrder(order, nextStatus);
              if (mounted) {
                _clearTaskSession();
                await _reply(l10n.orderTransitionSaved);
              }
            } else {
              if (mounted) await _reply(l10n.toolsError);
            }
            return;
          }
          await store.confirmSellerVoice(
            confirmation.pendingActionId,
            confirmed: decision == true,
          );
          if (mounted) _clearTaskSession();
          if (mounted && decision == true) {
            await _reply(
              response.sellerIntent == SellerIntent.createShop ||
                      response.sellerIntent == SellerIntent.createProduct
                  ? l10n.voiceSavedForReview
                  : response.sellerIntent == SellerIntent.transitionOrder
                  ? l10n.orderTransitionSaved
                  : l10n.voiceBusinessSaved,
            );
          }
          return;
        }
        switch (response.action) {
          case VoiceActionType.navigateToDestination:
            _finishVoiceTurn(onStateChanged);
            final target = response.navigationTarget;
            if (target != null) {
              if (_activePendingConfirmation != null &&
                  target.destination != SellerDestination.back &&
                  target.destination != SellerDestination.close &&
                  target.destination != SellerDestination.help) {
                await _reply(l10n.voiceTopicSwitch);
                return;
              }
              if (onLocalNavigate != null && await onLocalNavigate(target)) {
                return;
              }
              await _handleNavigationTarget(target);
              return;
            }
            await _openHelpSheet(
              isUnknownCommand: true,
              screenContext: screenContext,
              onLocalNavigate: onLocalNavigate,
              onStateChanged: onStateChanged,
            );
            return;
          case VoiceActionType.navigateToOrders:
            _finishVoiceTurn(onStateChanged);
            if (_activePendingConfirmation != null) {
              await _reply(l10n.voiceTopicSwitch);
              return;
            }
            const target = SellerNavigationTarget(
              destination: SellerDestination.orders,
            );
            if (onLocalNavigate != null && await onLocalNavigate(target)) {
              return;
            }
            if (onLocalNavigate != null && !mounted) return;
            setState(() {
              tab = 1;
              _ordersTodayOnly = false;
            });
            _announceNavigation(SellerDestination.orders);
            return;
          case VoiceActionType.navigateToSaved:
            _finishVoiceTurn(onStateChanged);
            await store.openSavedListings();
            return;
          case VoiceActionType.openProductDraft:
            _finishVoiceTurn(onStateChanged);
            if (_activePendingConfirmation != null) {
              await _reply(l10n.voiceTopicSwitch);
              return;
            }
            const target = SellerNavigationTarget(
              destination: SellerDestination.products,
            );
            if (onLocalNavigate != null && await onLocalNavigate(target)) {
              return;
            }
            _scrollToProducts();
            _announceNavigation(SellerDestination.products);
            return;
          case VoiceActionType.showHelp:
            _finishVoiceTurn(onStateChanged);
            await _openHelpSheet(
              isUnknownCommand: response.intentName != 'help',
              screenContext: screenContext,
              onLocalNavigate: onLocalNavigate,
              onStateChanged: onStateChanged,
            );
            return;
          default:
            if (response.kind == VoiceResponseKind.cancelled) {
              clarify = null;
              continuation = null;
              _clearTaskSession();
              await _reply(l10n.voiceDraftCancelled);
              return;
            }
            if (response.parameters.containsKey('summary')) {
              await _reply(_summaryReply(l10n, response));
              return;
            }
            final known =
                response.intentName == 'todayOrders' ||
                response.intentName == 'todayEarnings' ||
                response.intentName == 'monthlySales' ||
                response.intentName == 'verificationStatus';
            if (response.intentName == 'todayEarnings' &&
                !response.isSimulated &&
                !store.isDemo) {
              await store.refresh();
              if (!mounted) return;
            }
            var count = 0;
            if (response.intentName == 'todayOrders') {
              errorFallback = l10n.toolsError;
              count = await store.voiceOrderCountToday();
              errorFallback = l10n.voiceTryTyped;
            }
            final sales = response.intentName == 'todayEarnings'
                ? await store.voiceEarningsToday(DateTime.now())
                : response.intentName == 'monthlySales'
                ? await store.voiceMonthlySales(DateTime.now())
                : 0;
            if (!mounted) return;
            final message = switch (response.intentName) {
              'todayOrders' => l10n.sellerTodayOrdersReply(count),
              'todayEarnings' => l10n.voiceEarnings(store.formatPrice(sales)),
              'monthlySales' => l10n.voiceMonthlySales(
                store.formatPrice(sales),
              ),
              'verificationStatus' => verificationExplanation(
                l10n,
                store.activeShop,
              ),
              'periodUnavailable' => l10n.voicePeriodUnavailable,
              'createShopFirst' => l10n.voiceCreateShopFirst,
              'businessTargetMissing' => l10n.voiceToolNotFound,
              _ when response.requiresConfirmation => l10n.voiceTryTyped,
              _ => l10n.sellerUnknownIntentReply,
            };
            idleTurns = known ? 0 : idleTurns + 1;
            if (!automatic || idleTurns >= limits.maxHandsFreeIdleTurns) {
              await _reply(message);
              return;
            }
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(message)));
            if (!await _speak(message) && mounted) {
              await showReply(message);
              return;
            }
            clarify = continuation = null;
            hint = l10n.sellerVoicePromptHint;
        }
      }
    } catch (error) {
      if (mounted) {
        await _reply(
          localizedErrorMessage(
            l10n,
            error,
            isDemo: store.isDemo,
            fallback: errorFallback,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _voiceBusy = false);
      }
      _setSaathiState(VoiceSessionState.idle, onStateChanged);
    }
  }

  Widget _demoGuidance(
    AppLocalizations l10n,
    DemoVoiceTurn turn,
    bool canConfirm,
  ) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(turn.reply),
          for (final step in turn.steps.entries)
            Row(
              children: [
                Icon(
                  step.value == null
                      ? Icons.radio_button_unchecked
                      : Icons.check_circle_outline,
                  size: 16,
                  color: turn.changed.contains(step.key)
                      ? Theme.of(context).colorScheme.primary
                      : null,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    [
                      step.key == 'city'
                          ? l10n.sellerCity
                          : voiceFieldLabel(l10n, step.key),
                      if (step.value case final value?)
                        switch (step.key) {
                          'category' => categoryLabel(
                            l10n,
                            Category.values.byName('$value'),
                          ),
                          'price' => store.formatPrice(value as int),
                          'city' when value == 'Jaipur' => l10n.demoJaipur,
                          _ => '$value',
                        },
                    ].join(' · '),
                  ),
                ),
              ],
            ),
          if (turn.summary case final summary?) Text(summary),
          if (canConfirm)
            Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.pop(
                  context,
                  const VoiceSheetResult(
                    transcript: 'yes confirm',
                    source: VoiceInputSource.touchChoice,
                  ),
                ),
                child: Text(l10n.voiceConfirm),
              ),
            ),
        ],
      ),
    ),
  );

  void _scrollToProducts() {
    setState(() => tab = 0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final productsCtx = _productsSectionKey.currentContext;
      if (productsCtx != null) {
        unawaited(Scrollable.ensureVisible(productsCtx));
      } else if (_scroll.hasClients) {
        final duration = motionDuration(
          context,
          const Duration(milliseconds: 250),
        );
        if (duration == Duration.zero) {
          _scroll.jumpTo(_scroll.position.maxScrollExtent);
        } else {
          unawaited(
            _scroll.animateTo(
              _scroll.position.maxScrollExtent,
              duration: duration,
              curve: Curves.easeOut,
            ),
          );
        }
      }
    });
  }

  List<Product> _resolveProductCandidates(String? query) {
    final products = store.sellerProducts;
    if (products.isEmpty || query == null || query.trim().isEmpty) {
      return const [];
    }
    var needle = query.trim().toLowerCase();
    needle = needle
        .replaceAll(
          RegExp(
            r'\b(?:wo|woh|wala|wali|this|the|my|mere|meri|product|item)\b|वाला|वाली|प्रोडक्ट|उत्पाद|वह|वो|इस',
          ),
          ' ',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (needle.isEmpty) needle = query.trim().toLowerCase();

    if (RegExp(r'\b(?:pehla|first|1st)\b|पहला').hasMatch(needle)) {
      return [products.first];
    }
    if (RegExp(r'\b(?:doosra|dusra|second|2nd)\b|दूसरा').hasMatch(needle) &&
        products.length > 1) {
      return [products[1]];
    }
    if (RegExp(r'\b(?:teesra|tisra|third|3rd)\b|तीसरा').hasMatch(needle) &&
        products.length > 2) {
      return [products[2]];
    }

    final exact = products
        .where(
          (p) => p.en.toLowerCase() == needle || p.hi.toLowerCase() == needle,
        )
        .toList();
    if (exact.isNotEmpty) return exact;

    final partial = products
        .where(
          (p) =>
              p.en.toLowerCase().contains(needle) ||
              p.hi.toLowerCase().contains(needle),
        )
        .toList();
    if (partial.isNotEmpty) return partial;

    final tokens = needle
        .split(RegExp(r'[\s,]+'))
        .where((t) => t.length >= 3)
        .toList();
    if (tokens.isEmpty) return const [];
    return products
        .where(
          (p) => tokens.any(
            (token) =>
                p.en.toLowerCase().contains(token) ||
                p.hi.toLowerCase().contains(token) ||
                p.category.name.toLowerCase().contains(token),
          ),
        )
        .toList();
  }

  Future<Product?> _pickProductForNavigation(String? query) async {
    final candidates = _resolveProductCandidates(query);
    if (candidates.isEmpty) return null;
    if (candidates.length == 1) return candidates.single;
    final isHindi = store.languageCode.startsWith('hi');
    return showDialog<Product>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isHindi ? 'कौन सा उत्पाद?' : 'Which product?'),
        content: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final candidate in candidates.take(4))
              ActionChip(
                label: Text(localize(store.hindi, candidate.en, candidate.hi)),
                onPressed: () => Navigator.pop(dialogContext, candidate),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              MaterialLocalizations.of(dialogContext).cancelButtonLabel,
            ),
          ),
        ],
      ),
    );
  }

  void _announceNavigation(SellerDestination destination) {
    if (!mounted) return;
    final isHindi = store.languageCode.startsWith('hi');
    final message = switch (destination) {
      SellerDestination.home => isHindi ? 'होम खोल दिया' : 'Home opened',
      SellerDestination.orders => isHindi ? 'ऑर्डर खोल दिए' : 'Orders opened',
      SellerDestination.products =>
        isHindi ? 'उत्पाद सूची खोली' : 'Products opened',
      SellerDestination.stock =>
        isHindi ? 'स्टॉक खोल दिया' : 'Inventory opened',
      SellerDestination.earnings => isHindi ? 'कमाई खोल दी' : 'Earnings opened',
      SellerDestination.khata => isHindi ? 'खाता खोल दिया' : 'Khata opened',
      SellerDestination.verification =>
        isHindi ? 'सत्यापन खोल दिया' : 'Verification opened',
      SellerDestination.shopSettings =>
        isHindi ? 'दुकान सेटिंग्स खोली' : 'Shop settings opened',
      SellerDestination.back => isHindi ? 'वापस आ गए' : 'Went back',
      _ => null,
    };
    if (message == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
      );
  }

  Order? _matchOrder(String ref) {
    final orders = store.sellerOrderRecords;
    final needle = ref.trim().toLowerCase();
    if (needle.isEmpty || orders.isEmpty) return null;
    final matching = orders.where((order) {
      final id = order.id.toLowerCase();
      return id == needle ||
          order.shortReference.toLowerCase() == needle ||
          (needle.length >= 2 &&
              (id.startsWith(needle) || id.endsWith(needle)));
    });
    if (matching.length == 1) return matching.single;
    if (matching.isEmpty) {
      final index = int.tryParse(needle);
      if (index != null && index >= 1 && index <= orders.length) {
        return orders[index - 1];
      }
    }
    return null;
  }

  Future<void> _openSellerTools({
    SellerToolsSection? section,
    String? highlightCustomer,
  }) async {
    if (store.activeShop == null) {
      await showSellerEditor(context, store, shop: true);
      return;
    }
    await Navigator.of(context).push<void>(
      adaptiveMarketRoute(
        context,
        (_) => SellerBusinessPage(
          store: store,
          initialSection: section,
          highlightCustomer: highlightCustomer,
          onAskSaathi: askStudio,
        ),
      ),
    );
  }

  Future<void> _openHelpSheet({
    required bool isUnknownCommand,
    SellerScreenContext? screenContext,
    Future<bool> Function(SellerNavigationTarget target)? onLocalNavigate,
    ValueChanged<VoiceSessionState>? onStateChanged,
  }) => showSaathiHelpSheet(
    context,
    languageCode: store.languageCode,
    screenContext: screenContext ?? _currentScreenContext,
    isUnknownCommand: isUnknownCommand,
    hasShop: store.activeShop != null,
    hasProducts: store.sellerProducts.isNotEmpty,
    onSelectChip: (chip) {
      if (chip.destination != null) {
        final target = SellerNavigationTarget(
          destination: chip.destination!,
          todayOnly: chip.commandEn.contains('today'),
        );
        unawaited(() async {
          if (onLocalNavigate != null && await onLocalNavigate(target)) return;
          if (!mounted) return;
          await _handleNavigationTarget(target);
        }());
        return;
      }
      unawaited(
        askStudio(
          prefilledCommand: chip.command(store.languageCode),
          screenContext: screenContext,
          onStateChanged: onStateChanged,
          onLocalNavigate: onLocalNavigate,
        ),
      );
    },
    onGoBack: () {
      if (onLocalNavigate != null) {
        unawaited(
          onLocalNavigate(
            const SellerNavigationTarget(destination: SellerDestination.back),
          ),
        );
        return;
      }
      _goBack();
    },
  );

  void _runChip(SellerPromptChip chip) {
    if (chip.destination != null) {
      unawaited(
        _handleNavigationTarget(
          SellerNavigationTarget(
            destination: chip.destination!,
            todayOnly: chip.commandEn.contains('today'),
          ),
        ),
      );
      return;
    }
    unawaited(askStudio(prefilledCommand: chip.command(store.languageCode)));
  }

  void _goBack() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    if (tab != 0) {
      setState(() {
        tab = 0;
        _ordersTodayOnly = false;
      });
    }
  }

  Future<void> _openLanguageDialog() async {
    final l10n = AppLocalizations.of(context)!;
    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(l10n.languageLabel),
        children: [
          for (final option in LanguageCapabilities.uiSelectable)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, option.code),
              child: Text(option.nativeName),
            ),
        ],
      ),
    );
    if (selected != null && mounted) {
      await store.setLanguageCode(selected);
    }
  }

  Future<void> _handleNavigationTarget(SellerNavigationTarget target) async {
    final l10n = AppLocalizations.of(context)!;
    switch (target.destination) {
      case SellerDestination.home:
        setState(() {
          tab = 0;
          _ordersTodayOnly = false;
        });
        _announceNavigation(SellerDestination.home);
      case SellerDestination.orders:
        setState(() {
          tab = 1;
          _ordersTodayOnly = target.todayOnly;
        });
        _announceNavigation(SellerDestination.orders);
      case SellerDestination.orderDetail:
        setState(() => tab = 1);
        final orders = store.sellerOrderRecords;
        final matched = target.orderRef != null
            ? _matchOrder(target.orderRef!)
            : (orders.length == 1 ? orders.first : null);
        if (matched != null) {
          await showSellerOrder(context, store, matched);
        } else {
          await _reply(
            orders.isEmpty ? l10n.ordersEmptySaathi : l10n.voiceToolNotFound,
          );
        }
      case SellerDestination.products:
        _scrollToProducts();
        _announceNavigation(SellerDestination.products);
      case SellerDestination.productEditor:
        if (store.activeShop == null) {
          await showSellerEditor(context, store, shop: true);
          return;
        }
        Product? matched;
        if (target.productQuery != null) {
          final candidates = _resolveProductCandidates(target.productQuery);
          if (candidates.isEmpty) {
            _scrollToProducts();
            await _reply(l10n.voiceToolNotFound);
            return;
          }
          matched = await _pickProductForNavigation(target.productQuery);
          if (!mounted || matched == null) return;
        }
        await showSellerEditor(
          context,
          store,
          shop: false,
          existingProduct: matched,
          focusPrice: target.focusPrice,
        );
      case SellerDestination.stock:
        _announceNavigation(SellerDestination.stock);
        await _openSellerTools(section: SellerToolsSection.inventory);
      case SellerDestination.earnings:
        _announceNavigation(SellerDestination.earnings);
        await _openSellerTools(section: SellerToolsSection.earnings);
      case SellerDestination.khata:
        _announceNavigation(SellerDestination.khata);
        await _openSellerTools(
          section: SellerToolsSection.khata,
          highlightCustomer: target.customerQuery,
        );
      case SellerDestination.verification:
        setState(() => tab = 2);
        final shop = store.activeShop;
        if (!store.isDemo &&
            (shop == null ||
                shop.approvalStatus == SellerApprovalStatus.rejected ||
                (shop.approvalStatus == SellerApprovalStatus.pending &&
                    shop.verificationSubmittedAt == null))) {
          await showSellerOnboarding(
            context,
            store,
            speakPrompts: store.speakReplies && store.ttsService.isAvailable,
          );
        } else {
          await _reply(verificationExplanation(l10n, shop));
        }
      case SellerDestination.shopSettings:
        _announceNavigation(SellerDestination.shopSettings);
        if (store.activeShop == null) {
          await showSellerEditor(context, store, shop: true);
        } else {
          await showSellerShopEditor(context, store);
        }
      case SellerDestination.photoCoach:
        final matched = target.productQuery == null
            ? store.sellerProducts.firstOrNull
            : await _pickProductForNavigation(target.productQuery);
        if (!mounted) return;
        if (matched != null) {
          await showSellerPhoto(context, store, matched);
        } else if (target.productQuery != null) {
          _scrollToProducts();
          await _reply(l10n.voiceToolNotFound);
        } else {
          await showSellerEditor(
            context,
            store,
            shop: store.activeShop == null,
          );
        }
      case SellerDestination.help:
        await _openHelpSheet(isUnknownCommand: false);
      case SellerDestination.language:
        await _openLanguageDialog();
      case SellerDestination.back:
      case SellerDestination.close:
        _goBack();
        _announceNavigation(SellerDestination.back);
    }
  }

  bool get _canSpeak => store.ttsService.isAvailable;

  Future<bool> _speak(
    String message, {
    ValueChanged<VoiceSessionState>? onStateChanged,
    bool fromUserGesture = false,
  }) async {
    if (!store.speakReplies || !_canSpeak) return true;
    if (_saathiState == VoiceSessionState.listening && !fromUserGesture) {
      _deferredSpeakText = message;
      return true;
    }
    final generation = ++_replyGeneration;
    _replyAudio.value = (
      debug: '',
      retry: false,
      failed: false,
      missingVoice: false,
    );
    void report(String step) {
      if (!kDebugMode || !mounted || generation != _replyGeneration) return;
      final debug = _replyAudio.value.debug;
      _replyAudio.value = (
        debug: debug.isEmpty ? step : '$debug · $step',
        retry: false,
        failed: false,
        missingVoice: false,
      );
    }

    _setSaathiState(VoiceSessionState.speaking, onStateChanged);
    try {
      if (!fromUserGesture) {
        try {
          await store.speechCapture.cancel().timeout(
            const Duration(seconds: 2),
          );
        } catch (error) {
          report('Microphone cleanup error: $error');
        }
      }
      if (!mounted || generation != _replyGeneration) return true;
      await store.ttsService.speak(
        message,
        languageCode: store.languageCode,
        fromUserGesture: fromUserGesture,
        onProgress: kDebugMode ? report : null,
      );
      if (_handsFree) {
        await Future<void>.delayed(const VoiceSessionConfig().echoTailDelay);
      }
      return true;
    } catch (error) {
      if (mounted && generation == _replyGeneration) {
        report('Playback error: $error');
        final missingVoice = error.toString().toLowerCase().contains(
          'voice unavailable',
        );
        _replyAudio.value = (
          debug: _replyAudio.value.debug,
          retry: true,
          failed: fromUserGesture || error is! SpeechPlaybackBlocked,
          missingVoice: missingVoice,
        );
      }
      return false;
    } finally {
      if (generation == _replyGeneration &&
          _saathiState == VoiceSessionState.speaking) {
        _setSaathiState(VoiceSessionState.idle, onStateChanged);
      }
    }
  }

  String _summaryReply(AppLocalizations l10n, VoiceResponse response) {
    final data = response.parameters['summary'];
    if (data is Map) {
      final orders = data['orders'];
      final sales = data['salesValue'];
      final received = data['received'];
      final outstanding = data['outstanding'];
      return switch (response.intentName) {
        'todayOrders' when orders is int => l10n.sellerTodayOrdersReply(orders),
        'monthlyOrders' when orders is int => l10n.voiceMonthlyOrders(orders),
        'todayEarnings' when sales is int => l10n.voiceEarnings(
          store.formatPrice(sales),
        ),
        'monthlySales' when sales is int => l10n.voiceMonthlySales(
          store.formatPrice(sales),
        ),
        'sellerMoney' when received is int && outstanding is int =>
          l10n.voiceMoneySummary(
            store.formatPrice(received),
            store.formatPrice(outstanding),
          ),
        _ => l10n.toolsError,
      };
    }
    if (data is List &&
        (response.intentName == 'lowStock' ||
            response.intentName == 'topProducts')) {
      final lowStock = response.intentName == 'lowStock';
      if (data.isEmpty) {
        return lowStock ? l10n.voiceNoLowStock : l10n.voiceNoTopProducts;
      }
      final lines = <String>[];
      for (final row in data.take(5)) {
        if (row is! Map || row['title'] is! String) return l10n.toolsError;
        final count = row[lowStock ? 'stock' : 'quantity'];
        if (count is! int) return l10n.toolsError;
        lines.add('${row['title']}: $count');
      }
      return lines.join('\n');
    }
    return l10n.toolsError;
  }

  Future<void> _reply(String message) async {
    // Open the text card immediately. The microphone sheet has already closed.
    _replyAudio.value = (
      debug: '',
      retry: false,
      failed: false,
      missingVoice: false,
    );
    unawaited(_speak(message));
    await showReply(message);
  }

  Future<void> showReply(String message) async {
    final l10n = AppLocalizations.of(context)!;
    final isHindi = store.languageCode.startsWith('hi');
    final isMarathi = store.languageCode.startsWith('mr');
    await showDialog<void>(
      context: context,
      builder: (context) => ValueListenableBuilder(
        valueListenable: _replyAudio,
        builder: (context, audio, _) => AlertDialog(
          scrollable: true,
          icon: const Icon(Icons.graphic_eq),
          title: Text(l10n.studioAssistantTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(message),
              if (audio.missingVoice)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    isHindi
                        ? 'इस भाषा की आवाज़ इंस्टॉल नहीं है — आप ऊपर जवाब पढ़ सकते हैं।'
                        : isMarathi
                        ? 'या भाषेचा आवाज इंस्टॉल केलेला नाही — तुम्ही वरील उत्तर वाचू शकता.'
                        : 'Voice pack is not installed for this language. You can still read the reply above.',
                  ),
                )
              else if (audio.failed)
                Text(l10n.voicePlaybackUnavailable),
              if (kDebugMode && !store.isScriptedDemo && audio.debug.isNotEmpty)
                _ttsDebug(audio.debug),
            ],
          ),
          actions: [
            if (audio.retry)
              TextButton.icon(
                onPressed: () => _speak(message, fromUserGesture: true),
                icon: const Icon(Icons.volume_up_outlined),
                label: Text(l10n.voiceTapToHear),
              ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.doneButton),
            ),
          ],
        ),
      ),
    );
    ++_replyGeneration;
    await store.ttsService.stop().catchError((Object _) {});
  }

  Widget _ttsDebug(String text) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Text(text, style: Theme.of(context).textTheme.bodySmall),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: store.refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            controller: _scroll,
            key: PageStorageKey('seller_tab_$tab'),
            padding: EdgeInsets.zero,
            children: [
              if (kDebugMode && !store.isScriptedDemo)
                ValueListenableBuilder(
                  valueListenable: _replyAudio,
                  builder: (context, audio, _) => audio.debug.isEmpty
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: _ttsDebug(audio.debug),
                        ),
                ),
              if (tab == 0) ..._dashboard(context, l10n),
              if (tab != 0) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 14, 8),
                  child: _secondaryHeader(context, l10n),
                ),
                if (_simpleMode)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(l10n.voiceSimpleMode),
                  ),
                if (!store.isDemo && store.isRefreshing)
                  const LinearProgressIndicator(),
                if (!store.isDemo && store.loadFailed)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(l10n.refreshError),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: switch (tab) {
                      1 => _orders(context, l10n),
                      _ => _shop(context, l10n),
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      bottomNavigationBar: MarketBottomBar(
        voiceTooltip: l10n.askStudioTooltip,
        onVoice: askStudio,
        onVoiceLongPressStart: _startHoldToTalk,
        onVoiceLongPressEnd: _endHoldToTalk,
        actions: [
          MarketBottomAction(
            label: l10n.navHome,
            icon: Icons.home_outlined,
            selectedIcon: Icons.home_rounded,
            selected: tab == 0,
            onTap: () => setState(() => tab = 0),
          ),
          MarketBottomAction(
            label: store.languageCode == 'hi' ? 'खोजें' : l10n.navDiscover,
            icon: Icons.explore_outlined,
            selectedIcon: Icons.explore,
            onTap: () => store.switchTo(Experience.buyer),
          ),
          MarketBottomAction(
            label: l10n.navOrders,
            icon: Icons.shopping_bag_outlined,
            selectedIcon: Icons.shopping_bag,
            selected: tab == 1,
            onTap: () => setState(() => tab = 1),
          ),
          MarketBottomAction(
            label: l10n.navProfile,
            icon: Icons.person_outline,
            selectedIcon: Icons.person,
            selected: tab == 2,
            onTap: () => setState(() => tab = 2),
          ),
        ],
      ),
    );
  }

  Widget _secondaryHeader(BuildContext context, AppLocalizations l10n) => Row(
    children: [
      const Expanded(child: BolDukaanBrand()),
      if (!store.isDemo)
        IconButton(
          onPressed: store.isRefreshing ? null : store.refresh,
          tooltip: l10n.refreshButton,
          icon: const Icon(Icons.refresh),
        ),
      LanguageMenu(
        languageCode: store.languageCode,
        onSelected: store.setLanguageCode,
        compact: true,
      ),
    ],
  );

  List<Widget> _dashboard(BuildContext context, AppLocalizations l10n) {
    final today = store.ordersOn(DateTime.now());
    final sales = store.cachedEarningsToday(DateTime.now());
    final shop = store.activeShop;
    final products = store.sellerProducts;
    final addLabel = store.isDemo
        ? (store.languageCode == 'hi' ? 'उत्पाद जोड़ें' : 'Add Product')
        : (shop == null ? l10n.createShop : l10n.createProduct);
    final earningsLabel = store.languageCode == 'hi' ? 'कमाई' : 'Earnings';
    final photoLabel = store.languageCode == 'hi' ? 'फोटो लें' : 'Take Photo';

    final pendingTip =
        !store.hideTips && !store.isScriptedDemo && !_isSaathiActiveForTips
        ? SaathiTipCatalog.pendingTip(
            hasShop: shop != null,
            hasProducts: products.isNotEmpty,
            isSeen: store.isTipSeen,
          )
        : null;
    return [
      _sellerHeroHeader(context, l10n),
      if (_simpleMode)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: Text(l10n.voiceSimpleMode),
        ),
      if (!store.isDemo && store.isRefreshing) const LinearProgressIndicator(),
      if (!store.isDemo && store.loadFailed)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Text(l10n.refreshError),
        ),
      const SizedBox(height: 10),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
        decoration: const BoxDecoration(
          color: cream,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          children: [
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4,
              children: [
                SaathiStateBadge(state: _saathiState),
                if (store.ttsService.isAvailable)
                  IconButton(
                    tooltip: l10n.voiceSpokenReplies,
                    onPressed: () {
                      final next = !store.speakReplies;
                      if (!next) {
                        ++_replyGeneration;
                        unawaited(
                          store.ttsService.stop().catchError((Object _) {}),
                        );
                      }
                      unawaited(store.setSpeakReplies(next));
                    },
                    icon: Icon(
                      store.speakReplies
                          ? Icons.volume_up_rounded
                          : Icons.volume_off_rounded,
                    ),
                  ),
                IconButton(
                  tooltip: l10n.saathiHelpTitle,
                  onPressed: () => unawaited(_openCurrentStepHelp()),
                  icon: const Icon(Icons.help_outline_rounded),
                ),
              ],
            ),
            SizedBox(
              height: 148,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    left: 12,
                    child: Transform.scale(
                      scaleX: -1,
                      child: const Icon(
                        Icons.graphic_eq_rounded,
                        color: Color(0xffffd9c8),
                        size: 74,
                      ),
                    ),
                  ),
                  Positioned(
                    right: 12,
                    child: const Icon(
                      Icons.graphic_eq_rounded,
                      color: Color(0xffffd9c8),
                      size: 74,
                    ),
                  ),
                  Container(
                    width: 132,
                    height: 132,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: peach.withValues(alpha: 0.6),
                      border: Border.all(
                        color: const Color(0x55e3a88d),
                        width: 8,
                      ),
                    ),
                    padding: const EdgeInsets.all(8),
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xffdc7952), rustDark],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x338c3d22),
                            blurRadius: 18,
                            offset: Offset(0, 7),
                          ),
                        ],
                      ),
                      child: Semantics(
                        button: true,
                        label: l10n.askStudioTooltip,
                        child: HoldToTalkGesture(
                          onTap: askStudio,
                          onHoldStart: _startHoldToTalk,
                          onHoldEnd: _endHoldToTalk,
                          child: const Center(
                            child: Icon(
                              Icons.mic_rounded,
                              color: Colors.white,
                              size: 49,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              l10n.askYourStudioHeading,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800, fontFamily: 'serif'),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                l10n.sellerVoicePromptHint,
                textAlign: TextAlign.center,
                style: const TextStyle(color: muted, fontSize: 13),
              ),
            ),
            if (_activeTaskProgress != null)
              SaathiTaskChecklistPanel(
                progress: _activeTaskProgress!,
                languageCode: store.languageCode,
                formatPrice: store.formatPrice,
                transcript: _activeTranscript,
                replyText: _activeSaathiReply,
                summaryText: _activeSummaryText,
                onTapStep: (stepKey) => unawaited(_onTapChecklistStep(stepKey)),
                onConfirm: _activePendingConfirmation != null
                    ? () => unawaited(_confirmActiveTask())
                    : null,
                onChange: _activePendingConfirmation != null
                    ? () => unawaited(
                        _onTapChecklistStep(
                          _activeTaskProgress!.steps.contains('price')
                              ? 'price'
                              : _activeTaskProgress!.steps.first,
                        ),
                      )
                    : null,
                onCancel: () => unawaited(_cancelActiveTask()),
              ),
            const SizedBox(height: 10),
            if (!store.isScriptedDemo)
              SaathiSuggestionChips(
                screen: SellerScreenContext.home,
                languageCode: store.languageCode,
                hasShop: shop != null,
                hasProducts: products.isNotEmpty,
                onSelect: _runChip,
              ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _SellerQuickAction(
                    label: addLabel,
                    subtitle: store.languageCode == 'hi'
                        ? 'नया सामान'
                        : 'New item',
                    icon: Icons.add_box_outlined,
                    accent: const Color(0xffffded5),
                    onTap: () =>
                        showSellerEditor(context, store, shop: shop == null),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: _SellerQuickAction(
                    label: l10n.navOrders,
                    subtitle: store.languageCode == 'hi'
                        ? 'ऑर्डर सूची'
                        : 'Order list',
                    icon: Icons.inventory_2_outlined,
                    accent: const Color(0xffe4e3f5),
                    onTap: () => setState(() {
                      tab = 1;
                      _ordersTodayOnly = false;
                    }),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: _SellerQuickAction(
                    label: earningsLabel,
                    subtitle: store.languageCode == 'hi'
                        ? 'हिसाब-किताब'
                        : 'Sales summary',
                    icon: Icons.currency_rupee_rounded,
                    accent: const Color(0xffdceee5),
                    onTap: () =>
                        _openSellerTools(section: SellerToolsSection.earnings),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: _SellerQuickAction(
                    label: photoLabel,
                    subtitle: store.languageCode == 'hi'
                        ? 'उत्पाद फोटो'
                        : 'Product photo',
                    icon: Icons.photo_camera_outlined,
                    accent: const Color(0xffffebce),
                    onTap: () async {
                      if (products.isNotEmpty) {
                        await showSellerPhoto(context, store, products.first);
                      } else {
                        await showSellerEditor(
                          context,
                          store,
                          shop: shop == null,
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 17),
            Row(
              children: [
                Expanded(
                  child: SellerMetricCard(
                    label: l10n.ordersTodayLabel,
                    value: '${today.length}',
                    icon: Icons.shopping_bag_outlined,
                    color: const Color(0xffbd6746),
                    foregroundColor: Colors.white,
                    onTap: () => setState(() {
                      tab = 1;
                      _ordersTodayOnly = true;
                    }),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SellerMetricCard(
                    label: l10n.demoSalesTodayLabel,
                    value: store.formatPrice(sales),
                    icon: Icons.payments_outlined,
                    color: plum,
                    foregroundColor: Colors.white,
                    onTap: () =>
                        _openSellerTools(section: SellerToolsSection.earnings),
                  ),
                ),
              ],
            ),
            if (pendingTip != null) ...[
              const SizedBox(height: 12),
              SaathiContextualTipCard(
                tip: pendingTip,
                languageCode: store.languageCode,
                onGotIt: () => unawaited(store.markTipSeen(pendingTip.id)),
                onExplain: () =>
                    unawaited(_openCurrentStepHelp(markSeenOnAck: true)),
                onSpeakStep: (text) => unawaited(_speak(text)),
              ),
            ],
            const SizedBox(height: 19),
            Row(
              key: _productsSectionKey,
              children: [
                Expanded(
                  child: Text(
                    l10n.myProductsHeading,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontFamily: 'serif',
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => setState(() => tab = 2),
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  label: Text(
                    store.languageCode == 'hi' ? 'सभी देखें' : 'See all',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            if (products.isEmpty) ...[
              Card(
                color: paper,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(l10n.productsEmptySaathi),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.tonal(
                            onPressed: () => showSellerEditor(
                              context,
                              store,
                              shop: shop == null,
                            ),
                            child: Text(addLabel),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => askStudio(
                              prefilledCommand: store.hindi
                                  ? 'नया उत्पाद जोड़ो'
                                  : 'add a new product',
                            ),
                            icon: const Icon(Icons.graphic_eq_rounded),
                            label: Text(l10n.saathiLabel),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ] else
              SizedBox(
                height:
                    170 +
                    (MediaQuery.textScalerOf(context).scale(13) - 13) * 3 +
                    (store.isDemo ? 0 : 23),
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: products.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final item = products[index];
                    return SizedBox(
                      width: 142,
                      child: Material(
                        color: paper,
                        borderRadius: BorderRadius.circular(18),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => showSellerEditor(
                            context,
                            store,
                            shop: false,
                            existingProduct: item,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                height: 104,
                                width: double.infinity,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    ListingPhoto(item, maxLogicalWidth: 142),
                                    if (!store.isDemo &&
                                        (item.moderationStatus ==
                                                ProductModerationStatus
                                                    .pendingReview ||
                                            item.moderationStatus ==
                                                ProductModerationStatus.draft))
                                      Align(
                                        alignment: Alignment.topRight,
                                        child: IconButton.filledTonal(
                                          icon: const Icon(
                                            Icons.add_a_photo_outlined,
                                          ),
                                          tooltip: l10n.productPhoto,
                                          onPressed: () => showSellerPhoto(
                                            context,
                                            store,
                                            item,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(9, 7, 9, 0),
                                child: Text(
                                  store.title(item),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(9, 2, 9, 7),
                                child: Text(
                                  store.formatPrice(item.price),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: rustDark,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              if (!store.isDemo)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                  ),
                                  child: Text(
                                    switch (item.moderationStatus) {
                                      ProductModerationStatus.draft =>
                                        l10n.statusDraft,
                                      ProductModerationStatus.pendingReview =>
                                        l10n.statusPending,
                                      ProductModerationStatus.approved =>
                                        l10n.statusApproved,
                                      ProductModerationStatus.rejected =>
                                        l10n.statusRejected,
                                      ProductModerationStatus.removed =>
                                        l10n.statusRemoved,
                                    },
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    ];
  }

  Widget _sellerHeroHeader(BuildContext context, AppLocalizations l10n) {
    final shop = store.activeShop;
    final artisanName =
        shop?.artisanName ?? store.currentUser?.displayName ?? 'Karigar';
    final shopName = shop?.shopName ?? l10n.navShop;
    final location = [
      shop?.city,
      shop?.state,
    ].where((part) => part != null && part.trim().isNotEmpty).join(', ');

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
      child: SizedBox(
        height: 315,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const CraftPhoto('hero', alignment: Alignment.center),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x6e140d09), Color(0x9c24130d)],
                ),
              ),
            ),
            Positioned(
              top: 14,
              left: 16,
              right: 10,
              child: Row(
                children: [
                  DemoResetLogo(
                    onReset: store.onDemoReset,
                    child: const BolDukaanMark(light: true, size: 40),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.appTitle,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            fontFamily: 'serif',
                            height: 1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'India’s Handmade Marketplace',
                          style: TextStyle(color: Colors.white, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: paper,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 7),
                      child: LanguageMenu(
                        languageCode: store.languageCode,
                        onSelected: store.setLanguageCode,
                        compact: false,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 22,
              top: 91,
              right: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    store.isDemo ? l10n.sellerGreeting : artisanName,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                      fontSize: 29,
                      fontFamily: 'serif',
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    store.languageCode == 'hi'
                        ? 'आपकी दुकान आज बहुत अच्छी चल रही है।'
                        : 'Your shop is having a lovely day.',
                    style: const TextStyle(color: Colors.white, fontSize: 15),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 13,
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                decoration: BoxDecoration(
                  color: paper,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x26000000),
                      blurRadius: 16,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: peach,
                          child: Text(
                            artisanName.isEmpty
                                ? 'K'
                                : artisanName.substring(0, 1).toUpperCase(),
                            style: const TextStyle(
                              color: rustDark,
                              fontFamily: 'serif',
                              fontWeight: FontWeight.w800,
                              fontSize: 24,
                            ),
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      shopName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                        color: ink,
                                      ),
                                    ),
                                  ),
                                  if (shop?.isApproved ?? false) ...[
                                    const SizedBox(width: 4),
                                    const Icon(
                                      Icons.verified,
                                      color: Color(0xff3685d6),
                                      size: 18,
                                    ),
                                  ],
                                ],
                              ),
                              Text(
                                store.languageCode == 'hi'
                                    ? 'हस्तनिर्मित उत्पाद'
                                    : 'Handcrafted products',
                                style: const TextStyle(
                                  color: ink,
                                  fontSize: 13,
                                ),
                              ),
                              if (location.isNotEmpty)
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.location_on_outlined,
                                      size: 15,
                                      color: ink,
                                    ),
                                    const SizedBox(width: 2),
                                    Expanded(
                                      child: Text(
                                        location,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: muted,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Align(
                      alignment: Alignment.centerRight,
                      child: OutlinedButton.icon(
                        onPressed: () => setState(() => tab = 2),
                        icon: const Icon(Icons.open_in_new_rounded, size: 15),
                        label: Text(
                          store.languageCode == 'hi'
                              ? 'मेरी दुकान देखें'
                              : 'Manage my shop',
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: rustDark,
                          side: const BorderSide(color: rust),
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _orders(BuildContext context, AppLocalizations l10n) {
    final now = DateTime.now();
    final orders = _ordersTodayOnly
        ? store.sellerOrderRecords.where((order) {
            final placed = order.placedAt.toLocal();
            return placed.year == now.year &&
                placed.month == now.month &&
                placed.day == now.day;
          }).toList()
        : store.sellerOrderRecords;
    return [
      Text(
        l10n.demoOrdersHeading,
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      const SizedBox(height: 8),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: SaathiStateBadge(state: _saathiState),
      ),
      const SizedBox(height: 8),
      if (!store.isScriptedDemo)
        SaathiSuggestionChips(
          screen: SellerScreenContext.orders,
          languageCode: store.languageCode,
          hasShop: store.activeShop != null,
          hasProducts: store.sellerProducts.isNotEmpty,
          onSelect: _runChip,
        ),
      if (_ordersTodayOnly) ...[
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Chip(label: Text(l10n.todayOrdersFilterActive)),
            TextButton(
              onPressed: () => setState(() => _ordersTodayOnly = false),
              child: Text(l10n.showAllOrdersButton),
            ),
          ],
        ),
      ],
      const SizedBox(height: 12),
      if (orders.isEmpty) ...[
        Text(
          store.isDemo && store.sellerOrders.isEmpty
              ? l10n.sellerOrdersEmpty
              : l10n.ordersEmptySaathi,
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => askStudio(
            prefilledCommand: store.hindi
                ? 'आज कितने ऑर्डर आए?'
                : 'How many orders today?',
          ),
          icon: const Icon(Icons.graphic_eq_rounded),
          label: Text(l10n.askStudioTooltip),
        ),
      ],
      for (var i = 0; i < orders.length; i++)
        Card(
          child: ListTile(
            leading: const Icon(Icons.shopping_bag_outlined),
            title: Text(
              orders[i].items
                  .map(
                    (item) => store.t(item.productTitleEn, item.productTitleHi),
                  )
                  .join(', '),
            ),
            subtitle: Text(
              '${sellerOrderStatus(l10n, orders[i].status)} · ${MaterialLocalizations.of(context).formatShortDate(orders[i].placedAt.toLocal())}',
            ),
            trailing: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(store.formatPrice(orders[i].totalInr)),
                Text(
                  '#${orders[i].shortReference}',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
            onTap: () => showSellerOrder(context, store, orders[i]),
          ),
        ),
    ];
  }

  List<Widget> _shop(BuildContext context, AppLocalizations l10n) => [
    Text(
      store.activeShop?.shopName ?? l10n.navShop,
      style: Theme.of(context).textTheme.headlineMedium,
    ),
    const SizedBox(height: 8),
    Align(
      alignment: AlignmentDirectional.centerStart,
      child: SaathiStateBadge(state: _saathiState),
    ),
    const SizedBox(height: 8),
    if (!store.isScriptedDemo)
      SaathiSuggestionChips(
        screen: SellerScreenContext.shop,
        languageCode: store.languageCode,
        hasShop: store.activeShop != null,
        hasProducts: store.sellerProducts.isNotEmpty,
        onSelect: _runChip,
      ),
    const SizedBox(height: 10),
    if (store.isDemo)
      Text(
        store.isScriptedDemo
            ? l10n.localDemoLabel
            : l10n.samplePotteryDescription,
      ),
    if (store.canReview || store.isScriptedDemo)
      OutlinedButton(
        onPressed: () {
          Future<void> open() async {
            await Navigator.of(context).push<void>(
              adaptiveMarketRoute(
                context,
                (_) => SellerAdminPage(store: store),
              ),
            );
          }

          if (store.isScriptedDemo) {
            unawaited(store.openDemoReview(open));
          } else {
            unawaited(open());
          }
        },
        child: Text(l10n.adminReviews),
      ),
    if (store.activeShop != null) ...[
      OutlinedButton(
        onPressed: () => _openSellerTools(),
        child: Text(l10n.openSellerTools),
      ),
      OutlinedButton(
        onPressed: () => showSellerShopEditor(context, store),
        child: Text(l10n.editShopTitle),
      ),
    ],
    if (!store.isDemo &&
        (store.activeShop == null ||
            store.activeShop?.approvalStatus == SellerApprovalStatus.rejected ||
            (store.activeShop?.approvalStatus == SellerApprovalStatus.pending &&
                store.activeShop?.verificationSubmittedAt == null)))
      OutlinedButton(
        onPressed: () => showSellerOnboarding(
          context,
          store,
          speakPrompts: store.speakReplies && store.ttsService.isAvailable,
        ),
        child: Text(l10n.sellerVerification),
      ),
    if (!store.isDemo && store.activeShop != null) ...[
      const SizedBox(height: 6),
      Text(switch (store.activeShop!.approvalStatus) {
        SellerApprovalStatus.pending => l10n.statusPending,
        SellerApprovalStatus.approved => l10n.statusApproved,
        SellerApprovalStatus.rejected => l10n.statusRejected,
        SellerApprovalStatus.suspended => l10n.statusSuspended,
      }, style: Theme.of(context).textTheme.titleMedium),
      Text(verificationExplanation(l10n, store.activeShop)),
    ],
    SwitchListTile(
      title: Text(
        store.languageCode.startsWith('hi')
            ? 'सुझाव छिपाएँ'
            : store.languageCode.startsWith('mr')
            ? 'सूचना लपवा'
            : 'Hide tips',
      ),
      value: store.hideTips,
      onChanged: (value) => unawaited(store.setHideTips(value)),
    ),
    if (store.ttsService.isAvailable)
      SwitchListTile(
        title: Text(l10n.voiceSpokenReplies),
        value: store.speakReplies,
        onChanged: _voiceBusy
            ? null
            : (value) => unawaited(store.setSpeakReplies(value)),
      ),
    if (!store.isDemo) ...[
      SwitchListTile(
        title: Text(l10n.voiceHandsFree),
        value:
            _handsFree &&
            LanguageCapabilities.supportsVoiceCapture(store.languageCode),
        onChanged:
            _voiceBusy ||
                !LanguageCapabilities.supportsVoiceCapture(store.languageCode)
            ? null
            : (value) => setState(() => _handsFree = value),
      ),
    ],
    const SizedBox(height: 18),
    FilledButton.icon(
      onPressed: () => store.switchTo(Experience.buyer),
      icon: const Icon(Icons.explore_outlined),
      label: Text(l10n.openMarketplaceButton),
    ),
    if (!store.isDemo)
      OutlinedButton(
        onPressed: () => _signOut(l10n),
        child: Text(l10n.signOut),
      ),
    if (widget.onUseAccount != null)
      TextButton(onPressed: widget.onUseAccount, child: Text(l10n.useAccount)),
    if (widget.onContinueInDemo != null)
      TextButton(
        onPressed: widget.onContinueInDemo,
        child: Text(l10n.continueInDemo),
      ),
  ];

  Future<void> _signOut(AppLocalizations l10n) async {
    try {
      await store.signOut();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.authError)));
      }
    }
  }
}

class _SellerQuickAction extends StatelessWidget {
  const _SellerQuickAction({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: paper,
    borderRadius: BorderRadius.circular(19),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(19),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 9, 4, 8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 43,
              height: 43,
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(icon, color: rustDark, size: 25),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 1),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 9, color: muted),
            ),
          ],
        ),
      ),
    ),
  );
}
