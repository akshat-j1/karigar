import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/l10n/app_localizations.dart';
import 'package:karigar/main.dart';
import 'package:karigar/src/features/buyer/product_tile.dart';
import 'package:karigar/src/features/backend/local/local_auth_repository.dart';
import 'package:karigar/src/features/backend/local/local_seller_repository.dart';
import 'package:karigar/src/features/backend/local/local_social_repository.dart';
import 'package:karigar/src/features/backend/local/seed_data.dart';
import 'package:karigar/src/features/buyer/artisan_shop_page.dart';
import 'package:karigar/src/features/buyer/product_detail_page.dart';
import 'package:karigar/src/market.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'artisan stories enforce moderation, render localized captions, and open linked craft',
    (tester) async {
      SharedPreferences.setMockInitialValues({'mode': 'buyer'});
      final prefs = await SharedPreferences.getInstance();
      const pendingShop = SellerShop(
        id: 'shop_unapproved_story',
        ownerUserId: 'seller_pending_story',
        shopName: 'Secret Kiln',
        artisanName: 'Kiran',
        approvalStatus: SellerApprovalStatus.pending,
        isDemo: false,
      );
      final sellers = LocalSellerRepository(
        initialShops: [...demoSellerShops, pendingShop],
      );
      final socialRepo = LocalSocialRepository(
        preferences: prefs,
        sellers: sellers,
        initialStories: [
          ...demoSocialPosts,
          SocialPost(
            id: 'story_hidden_pending',
            sellerShopId: pendingShop.id,
            authorUserId: pendingShop.ownerUserId,
            captionEn: 'Unapproved hidden kiln story',
            captionHi: 'छिपी हुई कहानी',
            mediaUrlOrAsset: 'hero',
            isDemo: false,
          ),
        ],
      );
      final store = MarketStore(
        prefs,
        sellerRepository: sellers,
        socialRepository: socialRepo,
      );
      addTearDown(store.dispose);

      await tester.binding.setSurfaceSize(const Size(430, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(KarigarApp(store: store));
      await tester.pumpAndSettle();

      // Stories from approved shops load cleanly; pending shop story is filtered out.
      final storiesHeading = find.text('Artisan stories');
      await tester.scrollUntilVisible(
        storiesHeading,
        300,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(storiesHeading, findsOneWidget);
      expect(
        find.textContaining('Unloading a fresh terracotta batch'),
        findsOneWidget,
      );
      expect(find.text('Unapproved hidden kiln story'), findsNothing);

      // Tapping linked craft note opens ProductDetailPage.
      await _tap(tester, find.text('View craft').first);
      expect(find.byType(ProductDetailPage), findsOneWidget);
    },
  );

  testWidgets(
    'follow and unfollow persist across restarts and filter the Following feed in EN and HI',
    (tester) async {
      SharedPreferences.setMockInitialValues({'mode': 'buyer'});
      final prefs = await SharedPreferences.getInstance();
      final store = MarketStore(prefs);
      addTearDown(store.dispose);

      await tester.binding.setSurfaceSize(const Size(430, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(KarigarApp(store: store));
      await tester.pumpAndSettle();

      final filters = find.descendant(
        of: find.byKey(const ValueKey('buyer-category-filters')),
        matching: find.byType(Scrollable),
      );
      final following = find.widgetWithText(FilterChip, 'Following');

      // Empty state when Following filter is enabled before following any artisan.
      await tester.scrollUntilVisible(following, 160, scrollable: filters);
      await _tap(tester, following);
      expect(
        find.text('Follow artisan shops to see their stories and crafts here.'),
        findsOneWidget,
      );
      await _tap(tester, find.text('Clear filters'));

      // Visit Lakshmi Pottery and follow the shop.
      final diyaTile = find.ancestor(
        of: find.text('Clay diya set'),
        matching: find.byType(ProductTile),
      );
      await _tap(
        tester,
        find.descendant(of: diyaTile, matching: find.byTooltip('Visit shop')),
      );
      expect(find.byType(ArtisanShopPage), findsOneWidget);
      expect(find.text('28 followers'), findsOneWidget);

      await _tap(tester, find.widgetWithText(OutlinedButton, 'Follow'));
      expect(find.text('29 followers'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Following'), findsOneWidget);

      // Scroll to Studio stories and switch to Hindi to verify localized social copy.
      await tester.scrollUntilVisible(
        find.text('Studio stories'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('Studio stories'), findsOneWidget);
      await store.setLanguage(true);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('स्टूडियो कहानियाँ'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('स्टूडियो कहानियाँ'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.widgetWithText(FilledButton, 'फ़ॉलो कर रहे हैं'),
        -200,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(
        find.widgetWithText(FilledButton, 'फ़ॉलो कर रहे हैं'),
        findsOneWidget,
      );
      expect(find.text('29 फ़ॉलोअर्स'), findsOneWidget);

      await store.setLanguage(false);
      await tester.pumpAndSettle();

      // Recreate store from the same SharedPreferences to confirm persistence.
      final restartedStore = MarketStore(prefs);
      addTearDown(restartedStore.dispose);
      await tester.pumpWidget(
        KarigarApp(key: const ValueKey('restarted'), store: restartedStore),
      );
      await tester.pumpAndSettle();

      expect(restartedStore.isFollowingShop(demoSellerShopId), isTrue);
      await tester.scrollUntilVisible(following, 160, scrollable: filters);
      await _tap(tester, following);
      expect(find.text('Clay diya set'), findsOneWidget);
      expect(find.text('Studio ceramic vase'), findsOneWidget);
      expect(find.text('Woven sari'), findsNothing);
      expect(
        find.textContaining('Unloading a fresh terracotta batch'),
        findsOneWidget,
      );
      expect(find.textContaining('Varanasi weaving pit-loom'), findsNothing);
      await _tap(
        tester,
        find.descendant(of: diyaTile, matching: find.byTooltip('Visit shop')),
      );
      await _tap(tester, find.widgetWithText(FilledButton, 'Following'));
      expect(find.text('28 followers'), findsOneWidget);
      expect(restartedStore.isFollowingShop(demoSellerShopId), isFalse);
    },
  );

  test('LocalSocialRepository blocks following unapproved shops', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    const pendingShop = SellerShop(
      id: 'shop_pending_follow',
      ownerUserId: 'seller_pf',
      shopName: 'Pending Guild',
      artisanName: 'Dev',
      approvalStatus: SellerApprovalStatus.pending,
      isDemo: false,
    );
    final sellers = LocalSellerRepository(
      initialShops: [...demoSellerShops, pendingShop],
    );
    final repo = LocalSocialRepository(preferences: prefs, sellers: sellers);

    expect(
      () => repo.toggleFollowShop(demoBuyerUserId, pendingShop.id),
      throwsStateError,
    );
    expect(await repo.listFollowedShopIds(demoBuyerUserId), isEmpty);
  });

  testWidgets(
    'signed-out Supabase buyer sees sign-in prompt instead of crashing when following',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final auth = LocalAuthRepository();
      await auth.signOut();
      final sellers = LocalSellerRepository(initialShops: demoSellerShops);
      final store = MarketStore(
        prefs,
        isDemo: false,
        authRepository: auth,
        sellerRepository: sellers,
      );
      addTearDown(store.dispose);

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ArtisanShopPage(
            shopId: demoSellerShopId,
            store: store,
            initialShopName: demoSellerShopName,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await _tap(tester, find.widgetWithText(OutlinedButton, 'Follow'));
      expect(find.text('Please sign in to follow artisans.'), findsOneWidget);
    },
  );

  testWidgets(
    'default demo MarketStore renders Artisan stories on BuyerHome launch',
    (tester) async {
      SharedPreferences.setMockInitialValues({'mode': 'buyer'});
      final prefs = await SharedPreferences.getInstance();
      final store = MarketStore(prefs);
      addTearDown(store.dispose);

      expect(store.socialStories, isNotEmpty);

      await tester.binding.setSurfaceSize(const Size(430, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(KarigarApp(store: store));
      await tester.pumpAndSettle();

      final storiesHeading = find.text('Artisan stories');
      await tester.scrollUntilVisible(
        storiesHeading,
        300,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(storiesHeading, findsOneWidget);
    },
  );
}
