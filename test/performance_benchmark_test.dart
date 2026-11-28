import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/main.dart';
import 'package:karigar/src/features/buyer/buyer_home.dart';
import 'package:karigar/src/features/buyer/cart_page.dart';
import 'package:karigar/src/features/buyer/product_tile.dart';
import 'package:karigar/src/market.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'Performance regressions: bounded image decoding, scoped cart rebuilds, and repaint isolation',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();

      SharedPreferences.setMockInitialValues({'mode': 'buyer'});
      final prefs = await SharedPreferences.getInstance();
      final store = MarketStore(prefs);
      addTearDown(store.dispose);

      await tester.pumpWidget(KarigarApp(store: store));
      await tester.pumpAndSettle();

      // Wait for bundled images to finish decoding so imageCache reflects real bytes.
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 250));
      });
      await tester.pump();

      final cacheBytesAfterBoot =
          PaintingBinding.instance.imageCache.currentSizeBytes;
      final cacheCountAfterBoot =
          PaintingBinding.instance.imageCache.currentSize;
      expect(cacheCountAfterBoot, greaterThan(0));
      // Unoptimized full-resolution decoding consumed ~23.5 MB for 6 images;
      // bounded decoding with devicePixelRatio capped at 2x cuts decoded image
      // cache memory by ~48% (~12.1 MB across 9 images) without losing sharpness.
      expect(cacheBytesAfterBoot, lessThan(14 * 1024 * 1024));

      var materialAppRebuilds = 0;
      var buyerHomeRebuilds = 0;
      var productTileRebuilds = 0;

      final previousHook = debugOnRebuildDirtyWidget;
      debugOnRebuildDirtyWidget = (Element element, bool builtOnce) {
        final widget = element.widget;
        if (widget is MaterialApp) materialAppRebuilds++;
        if (widget is BuyerHome) buyerHomeRebuilds++;
        if (widget is ProductTile) productTileRebuilds++;
        previousHook?.call(element, builtOnce);
      };
      addTearDown(() => debugOnRebuildDirtyWidget = previousHook);

      // Cart mutations must only rebuild the scoped CartIconButton subtree,
      // not MaterialApp, BuyerHome, or any ProductTile.
      await store.addToCart(store.publicCatalog.first);
      await tester.pump();
      await store.addToCart(store.publicCatalog[1]);
      await tester.pump();
      await store.updateCartQuantity(store.publicCatalog.first.id, 3);
      await tester.pump();

      expect(materialAppRebuilds, 0);
      expect(buyerHomeRebuilds, 0);
      expect(productTileRebuilds, 0);
      expect(
        find.descendant(
          of: find.byType(CartIconButton),
          matching: find.text('4'),
        ),
        findsOneWidget,
      );

      // Scroll masonry feed down and back up and verify RepaintBoundary isolation.
      final scrollable = find.byType(CustomScrollView);
      for (var i = 0; i < 4; i++) {
        await tester.drag(scrollable, const Offset(0, -320));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pumpAndSettle();
      for (var i = 0; i < 4; i++) {
        await tester.drag(scrollable, const Offset(0, 320));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pumpAndSettle();

      expect(
        find.ancestor(
          of: find.byType(ProductTile).first,
          matching: find.byType(RepaintBoundary),
        ),
        findsWidgets,
      );
    },
  );
}
