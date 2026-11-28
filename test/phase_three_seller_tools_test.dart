import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:karigar/main.dart';
import 'package:karigar/src/core/contracts/contracts.dart';
import 'package:karigar/src/core/contracts/seller_tools.dart';
import 'package:karigar/src/core/photos/photo_preparation.dart';
import 'package:karigar/src/core/market_store.dart';
import 'package:karigar/src/features/backend/local/local_auth_repository.dart';
import 'package:karigar/src/features/backend/local/local_catalog_repository.dart';
import 'package:karigar/src/features/backend/local/local_seller_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Uint8List photoFixture() {
  final photo = image.Image(width: 800, height: 800);
  for (final pixel in photo) {
    final value = ((pixel.x ~/ 20 + pixel.y ~/ 20) % 2) * 170 + 35;
    pixel.setRgb(value, value, value);
  }
  return image.encodePng(photo);
}

Future<void> tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  test(
    'quality coaching uses original dimensions and encodes a bounded JPEG',
    () async {
      final dark = image.Image(width: 900, height: 780);
      for (final pixel in dark) {
        pixel.setRgb(20, 20, 20);
      }
      final prepared = await prepareProductPhoto(image.encodePng(dark));
      expect(prepared.jpeg.length, lessThanOrEqualTo(maxProductPhotoBytes));
      expect(prepared.report.width, 900);
      expect(
        prepared.report.issues,
        containsAll([PhotoIssue.tooDark, PhotoIssue.flat, PhotoIssue.blurry]),
      );
      expect(prepared.report.issues, isNot(contains(PhotoIssue.tooSmall)));
      expect(analyzeProductPhoto(photoFixture()).report.isAcceptable, isTrue);
    },
  );

  testWidgets(
    'guided seller onboarding, private photo and separate admin approvals',
    (tester) async {
      SharedPreferences.setMockInitialValues({'mode': 'seller'});
      final prefs = await SharedPreferences.getInstance();
      final shops = LocalSellerRepository(initialShops: []);
      final catalog = LocalCatalogRepository(
        initialProducts: [],
        initialShops: [],
      );
      final seller = MarketStore(
        prefs,
        isDemo: false,
        sellerRepository: shops,
        catalogRepository: catalog,
        authRepository: LocalAuthRepository(
          initialUser: const UserAccount(
            id: 'seller',
            displayName: 'Ravi',
            isDemo: false,
          ),
        ),
      );
      addTearDown(seller.dispose);
      await tester.binding.setSurfaceSize(const Size(430, 960));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        KarigarApp(key: const ValueKey('seller'), store: seller),
      );
      await tester.pumpAndSettle();
      await tap(tester, find.widgetWithText(NavigationDestination, 'Shop'));
      expect(find.text('Admin review'), findsNothing);
      await tap(tester, find.text('Seller verification'));
      for (final field in ['Clay Studio', 'Ravi', 'Jaipur']) {
        await tester.enterText(find.byType(TextField), field);
        await tester.pumpAndSettle();
        await tap(tester, find.text('Continue'));
      }
      expect(find.textContaining('Optional sample ID'), findsOneWidget);
      await tap(tester, find.text('Submit for review'));
      expect(seller.activeShop!.approvalStatus, SellerApprovalStatus.pending);
      expect(seller.activeShop!.city, 'Jaipur');
      expect(seller.activeShop!.categories, [Category.pottery]);

      await seller.createProduct(
        titleEn: 'Photo bowl',
        titleHi: 'कटोरा',
        category: Category.pottery,
        price: 220,
        stock: 2,
      );
      await seller.uploadProductPhoto(
        seller.sellerProducts.single,
        analyzeProductPhoto(photoFixture()),
      );
      await tester.pumpAndSettle();
      expect(seller.sellerProducts.single.media, hasLength(1));
      expect(catalog.currentPublicCatalog, isEmpty);

      final admin = MarketStore(
        prefs,
        isDemo: false,
        sellerRepository: shops,
        catalogRepository: catalog,
        authRepository: LocalAuthRepository(
          initialUser: const UserAccount(
            id: 'admin',
            displayName: 'Admin',
            roles: {UserRole.admin},
            isDemo: false,
          ),
        ),
      );
      addTearDown(admin.dispose);
      await tester.pumpWidget(
        KarigarApp(key: const ValueKey('admin'), store: admin),
      );
      await tester.pumpAndSettle();
      await tap(tester, find.widgetWithText(NavigationDestination, 'Shop'));
      await tap(tester, find.text('Admin review'));
      await tap(tester, find.widgetWithText(FilledButton, 'Approve'));
      await tap(tester, find.widgetWithText(FilledButton, 'Approve').last);
      expect(
        (await shops.getShopForOwner('seller'))!.approvalStatus,
        SellerApprovalStatus.approved,
      );
      expect(catalog.currentPublicCatalog, isEmpty);

      await tap(tester, find.text('Product queue'));
      await tap(tester, find.widgetWithText(FilledButton, 'Approve'));
      await tap(tester, find.widgetWithText(FilledButton, 'Approve').last);
      expect(catalog.currentPublicCatalog.single.en, 'Photo bowl');
    },
  );

  testWidgets('sign-out closes the private ledger route', (tester) async {
    SharedPreferences.setMockInitialValues({'mode': 'seller'});
    final prefs = await SharedPreferences.getInstance();
    final store = MarketStore(
      prefs,
      isDemo: false,
      authRepository: LocalAuthRepository(
        initialUser: const UserAccount(
          id: 'seller',
          displayName: 'Seller',
          isDemo: false,
        ),
      ),
      sellerRepository: LocalSellerRepository(
        initialShops: [
          const SellerShop(
            id: 'shop',
            ownerUserId: 'seller',
            shopName: 'Clay Shop',
            artisanName: 'Ravi',
            isDemo: false,
          ),
        ],
      ),
    );
    addTearDown(store.dispose);
    await tester.pumpWidget(KarigarApp(store: store));
    await tester.pumpAndSettle();
    await store.addKhata('Private sample', 50, KhataDirection.theyOwe, null);
    await tap(tester, find.widgetWithText(NavigationDestination, 'Shop'));
    await tap(tester, find.text('Seller tools'));
    expect(find.textContaining('Private sample'), findsOneWidget);
    await store.signOut();
    await tester.pumpAndSettle();
    expect(find.textContaining('Private sample'), findsNothing);
    expect(find.text('Seller tools'), findsNothing);
  });

  test(
    'demo order depletes stock across restart and cancellation restores it',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = MarketStore(prefs);
      addTearDown(store.dispose);
      final original = store.sellerProducts.first;
      await store.setSellerStock(original, 1);
      final listing = store.sellerProducts.first;
      await store.checkout(listing);
      expect(store.publicCatalog.any((item) => item.id == listing.id), isFalse);
      expect(store.sellerProducts.first.stockCount, 0);
      await expectLater(store.checkout(listing), throwsStateError);

      final persisted = MarketStore(prefs);
      addTearDown(persisted.dispose);
      expect(
        persisted.sellerProducts.first.stockCount,
        original.stockCount - 1,
      );
      final order = persisted.sellerOrderRecords.single;
      await persisted.transitionSellerOrder(order, OrderStatus.cancelled);
      expect(persisted.sellerProducts.first.stockCount, original.stockCount);
      await expectLater(
        persisted.transitionSellerOrder(order, OrderStatus.cancelled),
        throwsStateError,
      );
    },
  );
}
