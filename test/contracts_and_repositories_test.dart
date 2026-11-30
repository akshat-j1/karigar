import 'dart:convert';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/src/core/contracts/contracts.dart';
import 'package:karigar/src/core/localization/language_capabilities.dart';
import 'package:karigar/src/features/backend/local/local_catalog_repository.dart';
import 'package:karigar/src/features/backend/local/local_order_repository.dart';
import 'package:karigar/src/features/backend/local/seed_data.dart';
import 'package:karigar/src/features/backend/voice/local_voice_assistant.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('LanguageCapabilities and formatting', () {
    test('resolves supported locales and falls back safely to English', () {
      expect(
        LanguageCapabilities.resolveSupportedLocale('en'),
        const Locale('en'),
      );
      expect(
        LanguageCapabilities.resolveSupportedLocale('hi_IN'),
        const Locale('hi'),
      );
      expect(
        LanguageCapabilities.resolveSupportedLocale('ta'),
        const Locale('en'),
      );
      expect(
        LanguageCapabilities.resolveSupportedLocale(null),
        const Locale('en'),
      );
    });

    test('tracks UI, STT, AI, and TTS capabilities independently', () {
      final hi = LanguageCapabilities.optionFor('hi');
      expect(hi.interfaceSupport, CapabilitySupport.implemented);
      expect(hi.speechToTextSupport, CapabilitySupport.implemented);
      expect(hi.aiResponseSupport, CapabilitySupport.mocked);
      expect(hi.textToSpeechSupport, CapabilitySupport.implemented);
      expect(LanguageCapabilities.supportsTextToSpeech('en-IN'), isTrue);
      expect(LanguageCapabilities.supportsTextToSpeech('hi-IN'), isTrue);

      final marathi = LanguageCapabilities.all.firstWhere(
        (option) => option.code == 'mr',
      );
      expect(marathi.isSelectableInUi, isTrue);
      expect(marathi.interfaceSupport, CapabilitySupport.beta);
      expect(marathi.speechToTextSupport, CapabilitySupport.planned);
      expect(marathi.textToSpeechSupport, CapabilitySupport.unavailable);
    });

    test('formats INR amounts with Indian grouping in EN, HI, and MR', () {
      expect(rupees(249, languageCode: 'en'), '₹249');
      expect(rupees(1249, languageCode: 'en'), '₹1,249');
      expect(rupees(124900, languageCode: 'en'), '₹1,24,900');
      expect(rupees(1249, languageCode: 'hi'), '₹1,249');
      expect(rupees(124900, languageCode: 'mr'), '₹1,24,900');
    });
  });

  group('Seller and product moderation invariants', () {
    test(
      'allows sale only when both seller and product are approved with stock',
      () async {
        const approvedShop = SellerShop(
          id: 'shop_1',
          ownerUserId: 'user_1',
          shopName: 'Craft Co',
          artisanName: 'Asha',
          approvalStatus: SellerApprovalStatus.approved,
        );
        const pendingShop = SellerShop(
          id: 'shop_1',
          ownerUserId: 'user_1',
          shopName: 'Craft Co',
          artisanName: 'Asha',
          approvalStatus: SellerApprovalStatus.pending,
        );

        const approvedProduct = Product(
          'p1',
          'Pot',
          'मटका',
          499,
          Category.pottery,
          'diyas',
          1.0,
          shop: 'Craft Co',
          shopId: 'shop_1',
          moderationStatus: ProductModerationStatus.approved,
          stockCount: 5,
        );
        final draftProduct = approvedProduct.copyWith(
          moderationStatus: ProductModerationStatus.draft,
        );
        final outOfStockProduct = approvedProduct.copyWith(stockCount: 0);

        expect(approvedProduct.isOfferedForSale(approvedShop), isTrue);
        expect(approvedProduct.isOfferedForSale(pendingShop), isFalse);
        expect(draftProduct.isOfferedForSale(approvedShop), isFalse);
        expect(outOfStockProduct.isOfferedForSale(approvedShop), isFalse);

        final repo = LocalCatalogRepository(
          initialShops: [
            approvedShop,
            pendingShop.copyWith(id: 'shop_2'),
          ],
          initialProducts: [
            approvedProduct,
            draftProduct.copyWith(id: 'p2'),
            approvedProduct.copyWith(id: 'p3', shopId: 'shop_2'),
          ],
        );
        final publicItems = await repo.listPublicCatalog();
        expect(publicItems.map((p) => p.id), ['p1']);
        final sellerItems = await repo.listSellerProducts('shop_1');
        expect(sellerItems.map((p) => p.id), ['p1', 'p2']);
      },
    );
  });

  group('Cart, Order, and local persistence', () {
    test(
      'computes cart totals and serializes multi-item and legacy orders',
      () async {
        final catalog = LocalCatalogRepository().currentPublicCatalog;
        final diya = catalog.first;
        final vase = catalog[2];
        final cart = const Cart()
            .addItem(diya, quantity: 2)
            .addItem(vase, quantity: 1);
        expect(cart.totalItems, 3);
        expect(cart.subtotalInr, diya.price * 2 + vase.price);

        final updated = cart.updateQuantity(diya.id, 1).removeItem(vase.id);
        expect(updated.totalItems, 1);
        expect(updated.subtotalInr, diya.price);

        final now = DateTime.utc(2026, 11, 28, 10, 0);
        SharedPreferences.setMockInitialValues({
          'orders': [
            jsonEncode({'id': 'diyas', 'date': now.toIso8601String()}),
            'not-valid-json',
          ],
        });
        final prefs = await SharedPreferences.getInstance();
        final orderRepo = LocalOrderRepository(prefs);

        expect(orderRepo.cachedOrders.length, 1);
        expect(orderRepo.cachedOrders.single.items.single.productId, 'diyas');

        final cartOrder = await orderRepo.placeCartOrder(
          buyerUserId: demoBuyerUserId,
          cart: cart,
          now: now,
        );
        expect(cartOrder.totalQuantity, 3);
        expect(cartOrder.totalInr, diya.price * 2 + vase.price);

        final reloaded = LocalOrderRepository(prefs);
        expect(reloaded.cachedOrders.length, 2);
        expect(reloaded.cachedOrders.last.totalInr, cartOrder.totalInr);
      },
    );
  });

  group('LocalVoiceAssistant contract behavior', () {
    const assistant = LocalVoiceAssistant();

    test('diya search matches listing titles without seeded identifiers', () {
      expect(
        'clay diya'.contains(assistant.normalizeBuyerQuery('show me diyas')),
        isTrue,
      );
      expect(
        'मिट्टी के दीये'.contains(assistant.normalizeBuyerQuery('दीये दिखाओ')),
        isTrue,
      );
    });

    test('normalizes buyer queries and resolves seller intents', () async {
      expect(assistant.normalizeBuyerQuery('show me diyas'), 'diy');
      expect(assistant.normalizeBuyerQuery('साड़ी दिखाओ'), 'textiles');
      expect(
        assistant.parseSellerIntent('आज कितने ऑर्डर आए?'),
        SellerIntent.todayOrders,
      );
      expect(
        assistant.parseSellerIntent('show orders'),
        SellerIntent.showOrders,
      );

      final reply = await assistant.processCommand(
        const VoiceCommand(
          rawText: 'How many orders today?',
          scope: VoiceScope.seller,
          languageCode: 'en',
        ),
        todayOrderCount: 2,
      );
      expect(reply.isSimulated, isTrue);
      expect(reply.action, VoiceActionType.replyOnly);
      expect(reply.messageEn, 'You received 2 demo orders today.');

      final emptyReply = await assistant.processCommand(
        const VoiceCommand(
          rawText: '   ',
          scope: VoiceScope.seller,
          languageCode: 'hi',
        ),
      );
      expect(emptyReply.status, VoiceSessionState.failed);
    });
  });
}
