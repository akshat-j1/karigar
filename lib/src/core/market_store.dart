import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/backend/local/local_auth_repository.dart';
import '../features/backend/local/local_cart_repository.dart';
import '../features/backend/local/local_catalog_repository.dart';
import '../features/backend/local/local_order_repository.dart';
import '../features/backend/local/local_preferences_repository.dart';
import '../features/backend/local/local_seller_repository.dart';
import '../features/backend/local/seed_data.dart';
import '../features/backend/voice/device_speech_service.dart';
import '../features/backend/voice/local_voice_assistant.dart';
import '../features/backend/voice/noop_tts_service.dart';
import 'contracts/contracts.dart';
import 'localization/language_capabilities.dart';
import 'repositories/repositories.dart';

/// Shared application state coordinator bridging UI screens and repositories.
///
/// Mode preference ([experience]) is kept strictly separate from seller
/// authorization ([activeShop]?.isApproved).
class MarketStore extends ChangeNotifier {
  MarketStore(
    SharedPreferences prefs, {
    this.isDemo = true,
    PreferencesRepository? preferencesRepository,
    AuthRepository? authRepository,
    SellerRepository? sellerRepository,
    CatalogRepository? catalogRepository,
    CartRepository? cartRepository,
    OrderRepository? orderRepository,
    VoiceAssistantService? voiceAssistant,
    SpeechCaptureService? speechCapture,
    TextToSpeechService? ttsService,
  }) : _preferences =
           preferencesRepository ?? LocalPreferencesRepository(prefs),
       _auth = authRepository ?? LocalAuthRepository(),
       _sellers = sellerRepository ?? LocalSellerRepository(),
       _cartRepository = cartRepository ?? LocalCartRepository(),
       _orders = orderRepository ?? LocalOrderRepository(prefs),
       voiceAssistant = voiceAssistant ?? const LocalVoiceAssistant(),
       speechCapture = speechCapture ?? DeviceSpeechService(),
       ttsService = ttsService ?? const NoopTextToSpeechService() {
    _catalog =
        catalogRepository ?? LocalCatalogRepository(preferences: _preferences);
    hindi = _preferences.isHindi;
    experience = _preferences.selectedExperience;
    _saved.addAll(_preferences.savedProductIds);
    _cart = _cartRepository.cachedCart;
  }

  static const sellerName = demoSellerShopName;
  final bool isDemo;

  final PreferencesRepository _preferences;
  final AuthRepository _auth;
  final SellerRepository _sellers;
  late final CatalogRepository _catalog;
  final CartRepository _cartRepository;
  final OrderRepository _orders;

  final VoiceAssistantService voiceAssistant;
  final SpeechCaptureService speechCapture;
  final TextToSpeechService ttsService;

  final Set<String> _saved = {};
  late Cart _cart;
  late bool hindi;
  Experience? experience;
  bool isSavingOrder = false;
  String? lastError;

  String get languageCode => hindi ? 'hi' : 'en';
  Locale get locale =>
      LanguageCapabilities.resolveSupportedLocale(languageCode);
  LanguageOption get languageCapabilities =>
      LanguageCapabilities.optionFor(languageCode);

  UserAccount? get currentUser => _auth.currentUser;
  List<Product> get publicCatalog => _catalog.currentPublicCatalog;
  Cart get cart => _cart;

  String t(String en, String hi) => localize(hindi, en, hi);
  String title(Product item) => t(item.en, item.hi);
  String formatPrice(int amount) => rupees(amount, languageCode: languageCode);

  String formatOrderDate(DateTime date) {
    final local = date.toLocal();
    try {
      return DateFormat.yMd(languageCode == 'hi' ? 'hi_IN' : 'en_IN')
          .format(local);
    } catch (_) {
      return '${local.day}/${local.month}/${local.year}';
    }
  }

  bool isSaved(Product item) => _saved.contains(item.id);

  /// Seller orders formatted for the Seller Studio demo view.
  List<DemoOrder> get sellerOrders {
    final list = <DemoOrder>[];
    for (final order in _orders.cachedOrders.reversed) {
      if (order.shopName != sellerName) continue;
      for (final item in order.items) {
        final product = _catalog.currentPublicCatalog
            .where((entry) => entry.id == item.productId)
            .firstOrNull;
        if (product != null) {
          list.add(
            DemoOrder(
              product,
              order.placedAt,
              quantity: item.quantity,
              status: order.status,
              paymentStatus: order.paymentStatus,
            ),
          );
        }
      }
    }
    return list;
  }

  List<DemoOrder> ordersOn(DateTime date) => sellerOrders.where((order) {
    final day = order.placedAt.toLocal();
    return day.year == date.year &&
        day.month == date.month &&
        day.day == date.day;
  }).toList();

  Future<SellerShop?> loadDemoSellerShop() =>
      _sellers.getShopById(demoSellerShopId);

  Future<void> setLanguage(bool value) async {
    hindi = value;
    await _preferences.setHindi(value);
    await _auth.updateLanguagePreference(languageCode);
    notifyListeners();
  }

  Future<void> switchTo(Experience value) async {
    experience = value;
    await _preferences.setSelectedExperience(value);
    notifyListeners();
  }

  Future<void> toggleSaved(Product item) async {
    if (!_saved.remove(item.id)) {
      _saved.add(item.id);
    }
    await _preferences.setSavedProductIds(_saved.toList());
    notifyListeners();
  }

  Future<void> addToCart(Product item, {int quantity = 1}) async {
    final userId = currentUser?.id ?? demoBuyerUserId;
    _cart = await _cartRepository.saveCart(
      userId,
      _cart.addItem(item, quantity: quantity),
    );
    notifyListeners();
  }

  Future<void> checkout(Product item, {DateTime? now}) async {
    isSavingOrder = true;
    lastError = null;
    notifyListeners();
    try {
      final userId = currentUser?.id ?? demoBuyerUserId;
      await _orders.placeSingleProductOrder(
        buyerUserId: userId,
        product: item,
        now: now,
      );
    } catch (error) {
      lastError = error.toString();
      rethrow;
    } finally {
      isSavingOrder = false;
      notifyListeners();
    }
  }

  Future<VoiceResponse> askSellerStudio(
    String input, {
    VoiceInputSource source = VoiceInputSource.typed,
  }) {
    final count = ordersOn(DateTime.now()).length;
    return voiceAssistant.processCommand(
      VoiceCommand(
        rawText: input,
        scope: VoiceScope.seller,
        languageCode: languageCode,
        source: source,
        timestamp: DateTime.now(),
      ),
      todayOrderCount: count,
    );
  }

  String interpretBuyerQuery(String input) =>
      voiceAssistant.normalizeBuyerQuery(input);
}
