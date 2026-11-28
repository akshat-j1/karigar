import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/main.dart';
import 'package:karigar/src/features/backend/local/local_order_repository.dart';
import 'package:karigar/src/features/backend/voice/local_voice_assistant.dart';
import 'package:karigar/src/features/backend/voice/recorded_speech_service.dart';
import 'package:karigar/src/features/backend/voice/supabase_voice_assistant.dart';
import 'package:karigar/src/features/backend/voice/supabase_voice_transport.dart';
import 'package:karigar/src/market.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _OfflineTransport implements SupabaseVoiceTransport {
  @override
  Future<Map<String, dynamic>> invoke(
    String function, {
    required Object body,
    Map<String, String>? headers,
  }) async => throw StateError('Offline fixture');

  @override
  Future<bool> supports(String capability) async => false;
}

class _VoiceFixture extends LocalVoiceAssistant {
  final commands = <VoiceCommand>[];
  final confirmed = <String>[];

  @override
  Future<VoiceResponse> processCommand(
    VoiceCommand command, {
    int todayOrderCount = 0,
  }) async {
    commands.add(command);
    if (command.rawText.contains('ऑर्डर')) {
      return super.processCommand(command, todayOrderCount: todayOrderCount);
    }
    final revised = command.conversationToken == 'first';
    if (revised) expect(command.rawText, 'नहीं, बीस नहीं, पच्चीस रुपये');
    final id = revised ? 'revised' : 'first';
    return voiceResponseFromJson({
      'kind': 'confirmation',
      'intent': 'createProduct',
      'pendingActionId': id,
      'conversationToken': id,
      'simpleMode': true,
      'slots': {
        'name': 'मिट्टी का कटोरा',
        'category': 'pottery',
        'price': revised ? 25 : 20,
      },
    });
  }

  @override
  Future<VoiceResponse> submitConfirmation({
    required String pendingActionId,
    required bool confirmed,
    String? conversationToken,
  }) async {
    if (confirmed) this.confirmed.add(pendingActionId);
    return voiceResponseFromJson({
      'kind': 'confirmationReply',
      'intent': 'createProduct',
    });
  }
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  test(
    'today orders counts checkouts rather than their individual lines',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final orders = LocalOrderRepository(prefs);
      final store = MarketStore(prefs, orderRepository: orders);
      addTearDown(store.dispose);
      final shopItems = store.sellerProducts;
      final cart = const Cart()
          .addItem(shopItems.first)
          .addItem(shopItems.last);
      final now = DateTime.now();
      await orders.placeCartOrder(buyerUserId: 'fixture', cart: cart, now: now);
      expect(store.ordersOn(now), hasLength(2));
      expect(store.orderCountOn(now), 1);
    },
  );
  test(
    'offline fallback answers read-only queries without confirming an action',
    () async {
      final assistant = SupabaseVoiceAssistant(_OfflineTransport());
      final answer = await assistant.processCommand(
        const VoiceCommand(
          rawText: 'aaj kitne orders',
          scope: VoiceScope.seller,
          languageCode: 'hi',
        ),
        todayOrderCount: 3,
      );
      expect(answer.intentName, 'todayOrders');
      expect(answer.isSimulated, isTrue);
      final correction = await assistant.processCommand(
        const VoiceCommand(
          rawText: 'पच्चीस रुपये',
          scope: VoiceScope.seller,
          languageCode: 'hi',
          conversationToken: 'fixture-action',
        ),
      );
      expect(correction.kind, VoiceResponseKind.retry);
      await expectLater(
        assistant.submitConfirmation(
          pendingActionId: 'fixture-action',
          confirmed: true,
        ),
        throwsStateError,
      );
    },
  );
  test(
    'recorder emits exactly one-channel 16 kHz PCM in a bounded WAV clip',
    () {
      final bytes = pcm16Wav(Uint8List.fromList([3, 4, 5, 6]));
      final header = ByteData.sublistView(bytes);
      expect(String.fromCharCodes(bytes.take(4)), 'RIFF');
      expect(header.getUint16(22, Endian.little), 1);
      expect(header.getUint32(24, Endian.little), 16000);
      expect(header.getUint32(40, Endian.little), 4);
      expect(bytes.sublist(44), [3, 4, 5, 6]);
      expect(() => pcm16Wav(Uint8List(800002)), throwsArgumentError);
    },
  );

  test('local intent rules classify English, Hindi and Hinglish', () {
    const local = LocalVoiceAssistant();
    expect(local.parseSellerIntent('create a shop'), SellerIntent.createShop);
    expect(
      local.parseSellerIntent('नया उत्पाद जोड़ो'),
      SellerIntent.createProduct,
    );
    expect(
      local.parseSellerIntent('aaj kitne orders'),
      SellerIntent.todayOrders,
    );
    expect(
      local.parseSellerIntent('aaj ki kamai'),
      SellerIntent.queryTodaySummary,
    );
  });

  testWidgets(
    'voice correction replaces the confirmation before the orders query',
    (tester) async {
      SharedPreferences.setMockInitialValues({'mode': 'seller'});
      final prefs = await SharedPreferences.getInstance();
      final voice = _VoiceFixture();
      final store = MarketStore(prefs, voiceAssistant: voice);
      addTearDown(store.dispose);
      await tester.binding.setSurfaceSize(const Size(430, 960));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(KarigarApp(store: store));
      await _tap(tester, find.byTooltip('Ask the studio'));
      await tester.enterText(find.byType(TextField), 'नया उत्पाद जोड़ो');
      await _tap(tester, find.text('Continue'));
      expect(find.text('Review voice action'), findsOneWidget);
      expect(voice.confirmed, isEmpty);
      await _tap(tester, find.text('Speak a correction'));
      await tester.enterText(
        find.byType(TextField),
        'नहीं, बीस नहीं, पच्चीस रुपये',
      );
      await _tap(tester, find.text('Continue'));
      expect(find.text('25'), findsOneWidget);
      await _tap(tester, find.text('Confirm and save'));
      expect(voice.confirmed, ['revised']);
      expect(find.text('Saved for review.'), findsOneWidget);
      await _tap(tester, find.text('Done'));
      await _tap(tester, find.byTooltip('Ask the studio'));
      await tester.enterText(find.byType(TextField), 'आज कितने ऑर्डर आए?');
      await _tap(tester, find.text('Continue'));
      expect(find.textContaining('0 demo orders'), findsOneWidget);
    },
  );
}
