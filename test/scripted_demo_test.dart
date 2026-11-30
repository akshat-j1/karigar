import 'package:flutter/foundation.dart' show debugPrintSynchronously;
import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/main.dart' as app;
import 'package:karigar/src/core/contracts/contracts.dart';
import 'package:karigar/src/core/contracts/seller_tools.dart';
import 'package:karigar/src/core/market_store.dart';
import 'package:karigar/src/core/widgets/demo_reset_logo.dart';
import 'package:karigar/src/features/backend/local/local_auth_repository.dart';
import 'package:karigar/src/features/backend/local/local_cart_repository.dart';
import 'package:karigar/src/features/backend/local/local_order_repository.dart';
import 'package:karigar/src/features/backend/local/seed_data.dart';
import 'package:karigar/src/features/backend/voice/local_voice_assistant.dart';
import 'package:karigar/src/features/backend/voice/scripted_demo_assistant.dart';
import 'package:karigar/src/features/seller/seller_home.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FallbackProbe extends LocalVoiceAssistant {
  final inputs = <String>[];

  @override
  Future<VoiceResponse> processCommand(
    VoiceCommand command, {
    int todayOrderCount = 0,
  }) {
    inputs.add(command.rawText);
    return super.processCommand(command, todayOrderCount: todayOrderCount);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Continue in demo persists entry and the logo resets rehearsal data',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await app.main();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profile').hitTestable().first);
      await tester.pumpAndSettle();
      final entry = find.text('Continue in demo mode');
      await tester.ensureVisible(entry);
      await tester.tap(entry);
      await tester.pumpAndSettle();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('continueInDemoMode'), isTrue);
      final seller = find.byType(SellerHome);
      final beforeReset = tester.widget<SellerHome>(seller).store;
      expect(beforeReset.currentUser?.id, recordingSeller.id);
      final shopPrompt = await tester.runAsync(
        () => beforeReset.askSellerStudio(
          'अरे, नमस्ते साथी, मेरी नई दुकान बनानी है!',
        ),
      );
      expect(
        shopPrompt?.demoTurn?.reply,
        'Hello Meera! What should we name your shop?',
      );
      await beforeReset.setLanguageCode('hi');
      final cityPrompt = await tester.runAsync(
        () => beforeReset.askSellerStudio('MEERA POTERY!'),
      );
      expect(cityPrompt?.demoTurn?.reply, 'ठीक है। दुकान किस शहर में है?');
      expect(cityPrompt?.demoTurn?.steps['name'], 'मीरा पॉटरी');
      expect(beforeReset.activeShop, isNull);
      await beforeReset.setLanguageCode('en');
      await tester.pumpAndSettle();
      await beforeReset.createShop('Retake', 'Meera');
      expect(beforeReset.activeShop, isNotNull);

      await tester.longPress(find.byType(DemoResetLogo).hitTestable().first);
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, 'Reset recording demo'),
      );
      await tester.pumpAndSettle();
      final afterReset = tester.widget<SellerHome>(seller).store;
      expect(afterReset.currentUser?.id, recordingSeller.id);
      expect(afterReset.activeShop, isNull);
      expect(prefs.getBool('continueInDemoMode'), isTrue);
      await afterReset.setLanguageCode('hi');
      await tester.pumpWidget(const SizedBox.shrink());
      await app.main();
      await tester.pumpAndSettle();
      final restored = tester.widget<SellerHome>(seller).store;
      expect(restored.isScriptedDemo, isTrue);
      expect(restored.languageCode, 'hi');
    },
  );

  for (final language in ['en', 'hi']) {
    test('recording script in $language keeps confirmation, review and checkout', () async {
      SharedPreferences.setMockInitialValues({'language_code': language});
      final prefs = await SharedPreferences.getInstance();
      final fallback = _FallbackProbe();
      late final MarketStore demo;
      final assistant = ScriptedDemoAssistant(
        loadScript: DemoScriptLine.load,
        fallback: fallback,
        commit: (action, slots) => demo.commitDemoVoice(action, slots),
        ordersToday: () => demo.sellerOrders,
        findKulhad: () => demo.sellerProducts.singleOrNull,
        think: () async {},
      );
      demo = MarketStore(
        prefs,
        isScriptedDemo: true,
        authRepository: LocalAuthRepository(initialUser: recordingSeller),
        voiceAssistant: assistant,
        orderRepository: LocalOrderRepository(null),
        cartRepository: LocalCartRepository(),
      );
      addTearDown(demo.dispose);
      expect(demo.currentUser?.displayName, 'Meera');
      expect(demo.saathiTourCompleted, isTrue);
      expect(demo.activeShop, isNull);

      Future<VoiceResponse> say(String utterance, String en, String hi) async {
        final response = await demo.askSellerStudio(utterance);
        expect(
          response.demoTurn?.reply,
          language == 'en' ? en : hi,
          reason: utterance,
        );
        if (const bool.fromEnvironment('AUDIT_DEMO_TRACE')) {
          final steps = response.demoTurn?.steps;
          final pending = steps?.keys
              .where((field) => steps[field] == null)
              .firstOrNull;
          debugPrintSynchronously(
            'DEMO[$language] $utterance | pending=$pending | slots=${response.parameters} | reply=${response.demoTurn?.reply} | steps=$steps | summary=${response.demoTurn?.summary} | confirmation=${response.requiresConfirmation}',
          );
        }
        return response;
      }

      await say(
        'अरे, नमस्ते साथी, मेरी नई दुकान बनानी है!',
        'Hello Meera! What should we name your shop?',
        'नमस्ते मीरा जी! दुकान का नाम क्या रखना है?',
      );
      await say(
        'MEERA POTERY!',
        'Okay. Which city is your shop in?',
        'ठीक है। दुकान किस शहर में है?',
      );
      final shopReview = await say(
        'Jaipur mein hai, aur kaam mitti ke bartan ka hai',
        'Got it. Jaipur, pottery. Shall I create the shop?',
        'समझ गया। जयपुर, मिट्टी के बर्तन। सब सही है, बना दूँ?',
      );
      expect(shopReview.requiresConfirmation, isTrue);
      expect(demo.activeShop, isNull);
      final invalidConfirmation = await demo.askSellerStudio('no confirm');
      expect(invalidConfirmation.demoTurn, isNull);
      expect(demo.activeShop, isNull);
      final shopYes = await say(
        'हाँ बना दो',
        'Your shop Meera Pottery has been created.',
        'आपकी दुकान मीरा पॉटरी बन गई है।',
      );
      expect(
        shopYes.confirmation?.pendingActionId,
        shopReview.confirmation?.pendingActionId,
      );
      expect(demo.activeShop, isNull);
      final shopId = shopYes.confirmation!.pendingActionId;
      await demo.confirmSellerVoice(shopId, confirmed: true);
      await expectLater(
        demo.confirmSellerVoice(shopId, confirmed: true),
        throwsStateError,
      );
      expect(demo.activeShop?.approvalStatus, SellerApprovalStatus.pending);

      await say(
        'एक नया प्रोडक्ट जोड़ो, हाथ से बना मिट्टी का कुल्हड़',
        'How much should the kulhad cost?',
        'कुल्हड़ की कीमत कितनी रखनी है?',
      );
      await say(
        'ek kulhad ka daam do sau rupaye',
        '₹200. How many pieces are there?',
        '₹200। कितने पीस हैं?',
      );
      await say(
        'बारह पीस हैं',
        '12 pieces. Which category should I use?',
        '12 पीस। कैटेगरी क्या रखें?',
      );
      final category = await say(
        'bhai category to textile hai',
        'Okay, textiles.',
        'ठीक है, कैटेगरी वस्त्र।',
      );
      expect(category.demoTurn?.steps['category'], 'textiles');
      final productReview = await say(
        'नहीं नहीं, कीमत दो सौ पचास कर दो और कैटेगरी मिट्टी के बर्तन',
        'Updated. The price is ₹250 and the category is pottery.',
        'ठीक किया। कीमत ₹250 और कैटेगरी मिट्टी के बर्तन।',
      );
      expect(
        productReview.demoTurn?.summary,
        language == 'en'
            ? 'Here is the summary. Shall I add it?'
            : 'यह रहा सारांश। जोड़ दूँ?',
      );
      expect(productReview.demoTurn?.changed, {'price', 'category'});
      expect(productReview.demoTurn?.steps, containsPair('quantity', 12));
      expect(productReview.requiresConfirmation, isTrue);
      expect(demo.sellerProducts, isEmpty);
      final productYes = await say(
        'हाँ जोड़ दो',
        'The kulhad was added and sent for review.',
        'कुल्हड़ जोड़ दिया गया। अब यह जाँच के लिए गया है।',
      );
      expect(demo.sellerProducts, isEmpty);
      await demo.confirmSellerVoice(
        productYes.confirmation!.pendingActionId,
        confirmed: true,
      );
      final listing = demo.sellerProducts.single;
      expect(listing.moderationStatus, ProductModerationStatus.pendingReview);
      expect(listing.price, 250);
      expect(listing.stockCount, 12);
      expect(listing.category, Category.pottery);
      bool listingIsPublic() =>
          demo.publicCatalog.any((item) => item.id == listing.id);
      expect(listingIsPublic(), isFalse);
      expect(() => demo.pendingReviews(ReviewTarget.product), throwsStateError);
      await demo.openDemoReview(() async {
        final products = await demo.pendingReviews(ReviewTarget.product);
        await demo.review(products.single, approved: true);
        expect(listingIsPublic(), isFalse);
        final shops = await demo.pendingReviews(ReviewTarget.seller);
        await demo.review(shops.single, approved: true);
      });
      expect(demo.canReview, isFalse);
      expect(listingIsPublic(), isTrue);
      await demo.switchTo(Experience.buyer);
      await demo.addToCart(demo.publicCatalog.first);
      final result = await demo.checkoutCart();
      expect(result.isComplete, isTrue);
      expect(demo.buyerOrders.single.items.single.productId, listing.id);
      await demo.switchTo(Experience.seller);
      await say(
        'आज कितने ऑर्डर आए?',
        "Today's order count is 1. Clay kulhad, ₹250.",
        'आज आपके 1 ऑर्डर आए हैं, मिट्टी का कुल्हड़, ₹250।',
      );
      final priceReview = await say(
        'अब कुल्हड़ की कीमत तीन सौ कर दो',
        'Shall I change the kulhad price from ₹250 to ₹300?',
        'कुल्हड़ की कीमत ₹250 से ₹300 कर दूँ?',
      );
      expect(priceReview.requiresConfirmation, isTrue);
      final cancelled = await say(
        'रहने दो',
        'Okay, nothing changed.',
        'ठीक है, कुछ नहीं बदला।',
      );
      await demo.confirmSellerVoice(
        cancelled.confirmation!.pendingActionId,
        confirmed: false,
      );
      expect(demo.sellerProducts.single.price, 250);
      await expectLater(
        demo.confirmSellerVoice(
          priceReview.confirmation!.pendingActionId,
          confirmed: true,
        ),
        throwsStateError,
      );

      const unknown = 'What time does the train leave?';
      final missed = await demo.askSellerStudio(unknown);
      expect(missed.demoTurn, isNull);
      expect(fallback.inputs, ['no confirm', unknown]);
    });
  }
}
