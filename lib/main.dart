import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'src/core/config/app_config.dart';
import 'src/core/contracts/contracts.dart';
import 'src/core/localization/language_capabilities.dart';
import 'src/core/market_store.dart';
import 'src/core/theme/design.dart';
import 'src/features/auth/email_auth_page.dart';
import 'src/features/backend/local/local_auth_repository.dart';
import 'src/features/backend/local/local_cart_repository.dart';
import 'src/features/backend/local/local_order_repository.dart';
import 'src/features/backend/local/seed_data.dart';
import 'src/features/backend/supabase/supabase_auth_repository.dart';
import 'src/features/backend/supabase/product_media_upload.dart';
import 'src/features/backend/supabase/supabase_cart_repository.dart';
import 'src/features/backend/supabase/supabase_catalog_repository.dart';
import 'src/features/backend/supabase/supabase_order_repository.dart';
import 'src/features/backend/supabase/supabase_seller_repository.dart';
import 'src/features/backend/supabase/supabase_seller_tools_repository.dart';
import 'src/features/backend/supabase/supabase_social_repository.dart';
import 'src/features/buyer/buyer_home.dart';
import 'src/features/backend/voice/device_speech_service.dart';
import 'src/features/backend/voice/device_text_to_speech.dart';
import 'src/features/backend/voice/fallback_text_to_speech.dart';
import 'src/features/backend/voice/local_voice_assistant.dart';
import 'src/features/backend/voice/recorded_speech_service.dart';
import 'src/features/backend/voice/sarvam_text_to_speech.dart';
import 'src/features/backend/voice/scripted_demo_assistant.dart';
import 'src/features/backend/voice/supabase_voice_assistant.dart';
import 'src/features/backend/voice/supabase_voice_transport.dart';
import 'src/features/seller/seller_home.dart';

Future<void> main() => runKarigar();

Future<SupabaseClient> _connectBackend(AppConfig config) async {
  final supabase = await Supabase.initialize(
    url: config.supabaseUrl.trim(),
    publishableKey: config.supabaseAnonKey.trim(),
    debug: false,
  );
  return supabase.client;
}

Future<void> runKarigar({
  AppConfig config = const AppConfig.environment(),
  Future<SupabaseClient> Function(AppConfig) connectBackend = _connectBackend,
}) async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  SupabaseClient? client;
  if (!config.isDemo) {
    try {
      client = await connectBackend(config);
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Supabase startup failed (${error.runtimeType})');
      }
    }
  }
  runApp(_KarigarSession(preferences: preferences, client: client));
}

class _KarigarSession extends StatefulWidget {
  const _KarigarSession({required this.preferences, required this.client});

  final SharedPreferences preferences;
  final SupabaseClient? client;

  @override
  State<_KarigarSession> createState() => _KarigarSessionState();
}

class _KarigarSessionState extends State<_KarigarSession> {
  static const _demoSessionKey = 'continueInDemoMode';
  final _deviceTts = DeviceTextToSpeech();
  late MarketStore _store;

  @override
  void initState() {
    super.initState();
    _store = _makeStore(widget.preferences.getBool(_demoSessionKey) ?? false);
    _applyOrientation(_store.isScriptedDemo);
    // The marketplace is the default entry point. Sellers can open their
    // dashboard from the Creator Hub in the buyer navigation bar.
    if (_store.isDemo && widget.preferences.getString('mode') == null) {
      unawaited(
        _store.switchTo(
          _store.isScriptedDemo ? Experience.seller : Experience.buyer,
        ),
      );
    }
  }

  MarketStore _makeStore(bool demo) {
    final client = widget.client;
    final preferences = widget.preferences;
    if (demo) {
      late final MarketStore demoStore;
      final remoteDemoSeller =
          client?.auth.currentUser?.email ==
          'demo-seller-fresh@demo.karigar.example.com';
      final assistant = ScriptedDemoAssistant(
        loadScript: DemoScriptLine.load,
        fallback: client != null && remoteDemoSeller
            ? SupabaseVoiceAssistant(SupabaseVoiceTransport(client))
            : const LocalVoiceAssistant(),
        commit: (action, slots) => demoStore.commitDemoVoice(action, slots),
        findKulhad: () => demoStore.sellerProducts
            .where((item) => item.en == 'Clay kulhad')
            .firstOrNull,
        ordersToday: () {
          final now = DateTime.now().toLocal();
          return demoStore.sellerOrders.where((line) {
            final date = line.placedAt.toLocal();
            return date.year == now.year &&
                date.month == now.month &&
                date.day == now.day;
          }).toList();
        },
      );
      demoStore = MarketStore(
        preferences,
        isScriptedDemo: true,
        onDemoReset: () => unawaited(_switch(true)),
        authRepository: LocalAuthRepository(initialUser: recordingSeller),
        orderRepository: LocalOrderRepository(null),
        cartRepository: LocalCartRepository(),
        voiceAssistant: assistant,
        ttsService: FallbackTextToSpeech(device: _deviceTts),
      );
      return demoStore;
    }
    if (client == null) {
      return MarketStore(
        preferences,
        ttsService: FallbackTextToSpeech(device: _deviceTts),
      );
    }
    final catalog = SupabaseCatalogRepository(client);
    final voiceTransport = SupabaseVoiceTransport(client);
    return MarketStore(
      preferences,
      isDemo: false,
      authRepository: SupabaseAuthRepository(client),
      sellerRepository: SupabaseSellerRepository(client),
      sellerToolsRepository: SupabaseSellerToolsRepository(client),
      catalogRepository: catalog,
      productPhotoRepository: SupabaseProductMediaUpload(client),
      cartRepository: SupabaseCartRepository(client, catalog),
      orderRepository: SupabaseOrderRepository(client, preferences),
      socialRepository: SupabaseSocialRepository(client),
      voiceAssistant: SupabaseVoiceAssistant(voiceTransport),
      speechCapture: RecordedSpeechService(
        SupabaseAudioTranscription(voiceTransport),
        DeviceSpeechService(),
      ),
      ttsService: FallbackTextToSpeech(
        primary: SarvamTextToSpeech(voiceTransport),
        device: _deviceTts,
      ),
    );
  }

