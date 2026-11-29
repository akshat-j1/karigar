import 'dart:async';

import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/contracts/contracts.dart';
import '../../core/localization/language_capabilities.dart';
import '../../core/localization/localized_labels.dart';
import '../../core/market_store.dart';
import '../../core/theme/design.dart';
import '../../core/widgets/voice_sheet.dart';
import 'seller_metric_card.dart';
import 'seller_editor.dart';
import 'seller_admin_page.dart';
import 'seller_business_page.dart';
import 'seller_order_dialog.dart';
import 'seller_onboarding.dart';
import 'seller_photo_dialog.dart';
import 'seller_voice_confirmation.dart';

class SellerHome extends StatefulWidget {
  const SellerHome({super.key, required this.store, this.onUseAccount});
  final MarketStore store;
  final VoidCallback? onUseAccount;

  @override
  State<SellerHome> createState() => _SellerHomeState();
}

class _SellerHomeState extends State<SellerHome> {
  int tab = 0;

  MarketStore get store => widget.store;

  bool _voiceBusy = false;
  bool _simpleMode = false;
  bool _speakReplies = false;
  bool _handsFree = false;
  int _replyGeneration = 0;
  final _scroll = ScrollController();
  late int _lastMarketVersion;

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
    widget.store.removeListener(_onStoreChanged);
    ++_replyGeneration;
    _scroll.dispose();
    unawaited(store.ttsService.stop().catchError((Object _) {}));
    super.dispose();
  }

  Future<void> askStudio() async {
    if (_voiceBusy) return;
    final l10n = AppLocalizations.of(context)!;
    const limits = VoiceSessionConfig();
    setState(() => _voiceBusy = true);
    var failures = 0;
    var idleTurns = 0;
    String? clarify;
    String? continuation;
    VoiceRevision? edit;
    var hint = l10n.sellerVoicePromptHint;
    var errorFallback = l10n.voiceTryTyped;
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
        final input =
            revision?.transcript ??
            await openVoiceSheet(
              context,
              speechService: store.speechCapture,
              languageCode: store.languageCode,
              hint: hint,
              usesProviderCheck: !store.isDemo,
              onCaptureFailure: () => failures++,
              config: VoiceSessionConfig(handsFreeEnabled: automatic),
            );
        edit = null;
        if (!mounted || input == null) return;
        final response = await store.askSellerStudio(
          input,
          clarifyToken: clarify,
          conversationToken: continuation,
          replaceTranscript: revision?.replaceTranscript ?? false,
        );
        if (!mounted) return;
        if (response.isSimpleMode || response.isSimulated && !store.isDemo) {
          setState(() => _simpleMode = true);
        }
        if (response.kind == VoiceResponseKind.retry) {
          await _reply(l10n.voiceTryTyped);
          return;
        }
        if (response.clarification case final question?) {
          clarify = question.clarifyToken;
          continuation = response.conversationToken;
          hint = l10n.voiceClarify(voiceFieldLabel(l10n, question.field));
          await _speak(hint);
          continue;
        }
        if (response.confirmation case final confirmation?
            when !response.isSimulated) {
          final decision = await reviewVoiceAction(context, response, input);
          if (!mounted) return;
          if (decision is VoiceRevision || decision == VoiceEdit.speak) {
            clarify = null;
            continuation = response.conversationToken;
            edit = decision is VoiceRevision ? decision : null;
            hint = l10n.voiceSpeakCorrection;
            continue;
          }
          await store.confirmSellerVoice(
            confirmation.pendingActionId,
            confirmed: decision == true,
          );
          if (mounted && decision == true) {
            await _reply(
              response.sellerIntent == SellerIntent.createShop ||
                      response.sellerIntent == SellerIntent.createProduct
                  ? l10n.voiceSavedForReview
                  : l10n.voiceBusinessSaved,
            );
          }
          return;
        }
        switch (response.action) {
          case VoiceActionType.navigateToOrders:
            setState(() => tab = 1);
            return;
          case VoiceActionType.navigateToSaved:
            await store.openSavedListings();
            return;
          case VoiceActionType.openProductDraft:
            setState(() => tab = 0);
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && _scroll.hasClients) {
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
            return;
          default:
<<<<<<< HEAD
            if (response.kind == VoiceResponseKind.cancelled) {
              clarify = null;
              continuation = null;
              await _reply(l10n.voiceDraftCancelled);
              return;
            }
            final known =
                response.intentName == 'todayOrders' ||
                response.intentName == 'todayEarnings' ||
                response.intentName == 'monthlySales';
=======
            final known =
                response.intentName == 'todayOrders' ||
                response.intentName == 'todayEarnings';
>>>>>>> origin/main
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
<<<<<<< HEAD
                : response.intentName == 'monthlySales'
                ? await store.voiceMonthlySales(DateTime.now())
=======
>>>>>>> origin/main
                : 0;
            if (!mounted) return;
            final message = switch (response.intentName) {
              'todayOrders' => l10n.sellerTodayOrdersReply(count),
              'todayEarnings' => l10n.voiceEarnings(store.formatPrice(sales)),
<<<<<<< HEAD
              'monthlySales' => l10n.voiceMonthlySales(
                store.formatPrice(sales),
              ),
=======
>>>>>>> origin/main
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
            await _speak(message);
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
      if (mounted) setState(() => _voiceBusy = false);
    }
  }

  Future<void> _speak(String message) async {
    if (!_speakReplies ||
        !LanguageCapabilities.supportsTextToSpeech(store.languageCode)) {
      return;
    }
    final generation = ++_replyGeneration;
    try {
      await store.speechCapture.cancel();
      if (!mounted || generation != _replyGeneration) return;
      await store.ttsService.speak(message, languageCode: store.languageCode);
      if (_handsFree && store.ttsService.isAvailable) {
        await Future<void>.delayed(const VoiceSessionConfig().echoTailDelay);
      }
    } catch (_) {
      // The exact same response stays available as text.
    }
  }

  Future<void> _reply(String message) async {
    // Open the text card immediately. The microphone sheet has already closed.
    unawaited(_speak(message));
    await showReply(message);
    ++_replyGeneration;
    await store.ttsService.stop().catchError((Object _) {});
  }

  Future<void> showReply(String message) {
    final l10n = AppLocalizations.of(context)!;
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.graphic_eq),
        title: Text(l10n.studioAssistantTitle),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.doneButton),
          ),
        ],
      ),
    );
  }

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
            key: PageStorageKey(tab),
