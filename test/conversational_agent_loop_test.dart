import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/main.dart';
import 'package:karigar/src/features/backend/local/local_auth_repository.dart';
import 'package:karigar/src/features/backend/local/local_catalog_repository.dart';
import 'package:karigar/src/features/backend/local/local_order_repository.dart';
import 'package:karigar/src/features/backend/local/local_preferences_repository.dart';
import 'package:karigar/src/features/backend/local/local_seller_repository.dart';
import 'package:karigar/src/features/backend/voice/supabase_voice_assistant.dart';
import 'package:karigar/src/features/backend/voice/supabase_voice_transport.dart';
import 'package:karigar/src/market.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ConversationalFakeTransport implements SupabaseVoiceTransport {
  int confirmExecutions = 0;
  int cancelExecutions = 0;

  @override
  Future<bool> supports(String capability) async => false;

  @override
  Future<Map<String, dynamic>> invoke(
    String function, {
    required Object body,
    Map<String, String>? headers,
  }) async {
    final req = body as Map<String, dynamic>;
    if (function == 'actions-execute') {
      if (req['decision'] == true) {
        confirmExecutions++;
      } else {
        cancelExecutions++;
      }
      return {
        'kind': 'confirmationReply',
        'intent': 'createProduct',
        'entityId': 'prod-1',
      };
    }

    final text = '${req['transcript'] ?? ''}';
    if (text.contains('name:')) {
      return {
        'kind': 'confirmation',
        'intent': 'createProduct',
        'pendingActionId': 'act-99',
        'conversationToken': 'tok-3',
        'slots': {
          'name': 'Black clay kulhad',
          'price': 250,
          'quantity': 12,
          'category': 'pottery',
        },
        'steps': [
          {'key': 'name', 'status': 'corrected', 'value': 'Black clay kulhad'},
          {'key': 'price', 'status': 'corrected', 'value': 250},
          {'key': 'quantity', 'status': 'filled', 'value': 12},
          {'key': 'category', 'status': 'corrected', 'value': 'pottery'},
        ],
        'changedSlots': const ['name', 'price', 'category'],
        'missingSlots': const [],
        'replyText': 'Here is the summary. Shall I save this?',
        'summaryText': 'Name: Black clay kulhad · Price: ₹250 · Stock: 12 · Category: Pottery',
      };
    }
    if (text.contains('kulhad')) {
      return {
        'kind': 'clarify',
        'intent': 'createProduct',
        'field': 'price',
        'clarifyToken': 'tok-1',
        'conversationToken': 'tok-1',
        'steps': [
          {'key': 'name', 'status': 'filled', 'value': 'Clay kulhad'},
          {'key': 'price', 'status': 'missing'},
          {'key': 'quantity', 'status': 'missing'},
          {'key': 'category', 'status': 'missing'},
        ],
        'changedSlots': const [],
        'missingSlots': const ['price', 'quantity', 'category'],
        'replyText': 'What price in rupees?',
      };
    }
    if (text.contains('textile')) {
      return {
        'kind': 'clarify',
        'intent': 'createProduct',
        'field': 'description',
        'clarifyToken': 'tok-2',
        'conversationToken': 'tok-2',
        'steps': [
          {'key': 'name', 'status': 'filled', 'value': 'Clay kulhad'},
          {'key': 'price', 'status': 'filled', 'value': 200},
          {'key': 'quantity', 'status': 'filled', 'value': 12},
          {'key': 'category', 'status': 'corrected', 'value': 'textiles'},
        ],
        'changedSlots': const ['category'],
        'missingSlots': const ['description'],
        'replyText': 'Updated category to Textiles. Add description or skip.',
      };
    }
    return {
      'kind': 'cancelled',
      'intent': 'unknown',
      'conversationToken': null,
    };
  }
}

void main() {
  testWidgets(
    'checklist updates per turn, mid-flow step tap & correction updates card, confirm writes once, cancel writes nothing',
    (tester) async {
      SharedPreferences.setMockInitialValues({'mode': 'seller'});
      final prefs = await SharedPreferences.getInstance();
      final transport = _ConversationalFakeTransport();
      const seller = UserAccount(
        id: 'seller-loop-1',
        displayName: 'Meera',
        authStatus: AuthStatus.authenticated,
        isDemo: false,
        roles: {UserRole.buyer, UserRole.seller},
      );
      final auth = LocalAuthRepository(initialUser: seller);
      final store = MarketStore(
        prefs,
        isDemo: false,
        authRepository: auth,
        sellerRepository: LocalSellerRepository(),
        catalogRepository: LocalCatalogRepository(
          preferences: LocalPreferencesRepository(prefs),
        ),
        orderRepository: LocalOrderRepository(prefs),
        voiceAssistant: SupabaseVoiceAssistant(transport),
      );
      addTearDown(store.dispose);

      await tester.binding.setSurfaceSize(const Size(430, 960));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(KarigarApp(store: store));
      await tester.pumpAndSettle();

      // Turn 1: Start product creation -> Name ticked in checklist.
      await tester.tap(find.byTooltip('Ask the studio').hitTestable().first);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).last,
        'Naya product add karo, Clay kulhad',
      );
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Name · Clay kulhad'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('What price in rupees?'),
        ),
        findsAtLeastNWidgets(1),
      );

      // Turn 2: Mixed input "bhai category to textile hai" renders UI-language "Textiles".
      await tester.enterText(
        find.byType(TextField).last,
        'bhai category to textile hai',
      );
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Category · Textiles'),
        ),
        findsOneWidget,
      );

      // Tap earlier Name step row -> prefills "name: " for inline step correction.
      final nameStepInSheet = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Name · Clay kulhad'),
      );
      await tester.ensureVisible(nameStepInSheet);
      await tester.pumpAndSettle();
      await tester.tap(nameStepInSheet);
      await tester.pumpAndSettle();
      final field = tester.widget<TextField>(find.byType(TextField).last);
      expect(field.controller?.text, 'name: ');

      // Correct step 1 + price + category -> Summary card shows in English, Confirm writes once.
      await tester.enterText(
        find.byType(TextField).last,
        'name: Black clay kulhad',
      );
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Review voice action'), findsOneWidget);
      expect(find.text('Category: Pottery'), findsOneWidget);
      expect(transport.confirmExecutions, 0);

      await tester.tap(find.text('Confirm and save'));
      await tester.pumpAndSettle();
      expect(transport.confirmExecutions, 1);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      // Cancel flow ("बस") executes zero additional writes.
      await tester.tap(find.byTooltip('Ask the studio').hitTestable().first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'बस');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(transport.confirmExecutions, 1);
      expect(transport.cancelExecutions, 0);
    },
  );
}
