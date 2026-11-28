import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/l10n/app_localizations.dart';
import 'package:karigar/main.dart';
import 'package:karigar/src/core/theme/design.dart';
import 'package:karigar/src/features/backend/local/local_catalog_repository.dart';
import 'package:karigar/src/features/backend/local/local_preferences_repository.dart';
import 'package:karigar/src/features/backend/local/seed_data.dart';
import 'package:karigar/src/features/buyer/artisan_shop_page.dart';
import 'package:karigar/src/features/buyer/product_detail_page.dart';
import 'package:karigar/src/market.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'product detail renders carousel, craft story, stock state and shop link',
    (tester) async {
      SharedPreferences.setMockInitialValues({'mode': 'buyer'});
      final prefs = await SharedPreferences.getInstance();
      final store = MarketStore(prefs);
      addTearDown(store.dispose);

      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(KarigarApp(store: store));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -180));
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Clay diya set'));

      // Multi-image carousel over Product.effectiveMedia.
      expect(find.text('1/2'), findsOneWidget);
      await _tap(tester, find.byTooltip('Next photo'));
      expect(find.text('2/2'), findsOneWidget);
      await _tap(tester, find.byTooltip('Previous photo'));
      expect(find.text('1/2'), findsOneWidget);

      // Stock, description, craft story, and artisan details.
      expect(find.text('In stock (10 available)'), findsOneWidget);
      expect(find.text('Craft story'), findsOneWidget);
      expect(find.textContaining('wheel-thrown terracotta'), findsOneWidget);
      expect(find.textContaining('Artisan: Lakshmi'), findsOneWidget);

      // Save toggle right on ProductDetailPage.
      await _tap(tester, find.byTooltip('Save'));
      expect(store.isSaved(catalog.first), isTrue);

      // Storefront link opens ArtisanShopPage.
      await _tap(tester, find.text('Visit shop'));
      expect(find.byType(ArtisanShopPage), findsOneWidget);
      expect(find.text('Lakshmi Pottery'), findsWidgets);

      // Switch to Hindi and confirm localized storefront & detail copy.
      await tester.pageBack();
      await tester.pumpAndSettle();
      await store.setLanguage(true);
      await tester.pumpAndSettle();
      expect(find.text('शिल्प की कहानी'), findsOneWidget);
      expect(find.text('दुकान देखें'), findsOneWidget);
    },
  );

  testWidgets('sold-out listing disables checkout and cart on wide desktop', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'mode': 'buyer'});
    final prefs = await SharedPreferences.getInstance();
    final soldOut = catalog.first.copyWith(stockCount: 0);
    final lowStock = catalog[2].copyWith(stockCount: 2);
    final catalogRepo = LocalCatalogRepository(
      preferences: LocalPreferencesRepository(prefs),
      initialProducts: [soldOut, lowStock],
    );
    final store = MarketStore(prefs, catalogRepository: catalogRepo);
    addTearDown(store.dispose);

    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: marketTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ProductDetailPage(item: soldOut, store: store),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Out of stock'), findsOneWidget);
    final addBtn = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, 'Add to cart'),
    );
    final buyBtn = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Demo checkout'),
    );
    expect(addBtn.onPressed, isNull);
    expect(buyBtn.onPressed, isNull);

    // Low-stock listing displays Only N left pill.
    await tester.pumpWidget(
      MaterialApp(
        theme: marketTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ProductDetailPage(item: lowStock, store: store),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Only 2 left'), findsOneWidget);
  });
}