<<<<<<< HEAD
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            children: [
              MarketBrandHeader(
                title: l10n.appTitle,
                subtitle: l10n.sellerStudioSubtitle,
                badge: store.isDemo ? l10n.localDemoLabel : null,
                actions: [
                  if (!store.isDemo)
                    IconButton(
                      onPressed: store.isRefreshing ? null : store.refresh,
                      tooltip: l10n.refreshButton,
                      icon: const Icon(Icons.refresh),
                    ),
                  LanguageMenu(
                    languageCode: store.languageCode,
                    onSelected: store.setLanguageCode,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (_simpleMode) Text(l10n.voiceSimpleMode),
              if (!store.isDemo && store.isRefreshing)
                const LinearProgressIndicator(),
              if (!store.isDemo && store.loadFailed) Text(l10n.refreshError),
              ...switch (tab) {
                0 => _dashboard(context, l10n),
                1 => _orders(context, l10n),
                _ => _shop(context, l10n),
              },
=======
            padding: EdgeInsets.zero,
            children: [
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
>>>>>>> origin/main
            ],
          ),
        ),
      ),
<<<<<<< HEAD
      floatingActionButton: tab == 0
          ? null
          : FloatingActionButton(
              onPressed: askStudio,
              tooltip: l10n.askStudioTooltip,
              child: const Icon(Icons.mic),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (index) => setState(() => tab = index),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            label: l10n.navHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.inventory_2_outlined),
            label: l10n.navOrders,
          ),
          NavigationDestination(
            icon: const Icon(Icons.storefront_outlined),
            label: l10n.navShop,
=======
      bottomNavigationBar: MarketBottomBar(
        voiceTooltip: l10n.askStudioTooltip,
        onVoice: askStudio,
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
>>>>>>> origin/main
          ),
        ],
      ),
    );
  }

