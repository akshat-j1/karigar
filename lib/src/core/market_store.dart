import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/backend/local/local_auth_repository.dart';
import '../features/backend/local/local_cart_repository.dart';
import '../features/backend/local/local_catalog_repository.dart';
import '../features/backend/local/local_product_photo_repository.dart';
import '../features/backend/local/local_order_repository.dart';
import '../features/backend/local/local_preferences_repository.dart';
import '../features/backend/local/local_seller_repository.dart';
import '../features/backend/local/local_seller_tools_repository.dart';
import '../features/backend/voice/device_speech_service.dart';
import '../features/backend/voice/local_voice_assistant.dart';
import '../features/backend/voice/noop_tts_service.dart';
import 'contracts/contracts.dart';
import 'contracts/prepared_photo.dart';
import 'contracts/seller_tools.dart';
import 'localization/language_capabilities.dart';
import 'repositories/repositories.dart';
import 'repositories/product_photo_repository.dart';
import 'repositories/seller_tools_repository.dart';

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
    ProductPhotoRepository? productPhotoRepository,
    SellerToolsRepository? sellerToolsRepository,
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
    _photos = productPhotoRepository ?? LocalProductPhotoRepository(_catalog);
    _tools =
        sellerToolsRepository ??
        LocalSellerToolsRepository(_auth, _sellers, _catalog, _orders);
    hindi = _preferences.isHindi;
    experience = _preferences.selectedExperience;
    _cart = _cartRepository.cachedCart;
    if (isDemo) {
      final catalog = _catalog;
      final orders = _orders;
      if (catalog is LocalCatalogRepository && orders is LocalOrderRepository) {
        orders.bindDemoInventory(catalog);
      }
      _saved.addAll(_preferences.savedProductIds);
      final sellers = _sellers;
      if (sellers is LocalSellerRepository) _activeShop = sellers.demoShop;
    } else {
      _authSubscription = _auth.watchAuthState().listen(
        (_) => unawaited(refresh()),
        onError: (Object error) {
          loadFailed = true;
          _notify();
        },
      );
      unawaited(refresh());
    }
  }

  final bool isDemo;

  final PreferencesRepository _preferences;
  final AuthRepository _auth;
  final SellerRepository _sellers;
  late final CatalogRepository _catalog;
  late final ProductPhotoRepository _photos;
  late final SellerToolsRepository _tools;
  final CartRepository _cartRepository;
  final OrderRepository _orders;

  final VoiceAssistantService voiceAssistant;
  final SpeechCaptureService speechCapture;
  final TextToSpeechService ttsService;

  final Set<String> _saved = {};
  StreamSubscription<UserAccount?>? _authSubscription;
  bool _disposed = false;
  int _refreshGeneration = 0;
  String? _snapshotUserId;
  SellerShop? _activeShop;
  List<Product> _publicCatalog = const [];
  List<Product> _sellerProducts = const [];
  List<Order> _buyerOrders = const [];
  List<Order> _sellerOrders = const [];
  bool isRefreshing = false;
  bool loadFailed = false;
  late Cart _cart;
  late bool hindi;
  Experience? experience;
  bool isSavingOrder = false;
  bool _openSaved = false;
  String? lastError;

  String get languageCode => hindi ? 'hi' : 'en';
  Locale get locale =>
      LanguageCapabilities.resolveSupportedLocale(languageCode);
  LanguageOption get languageCapabilities =>
      LanguageCapabilities.optionFor(languageCode);

  UserAccount? get currentUser => _auth.currentUser;
  bool get canReview => !isDemo && currentUser?.isAdmin == true;
  SellerShop? get activeShop => _activeShop;
  List<Product> get publicCatalog =>
      isDemo ? _catalog.currentPublicCatalog : _publicCatalog;
  List<Order> get buyerOrders =>
      _snapshotUserId == currentUser?.id ? _buyerOrders : const [];
  Cart get cart => isDemo || _snapshotUserId == currentUser?.id
      ? _cart
      : const Cart(isDemo: false);
  Experience? get homeExperience =>
      experience ??
      (isDemo
          ? null
          : (activeShop == null ? Experience.buyer : Experience.seller));
  List<Product> get sellerProducts {
    final catalog = _catalog;
    if (isDemo && catalog is LocalCatalogRepository) {
      return catalog.sellerProductsSnapshot(activeShop?.id);
    }
    return isDemo
        ? publicCatalog.where((item) => item.shopId == activeShop?.id).toList()
        : _sellerProducts;
  }

  Future<void> refresh() async {
    if (isDemo || _disposed) return;
    final userId = currentUser?.id;
    final generation = ++_refreshGeneration;
    if (_snapshotUserId != userId) {
      _snapshotUserId = userId;
      _activeShop = null;
      _saved.clear();
      _sellerProducts = const [];
      _buyerOrders = const [];
      _sellerOrders = const [];
      _cart = const Cart(isDemo: false);
    }
    loadFailed = false;
    isRefreshing = userId != null;
    _notify();
    if (userId == null) return;
    try {
      final auth = _auth;
      if (auth case final AccountProfileReader reader) {
        await reader.refreshAccountProfile();
      }
      if (_refreshGeneration != generation || currentUser?.id != userId) return;
      final (shop, catalog, saved) = await (
        _sellers.getShopForOwner(userId),
        _catalog.listPublicCatalog(),
        _catalog.listSavedProductIds(userId),
      ).wait;
      if (_refreshGeneration != generation || currentUser?.id != userId) return;
      _publicCatalog = List.unmodifiable(catalog);
      final (products, shopOrders, accountOrders, cart) = await (
        shop == null
            ? Future.value(const <Product>[])
            : _catalog.listSellerProducts(shop.id),
        shop == null
            ? Future.value(const <Order>[])
            : _orders.listOrdersForShop(shop.id),
        _orders.listOrdersForBuyer(userId),
        _cartRepository.loadCart(userId),
      ).wait;
      if (_refreshGeneration != generation || currentUser?.id != userId) return;
      _activeShop = shop;
      _sellerProducts = List.unmodifiable(products);
      _sellerOrders = List.unmodifiable(shopOrders);
      _buyerOrders = List.unmodifiable(
        accountOrders.toList()
          ..sort((a, b) => b.placedAt.compareTo(a.placedAt)),
      );
      _saved
        ..clear()
        ..addAll(saved);
      _cart = cart;
    } catch (_) {
      if (_refreshGeneration == generation) loadFailed = true;
    } finally {
      if (_refreshGeneration == generation) {
        isRefreshing = false;
        _notify();
      }
    }
  }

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

  List<SellerOrderLine> get sellerOrders {
    final shop = activeShop;
    if (shop == null) return const [];
    final orders = isDemo ? _orders.cachedOrders : _sellerOrders;
    return [
      for (final order in orders.reversed)
        if (isDemo || order.shopId == shop.id)
          for (final item in order.items)
            if (item.shopId == shop.id)
              SellerOrderLine(order.id, item, order.placedAt),
    ];
  }

  List<Order> get sellerOrderRecords {
    final shopId = activeShop?.id;
    if (shopId == null) return const [];
    return (isDemo ? _orders.cachedOrders : _sellerOrders).reversed
        .where((order) => order.shopId == shopId)
        .toList(growable: false);
  }

  Future<List<ReviewItem>> pendingReviews(ReviewTarget target) {
    if (!canReview) throw StateError('Administrator required');
    return _tools.listPendingReviews(target);
  }

  Future<void> review(
    ReviewItem item, {
    required bool approved,
    String? reason,
  }) async {
    if (!canReview) throw StateError('Administrator required');
    await _tools.review(item, approved: approved, reason: reason);
    await refresh();
  }

  String _requireShopId() =>
      activeShop?.id ?? (throw StateError('Shop required'));

  Future<void> transitionSellerOrder(Order order, OrderStatus next) async {
    if (order.shopId != _requireShopId()) {
      throw StateError('Order belongs to another shop');
    }
    await _tools.transitionOrder(order, next);
    await refresh();
    if (isDemo) _notify();
  }

  Future<void> setSellerStock(Product product, int stock) async {
    if (product.shopId != _requireShopId()) {
      throw StateError('Product belongs to another shop');
    }
    await _tools.setStock(product, stock);
    await refresh();
    if (isDemo) _notify();
  }

  Future<SellerEarnings> loadEarnings() =>
      _tools.earnings(_requireShopId(), DateTime.now());
  int cachedEarningsToday(DateTime date) {
    final cancelled = sellerOrderRecords
        .where((order) => order.status == OrderStatus.cancelled)
        .map((order) => order.id)
        .toSet();
    return ordersOn(date)
        .where((line) => !cancelled.contains(line.orderId))
        .fold(0, (total, line) => total + line.totalInr);
  }

  Future<int> voiceEarningsToday(DateTime date) async {
    if (!isDemo && activeShop != null) {
      try {
        return (await loadEarnings()).today;
      } catch (_) {
        // Keep the latest available non-cancelled snapshot when offline.
      }
    }
    return cachedEarningsToday(date);
  }

  Future<List<KhataEntry>> loadKhata() => _tools.listKhata(_requireShopId());
  Future<void> addKhata(
    String name,
    int amount,
    KhataDirection direction,
    String? note,
  ) => _tools.addKhata(_requireShopId(), name, amount, direction, note);
  Future<void> markKhataPaid(KhataEntry entry) =>
      _tools.markKhataPaid(_requireShopId(), entry.id);

  List<SellerOrderLine> ordersOn(DateTime date) => sellerOrders.where((order) {
    final day = order.placedAt.toLocal();
    return day.year == date.year &&
        day.month == date.month &&
        day.day == date.day;
  }).toList();

  int orderCountOn(DateTime date) =>
      ordersOn(date).map((line) => line.orderId).toSet().length;

  Future<void> setLanguage(bool value) async {
    hindi = value;
    await _preferences.setHindi(value);
    _notify();
    if (currentUser == null) return;
    try {
      await _auth.updateLanguagePreference(languageCode);
    } catch (_) {
      // Device language can still be changed while offline.
    }
  }

  Future<void> switchTo(Experience value) async {
    experience = value;
    await _preferences.setSelectedExperience(value);
    _notify();
    if (!isDemo) await refresh();
  }

  Future<void> openSavedListings() async {
    _openSaved = true;
    await switchTo(Experience.buyer);
  }

  bool takeSavedNavigation() {
    final requested = _openSaved;
    _openSaved = false;
    return requested;
  }

  Future<bool> authenticate(
    String email,
    String password, {
    required bool signUp,
  }) async {
    final account = signUp
        ? await _auth.signUp(email, password)
        : await _auth.signIn(email, password);
    if (account == null) return false;
    await refresh();
    return true;
  }

  Future<void> signOut() async {
    await _auth.signOut();
    await refresh();
  }

  Future<void> createShop(String name, String artisan) async {
    final userId = _requireUser().id;
    final shop = await _sellers.upsertShopProfile(
      SellerShop(
        id: '',
        ownerUserId: userId,
        shopName: name,
        artisanName: artisan,
        isDemo: isDemo,
      ),
    );
    if (currentUser?.id != userId) return;
    _activeShop = shop;
    await refresh();
  }

  Future<void> submitVerification({
    required String shopName,
    required String artisanName,
    required String city,
    required Category craft,
  }) async {
    final user = _requireUser();
    final current =
        activeShop ??
        SellerShop(
          id: '',
          ownerUserId: user.id,
          shopName: shopName,
          artisanName: artisanName,
          isDemo: isDemo,
        );
    final pending = await _sellers.submitForVerification(
      current.copyWith(
        shopName: shopName,
        artisanName: artisanName,
        city: city,
        categories: [craft],
      ),
    );
    if (currentUser?.id != user.id) return;
    _activeShop = pending;
    final catalog = _catalog;
    if (catalog is LocalCatalogRepository) catalog.updateShop(pending);
    _notify();
    await refresh();
  }

  Future<void> createProduct({
    required String titleEn,
    required String titleHi,
    required Category category,
    required int price,
    required int stock,
    String? description,
  }) async {
    final userId = _requireUser().id;
    final shop = activeShop ?? (throw StateError('Create a shop first'));
    final product = await _catalog.saveSellerProduct(
      Product(
        '',
        titleEn,
        titleHi,
        price,
        category,
        '',
        1,
        shop: shop.shopName,
        shopId: shop.id,
        sellerUserId: shop.ownerUserId,
        stockCount: stock,
        descriptionEn: description,
        descriptionHi: description,
        moderationStatus: ProductModerationStatus.pendingReview,
        isDemo: isDemo,
      ),
    );
    if (currentUser?.id != userId) return;
    _sellerProducts = [..._sellerProducts, product];
    await refresh();
  }

  Future<void> uploadProductPhoto(Product product, PreparedPhoto photo) async {
    if (product.shopId != activeShop?.id) {
      throw StateError('Product belongs to another shop');
    }
    await _photos.upload(product, photo.jpeg, photo.aspectRatio);
    await refresh();
    if (isDemo) _notify();
  }

  Future<void> toggleSaved(Product item) async {
    final userId = _requireUser().id;
    final saved = await _catalog.toggleSavedProduct(userId, item.id);
    if (currentUser?.id != userId) return;
    if (saved) {
      _saved.add(item.id);
    } else {
      _saved.remove(item.id);
    }
    _notify();
  }

  Future<void> addToCart(Product item, {int quantity = 1}) async {
    final userId = _requireUser().id;
    final cart = await _cartRepository.saveCart(
      userId,
      _cart.addItem(item, quantity: quantity),
    );
    if (currentUser?.id != userId) return;
    _cart = cart;
    _notify();
  }

  Future<void> checkout(Product item, {DateTime? now}) async {
    if (isSavingOrder) throw StateError('Checkout already in progress');
    isSavingOrder = true;
    lastError = null;
    _notify();
    try {
      final userId = _requireUser().id;
      await _orders.placeSingleProductOrder(
        buyerUserId: userId,
        product: item,
        now: now,
      );
      if (!isDemo && currentUser?.id == userId) await refresh();
    } catch (error) {
      lastError = error.toString();
      rethrow;
    } finally {
      isSavingOrder = false;
      _notify();
    }
  }

  Future<VoiceResponse> askSellerStudio(
    String input, {
    VoiceInputSource source = VoiceInputSource.typed,
    String? clarifyToken,
    String? conversationToken,
    bool replaceTranscript = false,
  }) {
    final count = orderCountOn(DateTime.now());
    return voiceAssistant.processCommand(
      VoiceCommand(
        rawText: input,
        scope: VoiceScope.seller,
        languageCode: languageCode,
        source: source,
        timestamp: DateTime.now(),
        clarifyToken: clarifyToken,
        conversationToken: conversationToken,
        replaceTranscript: replaceTranscript,
      ),
      todayOrderCount: count,
    );
  }

  String interpretBuyerQuery(String input) =>
      voiceAssistant.normalizeBuyerQuery(input);

  bool isSavedVoiceRequest(String input) =>
      voiceAssistant.parseSellerIntent(input) == SellerIntent.navigate &&
      RegExp(r'saved|सेव|पसंदीदा').hasMatch(input.toLowerCase());

  Future<VoiceResponse> confirmSellerVoice(
    String id, {
    required bool confirmed,
  }) async {
    final result = await voiceAssistant.submitConfirmation(
      pendingActionId: id,
      confirmed: confirmed,
    );
    if (confirmed && !result.isSimulated) await refresh();
    return result;
  }

  UserAccount _requireUser() =>
      currentUser ?? (throw StateError('Sign in to continue'));

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    ++_refreshGeneration;
    unawaited(_authSubscription?.cancel());
    super.dispose();
  }
}
