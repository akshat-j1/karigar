import 'dart:async';
import 'dart:math' as math;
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
import '../features/backend/local/local_social_repository.dart';
import '../features/backend/local/seed_data.dart'
    show recordingSeller, recordingAdmin, demoBuyerUserId;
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
    this.isScriptedDemo = false,
    this.onDemoReset,
    PreferencesRepository? preferencesRepository,
    AuthRepository? authRepository,
    SellerRepository? sellerRepository,
    CatalogRepository? catalogRepository,
    ProductPhotoRepository? productPhotoRepository,
    SellerToolsRepository? sellerToolsRepository,
    CartRepository? cartRepository,
    OrderRepository? orderRepository,
    SocialRepository? socialRepository,
    VoiceAssistantService? voiceAssistant,
    SpeechCaptureService? speechCapture,
    TextToSpeechService? ttsService,
  }) : _preferences =
           preferencesRepository ?? LocalPreferencesRepository(prefs),
       _auth = authRepository ?? LocalAuthRepository(),
       _sellers = sellerRepository ?? LocalSellerRepository(),
       _orders = orderRepository ?? LocalOrderRepository(prefs),
       voiceAssistant = voiceAssistant ?? const LocalVoiceAssistant(),
       speechCapture = speechCapture ?? DeviceSpeechService(),
       ttsService = ttsService ?? const NoopTextToSpeechService() {
    if (isScriptedDemo && !isDemo) {
      throw ArgumentError('Scripted demo requires local repositories');
    }
    _catalog =
        catalogRepository ?? LocalCatalogRepository(preferences: _preferences);
    _cartRepository =
        cartRepository ?? LocalCartRepository(prefs: prefs, catalog: _catalog);
    _photos = productPhotoRepository ?? LocalProductPhotoRepository(_catalog);
    _tools =
        sellerToolsRepository ??
        LocalSellerToolsRepository(_auth, _sellers, _catalog, _orders);
    if (isScriptedDemo) {
      _demoReviewTools = LocalSellerToolsRepository(
        LocalAuthRepository(initialUser: recordingAdmin),
        _sellers,
        _catalog,
        _orders,
      );
    }
    _social =
        socialRepository ??
        LocalSocialRepository(preferences: prefs, sellers: _sellers);
    _languageCode = _preferences.languageCode;
    experience = _preferences.selectedExperience;
    _cart = _cartRepository.cachedCart;
    if (isDemo) {
      final catalog = _catalog;
      final orders = _orders;
      if (catalog is LocalCatalogRepository && orders is LocalOrderRepository) {
        orders.bindDemoInventory(catalog);
      }
      _saved.addAll(_preferences.savedProductIds);
      _followedShopIds.addAll(_social.currentFollowedShopIds);
      _followerCounts.addAll(_social.currentFollowerCounts);
      _socialStories = List.unmodifiable(_social.currentStories);
      final sellers = _sellers;
      if (!isScriptedDemo && sellers is LocalSellerRepository) {
        _activeShop = sellers.demoShop;
      }
      unawaited(refreshSocial());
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
  final bool isScriptedDemo;
  final void Function()? onDemoReset;
  LocalSellerToolsRepository? _demoReviewTools;
  bool _demoReviewing = false;

  final PreferencesRepository _preferences;
  final AuthRepository _auth;
  final SellerRepository _sellers;
  late final CatalogRepository _catalog;
  late final ProductPhotoRepository _photos;
  late final SellerToolsRepository _tools;
  late final CartRepository _cartRepository;
  final OrderRepository _orders;
  late final SocialRepository _social;

  final VoiceAssistantService voiceAssistant;
  final SpeechCaptureService speechCapture;
  final TextToSpeechService ttsService;

  final Set<String> _saved = {};
  final Set<String> _followedShopIds = {};
  final Map<String, int> _followerCounts = {};
  StreamSubscription<UserAccount?>? _authSubscription;
  bool _disposed = false;
  int _marketVersion = 0;
  int _refreshGeneration = 0;
  String? _snapshotUserId;
  SellerShop? _activeShop;
  List<Product> _publicCatalog = const [];
  List<Product> _sellerProducts = const [];
  List<Order> _buyerOrders = const [];
  List<Order> _sellerOrders = const [];
  List<SocialPost> _socialStories = const [];
  final Map<String, SellerShop> _shopsById = {};
  bool isRefreshing = false;
  bool loadFailed = false;
  bool socialLoadFailed = false;
  bool isLoadingSocial = false;
  late Cart _cart;
  late String _languageCode;
  Experience? experience;
  bool isSavingOrder = false;
  bool _openSaved = false;
  String? lastError;

  String get languageCode => _languageCode;
  int get marketVersion => _marketVersion;
  bool get hindi => _languageCode == 'hi';
  bool get hideTips =>
      isScriptedDemo ? true : (_preferences.hideTipsOverride ?? isDemo);
  bool get saathiTourCompleted => hideTips || _preferences.saathiTourCompleted;
  bool isTipSeen(String tipId) =>
      _preferences.isTipSeen(tipId, userId: currentUser?.id);
  Locale get locale =>
      LanguageCapabilities.resolveSupportedLocale(_languageCode);
  LanguageOption get languageCapabilities =>
      LanguageCapabilities.optionFor(languageCode);

  UserAccount? get currentUser => _auth.currentUser;
  bool get canReview => isDemo ? _demoReviewing : currentUser?.isAdmin == true;
  String? get _buyerId => isScriptedDemo ? demoBuyerUserId : currentUser?.id;
  SellerShop? get activeShop => _activeShop;
  List<Product> get publicCatalog => !isDemo
      ? _publicCatalog
      : isScriptedDemo
      ? _catalog.currentPublicCatalog.reversed.toList(growable: false)
      : _catalog.currentPublicCatalog;
  List<Order> get buyerOrders {
    if (isDemo) {
      final userId = _buyerId;
      return _orders.cachedOrders
          .where((order) => order.buyerUserId == userId)
          .toList()
          .reversed
          .toList(growable: false);
    }
    return _snapshotUserId == currentUser?.id ? _buyerOrders : const [];
  }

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

  SellerShop? cachedShopById(String shopId) =>
      _activeShop?.id == shopId ? _activeShop : _shopsById[shopId];

  Future<SellerShop?> loadShop(
    String shopId, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh) {
      final cached = cachedShopById(shopId);
      if (cached != null) return cached;
    }
    final shop = await _sellers.getShopById(shopId);
    if (shop != null && (isDemo || shop.isApproved)) {
      _shopsById[shopId] = shop;
    } else {
      _shopsById.remove(shopId);
    }
    return shop;
  }

  /// Approved, in-stock listings belonging to [shop] from public catalog reads.
  Future<List<Product>> loadPublicShopProducts(
    SellerShop shop, {
    bool forceRefresh = false,
  }) async {
    if (!shop.isApproved) return const [];
    final items = forceRefresh || isDemo
        ? await _catalog.listPublicCatalog()
        : (publicCatalog.isNotEmpty
              ? publicCatalog
              : await _catalog.listPublicCatalog());
    return List.unmodifiable(
      items.where((product) => product.isOfferedForSale(shop)),
    );
  }

  List<({String id, String name})> get featuredStudios {
    final seen = <String, String>{};
    for (final item in publicCatalog) {
      if (item.shopId.isNotEmpty) {
        seen.putIfAbsent(item.shopId, () => item.shop);
      }
    }
    return [
      for (final entry in seen.entries) (id: entry.key, name: entry.value),
    ];
  }

  Future<void> refresh() async {
    if (isDemo || _disposed) return;
    final userId = currentUser?.id;
    final generation = ++_refreshGeneration;
    if (_snapshotUserId != userId) {
      _snapshotUserId = userId;
      _activeShop = null;
      _saved.clear();
      _followedShopIds.clear();
      _followerCounts.clear();
      _sellerProducts = const [];
      _buyerOrders = const [];
      _sellerOrders = const [];
      _socialStories = const [];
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
      await _loadSocialSnapshot(userId: userId, generation: generation);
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
  String storyCaption(SocialPost post) => t(post.captionEn, post.captionHi);

  List<SocialPost> get socialStories => _socialStories;

  List<SocialPost> storiesForShop(String shopId) =>
      List<SocialPost>.unmodifiable(
        _socialStories.where((post) => post.sellerShopId == shopId),
      );

  Set<String> get followedShopIds => Set<String>.unmodifiable(_followedShopIds);

  bool isFollowingShop(String shopId) => _followedShopIds.contains(shopId);

  int followerCountForShop(String shopId) => _followerCounts[shopId] ?? 0;

  Future<void> refreshSocial() async {
    if (_disposed) return;
    final generation = _refreshGeneration;
    final userId = currentUser?.id;
    if (!isDemo && userId == null) return;
    isLoadingSocial = true;
    socialLoadFailed = false;
    _notify();
    await _loadSocialSnapshot(
      userId: userId ?? _auth.currentUser?.id,
      generation: generation,
    );
    if (_refreshGeneration == generation && !_disposed) {
      isLoadingSocial = false;
      _notify();
    }
  }

  Future<void> _loadSocialSnapshot({
    required String? userId,
    required int generation,
  }) async {
    try {
      socialLoadFailed = false;
      final (stories, followed) = await (
        _social.listStories(),
        userId == null
            ? Future.value(const <String>[])
            : _social.listFollowedShopIds(userId),
      ).wait;
      if (_refreshGeneration != generation || _disposed) return;
      final shopIds = {
        ...followed,
        for (final item in publicCatalog)
          if (item.shopId.isNotEmpty) item.shopId,
        for (final story in stories) story.sellerShopId,
        ..._shopsById.keys,
      }.toList(growable: false);
      final counts = shopIds.isEmpty
          ? const <String, int>{}
          : await _social.getFollowerCounts(shopIds);
      if (_refreshGeneration != generation || _disposed) return;
      _socialStories = List<SocialPost>.unmodifiable(stories);
      _followedShopIds
        ..clear()
        ..addAll(followed);
      _followerCounts.addAll(counts);
      final knownShopIds = {
        ..._shopsById.keys,
        for (final item in publicCatalog)
          if (item.shopId.isNotEmpty) item.shopId,
      };
      final missingShopIds = {
        for (final story in stories)
          if (!knownShopIds.contains(story.sellerShopId)) story.sellerShopId,
      };
      if (missingShopIds.isNotEmpty) {
        await Future.wait(
          missingShopIds.map((shopId) async {
            try {
              await loadShop(shopId);
            } catch (_) {}
          }),
        );
      }
    } catch (_) {
      if (_refreshGeneration == generation) socialLoadFailed = true;
    }
  }

  Future<void> refreshShopSocial(String shopId) async {
    if (_disposed) return;
    try {
      final results = await Future.wait([
        _social.listStories(shopId: shopId),
        _social.getFollowerCounts([shopId]),
      ]);
      if (_disposed) return;
      final shopStories = results[0] as List<SocialPost>;
      final counts = results[1] as Map<String, int>;
      final merged =
          [
            for (final post in _socialStories)
              if (post.sellerShopId != shopId) post,
            ...shopStories,
          ]..sort(
            (a, b) => (b.createdAt ?? DateTime(0)).compareTo(
              a.createdAt ?? DateTime(0),
            ),
          );
      _socialStories = List<SocialPost>.unmodifiable(merged);
      _followerCounts.addAll(counts);
      _notify();
    } catch (_) {
      socialLoadFailed = true;
      _notify();
    }
  }

  Future<bool> toggleFollowShop(String shopId) async {
    final user = _requireUser();
    final previousFollowed = Set<String>.from(_followedShopIds);
    final previousCount = _followerCounts[shopId] ?? 0;
    final optimistic = !previousFollowed.contains(shopId);
    if (optimistic) {
      _followedShopIds.add(shopId);
      _followerCounts[shopId] = previousCount + 1;
    } else {
      _followedShopIds.remove(shopId);
      _followerCounts[shopId] = math.max(0, previousCount - 1);
    }
    _notify();
    try {
      final followed = await _social.toggleFollowShop(user.id, shopId);
      if (followed) {
        _followedShopIds.add(shopId);
      } else {
        _followedShopIds.remove(shopId);
      }
      final refreshedCounts = await _social.getFollowerCounts([shopId]);
      if (refreshedCounts.containsKey(shopId)) {
        _followerCounts[shopId] = refreshedCounts[shopId]!;
      }
      _notify();
      return followed;
    } catch (_) {
      _followedShopIds
        ..clear()
        ..addAll(previousFollowed);
      _followerCounts[shopId] = previousCount;
      _notify();
      rethrow;
    }
  }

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
    return (_demoReviewing ? _demoReviewTools! : _tools).listPendingReviews(
      target,
    );
  }

  Future<void> openDemoReview(Future<void> Function() open) async {
    if (!isScriptedDemo || _demoReviewing) {
      throw StateError('Demo review unavailable');
    }
    _demoReviewing = true;
    try {
      await open();
    } finally {
      _demoReviewing = false;
      _notify();
    }
  }

  Future<void> review(
    ReviewItem item, {
    required bool approved,
    String? reason,
  }) async {
    if (!canReview) throw StateError('Administrator required');
    await (_demoReviewing ? _demoReviewTools! : _tools).review(
      item,
      approved: approved,
      reason: reason,
    );
    if (_demoReviewing) {
      if (item.target == ReviewTarget.seller && item.id == activeShop?.id) {
        _activeShop = await _sellers.getShopById(item.id);
      }
      _notify();
    }
    await refresh();
  }

  Future<void> commitDemoVoice(
    String action,
    Map<String, Object?> slots,
  ) async {
    if (_disposed ||
        !isScriptedDemo ||
        _demoReviewing ||
        currentUser?.id != recordingSeller.id) {
      throw StateError('Demo seller required');
    }
    switch (action) {
      case 'review_shop':
        if (activeShop != null) throw StateError('Demo shop already exists');
        await submitVerification(
          shopName: slots['nameEn'] as String,
          artisanName: recordingSeller.displayName,
          city: slots['city'] as String,
          craft: Category.values.byName(slots['category'] as String),
        );
      case 'review_product':
        final price = slots['price'] as int;
        final stock = slots['quantity'] as int;
        if (!SpokenAmountGuardrail.isValidPriceInr(price) ||
            !SpokenAmountGuardrail.isValidQuantity(stock)) {
          throw StateError('Invalid listing');
        }
        await createProduct(
          titleEn: slots['nameEn'] as String,
          titleHi: slots['name'] as String,
          category: Category.values.byName(slots['category'] as String),
          price: price,
          stock: stock,
        );
      case 'review_price':
        final product = sellerProducts
            .where((item) => item.id == slots['productId'])
            .single;
        final price = slots['price'] as int;
        if (product.price != slots['previousPrice'] ||
            !SpokenAmountGuardrail.isValidPriceInr(price)) {
          throw StateError('Price changed before confirmation');
        }
        await updateProduct(
          product,
          titleEn: product.en,
          titleHi: product.hi,
          category: product.category,
          price: price,
          stock: product.stockCount,
          description: product.descriptionEn,
        );
      default:
        throw StateError('Unknown demo action');
    }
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
        .fold<int>(0, (total, line) => total + line.totalInr);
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

  Future<int> voiceMonthlySales(DateTime date) async {
    if (!isDemo && activeShop != null) {
      try {
        return (await loadEarnings()).thirtyDays;
      } catch (_) {}
    }
    final cancelled = sellerOrderRecords
        .where((order) => order.status == OrderStatus.cancelled)
        .map((order) => order.id)
        .toSet();
    return sellerOrders
        .where((line) {
          final placed = line.placedAt.toLocal();
          return !cancelled.contains(line.orderId) &&
              placed.year == date.year &&
              placed.month == date.month;
        })
        .fold<int>(0, (total, line) => total + line.totalInr);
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

  Future<int> voiceOrderCountToday() async {
    if (isDemo) return orderCountOn(DateTime.now());
    final userId = currentUser?.id;
    if (userId == null) throw StateError('Sign in required');
    final shop = await _sellers.getShopForOwner(userId);
    if (currentUser?.id != userId) throw StateError('Sign in required');
    if (shop == null) return 0;
    final orders = await _orders.listOrdersForShop(shop.id);
    if (currentUser?.id != userId) throw StateError('Sign in required');

    final today = DateTime.now();
    return orders.where((order) {
      final placed = order.placedAt.toLocal();
      return placed.year == today.year &&
          placed.month == today.month &&
          placed.day == today.day;
    }).length;
  }

  Future<void> completeSaathiTour() async {
    await _preferences.setSaathiTourCompleted(true);
    _notify();
  }

  Future<void> markTipSeen(String tipId) async {
    await _preferences.markTipSeen(tipId, userId: currentUser?.id);
    _notify();
  }

  Future<void> setHideTips(bool hidden) async {
    await _preferences.setHideTips(hidden);
    _notify();
  }

  Future<void> setLanguageCode(String code) async {
    final next = LanguageCapabilities.resolveSupportedLocale(code).languageCode;
    _languageCode = next;
    await _preferences.setLanguageCode(next);
    _notify();
    if (currentUser == null) return;
    try {
      await _auth.updateLanguagePreference(next);
    } catch (_) {
      // Device language can still be changed while offline.
    }
  }

  Future<void> setLanguage(bool value) => setLanguageCode(value ? 'hi' : 'en');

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

  bool get supportsGoogleAuth => _auth is GoogleSignInAuth;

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

  Future<bool> authenticateWithGoogle() async {
    final auth = _auth;
    if (auth is! GoogleSignInAuth) {
      throw UnsupportedError('Google sign-in is not configured.');
    }
    final launched = await (auth as GoogleSignInAuth).signInWithGoogle();
    if (currentUser != null) await refresh();
    return launched;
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

  Future<void> updateShopDetails({
    required String shopName,
    required String artisanName,
    String? descriptionEn,
    String? descriptionHi,
    String? city,
    String? state,
  }) async {
    final userId = _requireUser().id;
    final current = activeShop ?? (throw StateError('Create a shop first'));
    final locked =
        current.approvalStatus == SellerApprovalStatus.approved ||
        (current.approvalStatus == SellerApprovalStatus.pending &&
            current.verificationSubmittedAt != null);
    final updated = await _sellers.upsertShopProfile(
      current.copyWith(
        shopName: locked ? current.shopName : shopName.trim(),
        artisanName: locked ? current.artisanName : artisanName.trim(),
        city: locked ? current.city : city?.trim(),
        state: state?.trim(),
        descriptionEn: descriptionEn?.trim(),
        descriptionHi: descriptionHi?.trim(),
      ),
    );
    if (currentUser?.id != userId) return;
    _activeShop = updated;
    final catalog = _catalog;
    if (catalog is LocalCatalogRepository) catalog.updateShop(updated);
    _notify();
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
    if (isScriptedDemo) _notify();
    await refresh();
  }

  Future<void> updateProduct(
    Product existing, {
    required String titleEn,
    required String titleHi,
    required Category category,
    required int price,
    required int stock,
    String? description,
  }) async {
    final userId = _requireUser().id;
    final shop = activeShop ?? (throw StateError('Create a shop first'));
    if (existing.shopId != shop.id) {
      throw StateError('Product belongs to another shop');
    }
    final saved = await _catalog.saveSellerProduct(
      existing.copyWith(
        en: titleEn,
        hi: titleHi,
        category: category,
        price: price,
        stockCount: stock,
        descriptionEn: (description ?? '') == (existing.descriptionEn ?? '')
            ? null
            : description ?? '',
      ),
      original: existing,
    );
    if (currentUser?.id != userId) return;
    _sellerProducts = [
      for (final item in _sellerProducts) item.id == saved.id ? saved : item,
    ];
    _notify();
    await refresh();
  }

  Future<void> deleteDraftProduct(Product product) async {
    final userId = _requireUser().id;
    final shop = activeShop ?? (throw StateError('Create a shop first'));
    if (product.shopId != shop.id) {
      throw StateError('Product belongs to another shop');
    }
    if (product.moderationStatus != ProductModerationStatus.draft &&
        product.moderationStatus != ProductModerationStatus.pendingReview &&
        product.moderationStatus != ProductModerationStatus.rejected) {
      throw StateError(
        'Only unpublished draft/pending/rejected listings can be deleted',
      );
    }
    await _catalog.deleteDraftProduct(product.id);
    if (currentUser?.id != userId) return;
    _sellerProducts = _sellerProducts
        .where((item) => item.id != product.id)
        .toList(growable: false);
    _notify();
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

  Product _liveProduct(Product item) {
    final live = publicCatalog
        .where((entry) => entry.id == item.id)
        .firstOrNull;
    if (live == null) {
      return publicCatalog.isNotEmpty ? item.copyWith(stockCount: 0) : item;
    }
    final availableStock = math.min(item.stockCount, live.stockCount);
    final approved =
        item.moderationStatus.isPubliclyVisible &&
        live.moderationStatus.isPubliclyVisible;
    return live.copyWith(
      stockCount: availableStock,
      moderationStatus: approved
          ? ProductModerationStatus.approved
          : item.moderationStatus,
    );
  }

  Future<void> addToCart(Product item, {int quantity = 1}) async {
    if (quantity <= 0 || quantity > Cart.maxLineQuantity) {
      throw ArgumentError.value(quantity, 'quantity', 'Invalid cart quantity');
    }
    final userId = _requireUser().id;
    final live = _liveProduct(item);
    if (!live.moderationStatus.isPubliclyVisible || live.stockCount <= 0) {
      throw StateError('Product unavailable');
    }
    final currentQty =
        _cart.items
            .where((entry) => entry.product.id == live.id)
            .firstOrNull
            ?.quantity ??
        0;
    final nextQty = currentQty + quantity;
    if (nextQty > live.stockCount || nextQty > Cart.maxLineQuantity) {
      throw StateError('Insufficient stock');
    }
    final nextCart = _cart.addItem(live, quantity: quantity);
    if (nextCart.items.length > Cart.maxLines) {
      throw StateError('Cart supports at most ${Cart.maxLines} lines');
    }
    final saved = await _cartRepository.saveCart(userId, nextCart);
    if (currentUser?.id != userId) return;
    _cart = saved;
    _notifyCart();
  }

  Future<void> updateCartQuantity(String productId, int quantity) async {
    if (quantity <= 0) {
      await removeFromCart(productId);
      return;
    }
    if (quantity > Cart.maxLineQuantity) {
      throw ArgumentError.value(quantity, 'quantity', 'Invalid cart quantity');
    }
    final userId = _requireUser().id;
    final existing = _cart.items
        .where((entry) => entry.product.id == productId)
        .firstOrNull;
    if (existing == null) {
      throw StateError('Item not in cart');
    }
    final live = _liveProduct(existing.product);
    if (!live.moderationStatus.isPubliclyVisible || live.stockCount <= 0) {
      throw StateError('Product unavailable');
    }
    if (quantity > live.stockCount) {
      throw StateError('Insufficient stock');
    }
    final next = Cart(
      items: List.unmodifiable([
        for (final entry in _cart.items)
          entry.product.id == productId
              ? CartItem(product: live, quantity: quantity)
              : entry,
      ]),
      isDemo: _cart.isDemo,
    );
    final saved = await _cartRepository.saveCart(userId, next);
    if (currentUser?.id != userId) return;
    _cart = saved;
    _notifyCart();
  }

  Future<void> removeFromCart(String productId) async {
    final userId = _requireUser().id;
    if (_cart.items.every((entry) => entry.product.id != productId)) return;
    final saved = await _cartRepository.saveCart(
      userId,
      _cart.removeItem(productId),
    );
    if (currentUser?.id != userId) return;
    _cart = saved;
    _notifyCart();
  }

  Future<void> clearCart() async {
    final userId = _requireUser().id;
    await _cartRepository.clearCart(userId);
    if (currentUser?.id != userId) return;
    _cart = _cart.clear();
    _notifyCart();
  }

  Future<void> checkout(Product item, {DateTime? now}) async {
    if (isSavingOrder) throw StateError('Checkout already in progress');
    final live = _liveProduct(item);
    if (!live.moderationStatus.isPubliclyVisible || live.stockCount <= 0) {
      throw StateError('Product unavailable');
    }
    isSavingOrder = true;
    lastError = null;
    _notify();
    try {
      final userId = _requireUser().id;
      await _orders.placeSingleProductOrder(
        buyerUserId: _buyerId ?? userId,
        product: live,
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

  /// Checks out the current [cart] grouped by seller shop so each shop yields
  /// its own order. Already-purchased shop items are removed immediately after
  /// each successful order so retrying after a partial failure never
  /// double-purchases completed shops while retaining failed items for retry.
  Future<CartCheckoutResult> checkoutCart({DateTime? now}) async {
    if (isSavingOrder) throw StateError('Checkout already in progress');
    final userId = _requireUser().id;
    if (_cart.isEmpty) throw StateError('Cart is empty');
    isSavingOrder = true;
    lastError = null;
    _notify();

    final placedOrders = <Order>[];
    final failedItems = <CartItem>[];
    final errorsByShopId = <String, Object>{};
    var remaining = _cart;
    var cartSaveFailed = false;

    try {
      for (final shopCart in _cart.splitByShop()) {
        final shopId = shopCart.items.first.product.shopId;
        try {
          for (final line in shopCart.items) {
            if (line.quantity <= 0 || line.quantity > Cart.maxLineQuantity) {
              throw ArgumentError.value(
                line.quantity,
                'quantity',
                'Invalid cart quantity',
              );
            }
            final catalogEntry = publicCatalog
                .where((item) => item.id == line.product.id)
                .firstOrNull;
            if (publicCatalog.isNotEmpty && catalogEntry == null) {
              throw StateError('Product unavailable');
            }
            final available = catalogEntry ?? line.product;
            if (!available.moderationStatus.isPubliclyVisible ||
                available.stockCount < line.quantity) {
              throw StateError('Product unavailable');
            }
          }
          final order = await _orders.placeCartOrder(
            buyerUserId: _buyerId ?? userId,
            cart: shopCart,
            now: now,
          );
          placedOrders.add(order);
          for (final line in shopCart.items) {
            remaining = remaining.removeItem(line.product.id);
          }
          if (currentUser?.id == userId) _cart = remaining;
          try {
            await _cartRepository.saveCart(userId, remaining);
          } catch (_) {
            cartSaveFailed = true;
          }
          _notify();
        } catch (error) {
          failedItems.addAll(shopCart.items);
          errorsByShopId[shopId] = error;
        }
      }

      if (errorsByShopId.isNotEmpty) {
        lastError = errorsByShopId.values.first.toString();
      }
      if (!isDemo && placedOrders.isNotEmpty && currentUser?.id == userId) {
        try {
          await refresh();
        } catch (_) {
          // Preserve committed order receipts if trailing catalog refresh drops.
        }
        if (cartSaveFailed && currentUser?.id == userId) {
          _cart = remaining;
        }
      }
      return CartCheckoutResult(
        orders: List.unmodifiable(placedOrders),
        failedItems: List.unmodifiable(failedItems),
        errorsByShopId: Map.unmodifiable(errorsByShopId),
      );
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
    ++_marketVersion;
    if (!_disposed) notifyListeners();
  }

  void _notifyCart() {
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