<<<<<<< HEAD
  List<Widget> _dashboard(BuildContext context, AppLocalizations l10n) {
    final today = store.ordersOn(DateTime.now());
    final sales = store.cachedEarningsToday(DateTime.now());
    return [
      ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            const Positioned.fill(child: CraftPhoto('hero')),
            const Positioned.fill(child: ColoredBox(color: Color(0x9d27170f))),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    store.isDemo
                        ? l10n.sellerGreeting
                        : store.activeShop?.artisanName ??
                              l10n.sellerStudioSubtitle,
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(color: Colors.white, fontFamily: 'serif'),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    store.activeShop?.shopName ?? l10n.navShop,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  if (store.isDemo)
                    Text(
                      l10n.sampleShopLabel,
                      style: const TextStyle(color: Color(0xffffdfc4)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      Center(
        child: DecoratedBox(
          decoration: const BoxDecoration(color: sand, shape: BoxShape.circle),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: IconButton.filled(
              onPressed: askStudio,
              tooltip: l10n.askStudioTooltip,
              style: IconButton.styleFrom(fixedSize: const Size.square(72)),
              icon: const Icon(Icons.mic, size: 34),
            ),
          ),
        ),
      ),
      const SizedBox(height: 8),
      Text(
        l10n.askYourStudioHeading,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 4),
      Text(
        l10n.sellerVoicePromptHint,
        textAlign: TextAlign.center,
        style: const TextStyle(color: muted),
      ),
      const SizedBox(height: 18),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: SellerMetricCard(
              label: l10n.ordersTodayLabel,
              value: '${today.length}',
              icon: Icons.inventory_2_outlined,
              color: sand,
              onTap: () => setState(() => tab = 1),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SellerMetricCard(
              label: l10n.demoSalesTodayLabel,
              value: store.formatPrice(sales),
              icon: Icons.payments_outlined,
              color: sage,
            ),
          ),
        ],
      ),
      const SizedBox(height: 20),
      Text(
        l10n.myProductsHeading,
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      if (!store.isDemo)
        FilledButton.icon(
          onPressed:
              store.isRefreshing || store.loadFailed && store.activeShop == null
              ? null
              : () => showSellerEditor(
                  context,
                  store,
                  shop: store.activeShop == null,
                ),
          icon: const Icon(Icons.add),
          label: Text(
            store.activeShop == null ? l10n.createShop : l10n.createProduct,
          ),
        ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final item in store.sellerProducts)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: SizedBox(
                    width: 140,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: ColoredBox(
                        color: paper,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              height: store.isDemo ? 96 : 120,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  ListingPhoto(item, maxLogicalWidth: 140),
                                  if (!store.isDemo &&
                                      (item.moderationStatus ==
                                              ProductModerationStatus
                                                  .pendingReview ||
                                          item.moderationStatus ==
                                              ProductModerationStatus.draft))
                                    Align(
                                      alignment: Alignment.topRight,
                                      child: IconButton.filled(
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
                              padding: const EdgeInsets.all(8),
                              child: Text(
                                store.title(item),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (!store.isDemo)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                                child: Text(switch (item.moderationStatus) {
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
                                }),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ];
=======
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
    final addLabel = store.languageCode == 'hi'
        ? 'उत्पाद जोड़ें'
        : 'Add Product';
    final earningsLabel = store.languageCode == 'hi' ? 'कमाई' : 'Earnings';
    final photoLabel = store.languageCode == 'hi' ? 'फोटो लें' : 'Take Photo';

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
                      child: IconButton(
                        onPressed: askStudio,
                        tooltip: l10n.askStudioTooltip,
                        color: Colors.white,
                        icon: const Icon(Icons.mic_rounded, size: 49),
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
            const SizedBox(height: 17),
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
                    onTap: () => setState(() => tab = 1),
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
                    onTap: () => showDialog<void>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        title: Text(earningsLabel),
                        content: Text(
                          '${l10n.ordersTodayLabel}: ${today.length}\n${l10n.demoSalesTodayLabel}: ${store.formatPrice(sales)}',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dialogContext),
                            child: Text(l10n.doneButton),
                          ),
                        ],
                      ),
                    ),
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
                    onTap: () => setState(() => tab = 1),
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
                    onTap: () => showDialog<void>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        title: Text(earningsLabel),
                        content: Text(store.formatPrice(sales)),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dialogContext),
                            child: Text(l10n.doneButton),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 19),
            Row(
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
            SizedBox(
              height: 170,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: products.length,
                separatorBuilder: (context, index) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final item = products[index];
                  return SizedBox(
                    width: 142,
                    child: Material(
                      color: paper,
                      borderRadius: BorderRadius.circular(18),
                      clipBehavior: Clip.antiAlias,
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
                                      onPressed: () =>
                                          showSellerPhoto(context, store, item),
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
                              style: const TextStyle(
                                color: rustDark,
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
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
                  const BolDukaanMark(light: true, size: 40),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bol Dukaan',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            fontFamily: 'serif',
                            height: 1,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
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
                    l10n.sellerGreeting,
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
>>>>>>> origin/main
  }

  List<Widget> _orders(BuildContext context, AppLocalizations l10n) => [
    Text(
      l10n.demoOrdersHeading,
      style: Theme.of(context).textTheme.headlineMedium,
    ),
    const SizedBox(height: 12),
    if (store.sellerOrders.isEmpty) Text(l10n.sellerOrdersEmpty),
    if (!store.isDemo)
      for (final order in store.sellerOrderRecords)
        Card(
          child: ListTile(
            title: Text(
              order.items
                  .map(
                    (item) => store.t(item.productTitleEn, item.productTitleHi),
                  )
                  .join(', '),
            ),
            subtitle: Text(sellerOrderStatus(l10n, order.status)),
            trailing: Text(store.formatPrice(order.totalInr)),
            onTap: () => showSellerOrder(context, store, order),
          ),
        ),
    if (store.isDemo)
      for (final order in store.sellerOrders)
        Card(
          child: ListTile(
            leading: const Icon(Icons.shopping_bag_outlined),
            title: Text(
              store.t(order.item.productTitleEn, order.item.productTitleHi),
            ),
            subtitle: Text(
              MaterialLocalizations.of(context)
                  .formatShortDate(order.placedAt.toLocal()),
            ),
            trailing: Text(store.formatPrice(order.totalInr)),
          ),
        ),
  ];

  List<Widget> _shop(BuildContext context, AppLocalizations l10n) => [
    Text(
      store.activeShop?.shopName ?? l10n.navShop,
      style: Theme.of(context).textTheme.headlineMedium,
    ),
    const SizedBox(height: 8),
    if (store.isDemo) Text(l10n.samplePotteryDescription),
    if (store.canReview)
      OutlinedButton(
        onPressed: () => Navigator.of(context).push<void>(
          adaptiveMarketRoute(context, (_) => SellerAdminPage(store: store)),
        ),
        child: Text(l10n.adminReviews),
      ),
    if (!store.isDemo && store.activeShop != null)
      OutlinedButton(
        onPressed: () => Navigator.of(context).push<void>(
          adaptiveMarketRoute(context, (_) => SellerBusinessPage(store: store)),
        ),
        child: Text(l10n.openSellerTools),
      ),
    if (!store.isDemo &&
        (store.activeShop == null ||
            store.activeShop?.approvalStatus == SellerApprovalStatus.rejected ||
            (store.activeShop?.approvalStatus == SellerApprovalStatus.pending &&
                store.activeShop?.verificationSubmittedAt == null)))
      OutlinedButton(
        onPressed: () => showSellerOnboarding(
          context,
          store,
          speakPrompts:
              _speakReplies &&
              LanguageCapabilities.supportsTextToSpeech(store.languageCode),
        ),
        child: Text(l10n.sellerVerification),
      ),
    if (store.activeShop?.reviewOutcomeReason case final String reason)
      Text(reason),
    if (!store.isDemo)
      if (store.activeShop case final shop?)
        Text(switch (shop.approvalStatus) {
          SellerApprovalStatus.pending => l10n.statusPending,
          SellerApprovalStatus.approved => l10n.statusApproved,
          SellerApprovalStatus.rejected => l10n.statusRejected,
          SellerApprovalStatus.suspended => l10n.statusSuspended,
        }),
    if (!store.isDemo) ...[
      SwitchListTile(
        title: Text(l10n.voiceSpokenReplies),
        value:
            _speakReplies &&
            LanguageCapabilities.supportsTextToSpeech(store.languageCode),
        onChanged:
            _voiceBusy ||
                !LanguageCapabilities.supportsTextToSpeech(store.languageCode)
            ? null
            : (value) => setState(() => _speakReplies = value),
      ),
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
<<<<<<< HEAD
=======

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
>>>>>>> origin/main
