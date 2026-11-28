import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/l10n/app_localizations.dart';
import 'package:karigar/main.dart';
import 'package:karigar/src/features/backend/local/local_auth_repository.dart';
import 'package:karigar/src/features/backend/local/local_catalog_repository.dart';
import 'package:karigar/src/features/backend/local/local_preferences_repository.dart';
import 'package:karigar/src/features/backend/local/local_seller_repository.dart';
import 'package:karigar/src/features/backend/local/seed_data.dart';
import 'package:karigar/src/features/buyer/artisan_shop_page.dart';
import 'package:karigar/src/features/buyer/product_detail_page.dart';
import 'package:karigar/src/market.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FlakySellerRepository extends LocalSellerRepository {
  _FlakySellerRepository({super.initialShops});

  bool failNextGet = false;

  @override
  Future<SellerShop?> getShopById(String shopId) async {
    if (failNextGet) {
      failNextGet = false;
      throw StateError('Simulated storefront error');
    }
    return super.getShopById(shopId);
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'artisan storefront displays approved crafts, blocks unapproved items, and opens detail',
    (tester) async {
      SharedPreferences.setMockInitialValues({'mode': 'buyer'});
      final prefs = await SharedPreferences.getInstance();
      final pendingProduct = catalog.first.copyWith(
        id: 'pending_pot',
        en: 'Unreviewed Pot',
        hi: 'समीक्षाधीन मटका',
        moderationStatus: ProductModerationStatus.pendingReview,
        stockCount: 4,
      );
      final soldOutProduct = catalog[2].copyWith(
        id: 'sold_out_vase',
        en: 'Sold Out Vase',
        stockCount: 0,
      );
      final catalogRepo = LocalCatalogRepository(
        preferences: LocalPreferencesRepository(prefs),
        initialProducts: [...catalog, pendingProduct, soldOutProduct],
      );
      final store = MarketStore(prefs, catalogRepository: catalogRepo);
      addTearDown(store.dispose);

      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(KarigarApp(store: store));
      await tester.pumpAndSettle();

      // Open Lakshmi Pottery from BuyerHome featured studio chip (scroll down to reveal).
      final studioChip = find.widgetWithText(ActionChip, 'Lakshmi Pottery');
      await tester.scrollUntilVisible(
        studioChip,
        300,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await _tap(tester, studioChip);
      expect(find.byType(ArtisanShopPage), findsOneWidget);
      expect(find.text('Artisan: Lakshmi · Jaipur, Rajasthan'), findsOneWidget);
      expect(
        find.text('Sample pottery shop in the local demo.'),
        findsOneWidget,
      );

      // Approved in-stock shop listings appear; unapproved or sold-out items stay hidden.
      expect(find.text('Clay diya set'), findsOneWidget);
      expect(find.text('Studio ceramic vase'), findsOneWidget);
      expect(find.text('Unreviewed Pot'), findsNothing);
      expect(find.text('Sold Out Vase'), findsNothing);
      expect(find.text('Woven sari'), findsNothing);

      // Tapping shop product opens its rich detail screen.
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -180));
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Studio ceramic vase'));
      expect(find.byType(ProductDetailPage), findsOneWidget);
      expect(find.text('1/2'), findsOneWidget);
    },
  );

  testWidgets(
    'unapproved shop shows unavailable message and error state supports retry',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      const pendingShop = SellerShop(
        id: 'shop_unapproved',
        ownerUserId: 'seller_u',
        shopName: 'Hidden Studio',
        artisanName: 'Ramesh',
        approvalStatus: SellerApprovalStatus.pending,
        isDemo: false,
      );
      final sellers = _FlakySellerRepository(
        initialShops: [...demoSellerShops, pendingShop],
      );
      final store = MarketStore(
        prefs,
        authRepository: LocalAuthRepository(),
        sellerRepository: sellers,
      );
      addTearDown(store.dispose);
      await store.refreshSocial();
      sellers.failNextGet = true;

      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ArtisanShopPage(
            shopId: 'shop_thread_and_loom',
            store: store,
            initialShopName: 'Thread & Loom',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Error state renders with Retry CTA, then recovers on retry.
      expect(find.text('Retry'), findsOneWidget);
      await _tap(tester, find.text('Retry'));
      expect(find.text('Available crafts'), findsOneWidget);

      // Pending shop storefront stays blocked.
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ArtisanShopPage(
            shopId: 'shop_unapproved',
            store: store,
            initialShopName: 'Hidden Studio',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('This shop storefront is not publicly available.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'buyer search matches descriptions and clear filters resets discovery',
    (tester) async {
      SharedPreferences.setMockInitialValues({'mode': 'buyer'});
      final prefs = await SharedPreferences.getInstance();
      final store = MarketStore(prefs);
      addTearDown(store.dispose);

      await tester.binding.setSurfaceSize(const Size(430, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(KarigarApp(store: store));
      await tester.pumpAndSettle();

      // Match word inside craft story/description.
      await tester.enterText(find.byType(TextField), 'Varanasi');
      await tester.pumpAndSettle();
      expect(find.text('Woven sari'), findsOneWidget);
      expect(find.text('Clay diya set'), findsNothing);

      // Empty query allows clearing filters back to all crafts.
      await tester.enterText(find.byType(TextField), 'nonexistent_craft');
      await tester.pumpAndSettle();
      expect(find.text('Clear filters'), findsOneWidget);
      await _tap(tester, find.text('Clear filters'));
      expect(find.text('Explore the market'), findsOneWidget);
      expect(find.text('Clay diya set'), findsOneWidget);
    },
  );
}
