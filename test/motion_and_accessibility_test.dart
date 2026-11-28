import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/l10n/app_localizations.dart';
import 'package:karigar/main.dart';
import 'package:karigar/src/core/theme/design.dart';
import 'package:karigar/src/features/buyer/artisan_shop_page.dart';
import 'package:karigar/src/features/buyer/cart_page.dart';
import 'package:karigar/src/features/buyer/product_detail_page.dart';
import 'package:karigar/src/features/buyer/product_tile.dart';
import 'package:karigar/src/market.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrapWithMedia({
  required Widget child,
  String languageCode = 'en',
  double textScale = 1.0,
  bool disableAnimations = false,
}) => MediaQuery(
  data: MediaQueryData(
    size: const Size(390, 844),
    textScaler: TextScaler.linear(textScale),
    disableAnimations: disableAnimations,
  ),
  child: MaterialApp(
    locale: LanguageCapabilities.resolveSupportedLocale(languageCode),
    supportedLocales: LanguageCapabilities.supportedUiLocales,
    localizationsDelegates: [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    home: child,
  ),
);

Future<MarketStore> _createStore({
  String languageCode = 'en',
  Experience? experience,
}) async {
  SharedPreferences.setMockInitialValues({'language_code': languageCode});
  final preferences = await SharedPreferences.getInstance();
  final store = MarketStore(preferences);
  if (experience != null) {
    store.switchTo(experience);
  }
  return store;
}

void main() {
  testWidgets(
    'motionDuration and adaptiveMarketRoute honor disableAnimations',
    (tester) async {
      Duration? normalDuration;
      Duration? reducedDuration;
      Route<void>? normalRoute;
      Route<void>? reducedRoute;

      await tester.pumpWidget(
        _wrapWithMedia(
          disableAnimations: false,
          child: Builder(
            builder: (context) {
              normalDuration = motionDuration(context);
              normalRoute = adaptiveMarketRoute(
                context,
                (_) => const Scaffold(body: Text('Next')),
              );
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(normalDuration, const Duration(milliseconds: 220));
      expect(
        (normalRoute as PageRouteBuilder<void>).transitionDuration,
        const Duration(milliseconds: 240),
      );

      await tester.pumpWidget(
        _wrapWithMedia(
          disableAnimations: true,
          child: Builder(
            builder: (context) {
              reducedDuration = motionDuration(context);
              reducedRoute = adaptiveMarketRoute(
                context,
                (_) => const Scaffold(body: Text('Next')),
              );
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(reducedDuration, Duration.zero);
      expect(
        (reducedRoute as PageRouteBuilder<void>).transitionDuration,
        Duration.zero,
      );
      expect(
        (reducedRoute as PageRouteBuilder<void>).reverseTransitionDuration,
        Duration.zero,
      );
    },
  );

  testWidgets('ProductTile Hero honors reduced motion and scopes tags', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final store = await _createStore(experience: Experience.buyer);
    addTearDown(store.dispose);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(390, 844),
          disableAnimations: false,
        ),
        child: KarigarApp(store: store),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Hero), findsWidgets);
    final firstTile = find.byType(ProductTile).first;
    await tester.ensureVisible(firstTile);
    await tester.tap(firstTile);
    await tester.pumpAndSettle();
    expect(find.byType(ProductDetailPage), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(390, 844),
          disableAnimations: true,
        ),
        child: KarigarApp(store: store),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Hero), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Interactive controls meet 48dp touch target and expose semantics',
    (tester) async {
      final store = await _createStore(experience: Experience.buyer);
      addTearDown(store.dispose);
      await store.addToCart(store.publicCatalog.first);

      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final semanticsHandle = tester.ensureSemantics();

      await tester.pumpWidget(KarigarApp(store: store));
      await tester.pumpAndSettle();

      // Cart icon badge meets 48dp minimum target and carries item count label.
      final cartButtonFinder = find.byType(CartIconButton);
      expect(cartButtonFinder, findsOneWidget);
      final cartSize = tester.getSize(cartButtonFinder);
      expect(cartSize.width, greaterThanOrEqualTo(kMinInteractiveDimension));
      expect(cartSize.height, greaterThanOrEqualTo(kMinInteractiveDimension));
      final cartNode = tester.getSemantics(cartButtonFinder);
      expect(cartNode.label, contains('1'));

      // Language switcher trigger keeps >= 48dp height.
      final langSize = tester.getSize(find.byType(LanguageMenu));
      expect(langSize.height, greaterThanOrEqualTo(kMinInteractiveDimension));

      // ProductTile save button and artisan shop link expose semantic labels.
      await tester.ensureVisible(find.byType(ProductTile).first);
      await tester.pumpAndSettle();
      final saveButtonContainer = find.descendant(
        of: find.byType(ProductTile).first,
        matching: find.byType(IconButton),
      );
      final saveSize = tester.getSize(saveButtonContainer.first);
      expect(saveSize.width, greaterThanOrEqualTo(kMinInteractiveDimension));
      expect(saveSize.height, greaterThanOrEqualTo(kMinInteractiveDimension));

      expect(find.bySemanticsLabel(RegExp(r'Open artisan shop')), findsWidgets);

      // Cart quantity/remove controls meet 48dp touch targets.
      await tester.tap(cartButtonFinder);
      await tester.pumpAndSettle();
      for (final icon in [
        Icons.remove_circle_outline,
        Icons.add_circle_outline,
        Icons.delete_outline,
      ]) {
        final size = tester.getSize(
          find.ancestor(
            of: find.byIcon(icon).first,
            matching: find.byType(IconButton),
          ),
        );
        expect(size.width, greaterThanOrEqualTo(kMinInteractiveDimension));
        expect(size.height, greaterThanOrEqualTo(kMinInteractiveDimension));
      }

      // ArtisanShopPage Follow toggle meets 48dp touch height.
      final item = store.publicCatalog.first;
      await tester.pumpWidget(
        _wrapWithMedia(
          child: ArtisanShopPage(
            shopId: item.shopId,
            store: store,
            initialShopName: item.shop,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final followFinder = find.byType(OutlinedButton);
      final followSize = tester.getSize(followFinder.first);
      expect(followSize.height, greaterThanOrEqualTo(kMinInteractiveDimension));
      semanticsHandle.dispose();
    },
  );

  testWidgets(
    'Welcome, BuyerHome, ProductDetail, ArtisanShop, Cart, and SellerHome do not overflow at 2.0x text scale across EN/HI/MR',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      for (final lang in ['en', 'hi', 'mr']) {
        final store = await _createStore(languageCode: lang);
        await store.addToCart(store.publicCatalog.first);

        // Welcome screen
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 844),
              textScaler: TextScaler.linear(2.0),
            ),
            child: KarigarApp(store: store),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Welcome ($lang)');

        // BuyerHome (includes stories row + masonry grid + header)
        store.switchTo(Experience.buyer);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'BuyerHome ($lang)');

        // SellerHome
        store.switchTo(Experience.seller);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'SellerHome ($lang)');

        // ProductDetailPage (stacks CTA buttons at 2.0x scale)
        final item = store.publicCatalog.first;
        await tester.pumpWidget(
          _wrapWithMedia(
            languageCode: lang,
            textScale: 2.0,
            child: ProductDetailPage(item: item, store: store),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: 'ProductDetailPage ($lang)',
        );

        // ArtisanShopPage (including stories row + header + follow CTA)
        await tester.pumpWidget(
          _wrapWithMedia(
            languageCode: lang,
            textScale: 2.0,
            child: ArtisanShopPage(
              shopId: item.shopId,
              store: store,
              initialShopName: item.shop,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: 'ArtisanShopPage ($lang)',
        );

        // CartPage
        await tester.pumpWidget(
          _wrapWithMedia(
            languageCode: lang,
            textScale: 2.0,
            child: CartPage(store: store),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'CartPage ($lang)');

        store.dispose();
      }
    },
  );
}