  void _applyOrientation(bool demo) {
    if (kIsWeb ||
        !const {
          TargetPlatform.android,
          TargetPlatform.iOS,
        }.contains(defaultTargetPlatform)) {
      return;
    }
    unawaited(
      SystemChrome.setPreferredOrientations(
        demo ? [DeviceOrientation.portraitUp] : [],
      ),
    );
  }

  Future<void> _switch(bool demo) async {
    await widget.preferences.setBool(_demoSessionKey, demo);
    if (!mounted) return;
    setState(() {
      _store.dispose();
      _store = _makeStore(demo);
      if (demo) unawaited(_store.switchTo(Experience.seller));
    });
    _applyOrientation(demo);
  }

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => KarigarApp(
    key: ValueKey(_store),
    store: _store,
    onContinueInDemo: () => unawaited(_switch(true)),
    onUseAccount: widget.client == null
        ? null
        : () => unawaited(_switch(false)),
  );
}

class KarigarApp extends StatefulWidget {
  const KarigarApp({
    super.key,
    required this.store,
    this.onContinueInDemo,
    this.onUseAccount,
  });
  final MarketStore store;
  final VoidCallback? onContinueInDemo;
  final VoidCallback? onUseAccount;

  @override
  State<KarigarApp> createState() => _KarigarAppState();
}

typedef _AppShellState = ({
  bool isDemo,
  String? userId,
  String languageCode,
  Experience? experience,
  Experience? homeExperience,
});

class _KarigarAppState extends State<KarigarApp> {
  late _AppShellState _shell;

  static _AppShellState _readShell(MarketStore store) => (
    isDemo: store.isDemo,
    userId: store.currentUser?.id,
    languageCode: store.languageCode,
    experience: store.experience,
    homeExperience: store.homeExperience,
  );

  @override
  void initState() {
    super.initState();
    _shell = _readShell(widget.store);
    widget.store.addListener(_onStoreChanged);
  }

  @override
  void didUpdateWidget(covariant KarigarApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.store != widget.store) {
      oldWidget.store.removeListener(_onStoreChanged);
      _shell = _readShell(widget.store);
      widget.store.addListener(_onStoreChanged);
    }
  }

  void _onStoreChanged() {
    if (!mounted) return;
    final next = _readShell(widget.store);
    if (next == _shell) return;
    setState(() => _shell = next);
  }

  @override
  void dispose() {
    widget.store.removeListener(_onStoreChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return MaterialApp(
      key: ValueKey(store.currentUser?.id),
      debugShowCheckedModeBanner: false,
      title: lookupAppLocalizations(store.locale).appTitle,
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      theme: marketTheme(),
      locale: store.locale,
      supportedLocales: LanguageCapabilities.supportedUiLocales,
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      localeResolutionCallback: (locale, supportedLocales) =>
          LanguageCapabilities.resolveSupportedLocale(locale?.languageCode),
      home: switch ((store.isDemo, store.currentUser, store.homeExperience)) {
        (false, null, _) => EmailAuthPage(
          store: store,
          onContinueInDemo: widget.onContinueInDemo,
        ),
        (_, _, Experience.buyer) => BuyerHome(
          store: store,
          onUseAccount: store.isDemo ? widget.onUseAccount : null,
          onContinueInDemo: store.isScriptedDemo
              ? null
              : widget.onContinueInDemo,
        ),
        (_, _, Experience.seller) => SellerHome(
          store: store,
          onUseAccount: store.isDemo ? widget.onUseAccount : null,
          onContinueInDemo: store.isScriptedDemo
              ? null
              : widget.onContinueInDemo,
        ),
        _ => Welcome(store: store, onUseAccount: widget.onUseAccount),
      },
    );
  }
}

class Welcome extends StatelessWidget {
  const Welcome({super.key, required this.store, this.onUseAccount});
  final MarketStore store;
  final VoidCallback? onUseAccount;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            Row(
              children: [
                const BolDukaanMark(),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.appTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                LanguageMenu(
                  languageCode: store.languageCode,
                  onSelected: store.setLanguageCode,
                ),
              ],
            ),
            const SizedBox(height: 24),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.hero),
              child: const AspectRatio(
                aspectRatio: 1.30,
                child: CraftPhoto('hero'),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              l10n.welcomeHeadline,
              style: Theme.of(context).textTheme.headlineLarge
                  ?.copyWith(fontFamily: 'serif', fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.welcomeSubtitle,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: muted),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => store.switchTo(Experience.buyer),
              icon: const Icon(Icons.explore_outlined),
              label: Text(l10n.exploreButton),
            ),
            OutlinedButton.icon(
              onPressed: () => store.switchTo(Experience.seller),
              icon: const Icon(Icons.storefront_outlined),
              label: Text(l10n.sellButton),
            ),
            const SizedBox(height: 10),
            if (store.isDemo)
              Center(
                child: Text(
                  l10n.localDemoLabel,
                  style: const TextStyle(color: muted),
                ),
              ),
            if (onUseAccount != null)
              TextButton(onPressed: onUseAccount, child: Text(l10n.useAccount)),
          ],
        ),
      ),
    );
  }
}
