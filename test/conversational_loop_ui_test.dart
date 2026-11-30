import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:karigar/l10n/app_localizations.dart';
import 'package:karigar/main.dart';
import 'package:karigar/src/core/contracts/contracts.dart';
import 'package:karigar/src/core/market_store.dart';
import 'package:karigar/src/core/repositories/repositories.dart';
import 'package:karigar/src/features/backend/local/local_auth_repository.dart';
import 'package:karigar/src/features/seller/saathi_chrome.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _HoldVoiceCapture implements SpeechCaptureService {
  _HoldVoiceCapture(this.utterances);

  final List<String> utterances;
  int _index = 0;
  void Function(String)? _onTranscript;
  void Function(bool)? _onListeningChanged;

  @override
  SpeechProviderId get providerId => SpeechProviderId.device;

  @override
  Future<SpeechProviderStatus> providerStatus() async =>
      const SpeechProviderStatus(
        providerId: SpeechProviderId.device,
        isConfigured: true,
        isAvailable: true,
      );

  @override
  Future<MicrophonePermissionStatus> checkPermission() async =>
      MicrophonePermissionStatus.granted;

  @override
  Future<bool> supportsLanguage(String languageCode) async => true;

  @override
  Future<void> startListening({
    required String languageCode,
    required void Function(String transcript) onTranscript,
    required void Function(bool listening) onListeningChanged,
    required void Function(String? reason) onError,
  }) async {
    _onTranscript = onTranscript;
    _onListeningChanged = onListeningChanged;
    onListeningChanged(true);
  }

  @override
  Future<void> stopListening() async {
    final next = _index < utterances.length ? utterances[_index++] : '';
    _onTranscript?.call(next);
    _onListeningChanged?.call(false);
  }

  @override
  Future<void> cancel() async {}
}

class _StepLoopVoiceAssistant implements VoiceAssistantService {
  int confirmCalls = 0;
  bool? lastDecision;
  bool failConfirm = false;
  final Map<String, Object?> _slots = {};

  @override
  String normalizeBuyerQuery(String input) => input.trim();

  @override
  SellerIntent parseSellerIntent(String input) => SellerIntent.createProduct;

  @override
  bool validateCommand(VoiceCommand command) =>
      command.rawText.trim().isNotEmpty;

  @override
  Future<VoiceResponse> processCommand(
    VoiceCommand command, {
    int todayOrderCount = 0,
  }) async {
    final text = command.rawText.toLowerCase();
    if (text.contains('cancel') || text.contains('rehne do')) {
      _slots.clear();
      return const VoiceResponse(
        messageEn: 'Cancelled',
        messageHi: 'रद्द',
        action: VoiceActionType.replyOnly,
        kind: VoiceResponseKind.cancelled,
        intentName: 'unknown',
        isSimulated: false,
      );
    }
    final changed = <String>{};
    final corrected = <String>{};

    void setSlot(String key, Object value) {
      if (_slots.containsKey(key) && _slots[key] != value) {
        corrected.add(key);
      }
      _slots[key] = value;
      changed.add(key);
    }

    if (text.contains('kulhad')) setSlot('name', 'Clay kulhad');
    if (text.contains('textile')) setSlot('category', 'textiles');
    if (text.contains('pottery') || text.contains('मिट्टी')) {
      setSlot('category', 'pottery');
    }
    if (text.contains('200')) setSlot('price', 200);
    if (text.contains('250')) setSlot('price', 250);
    if (text.contains('12')) setSlot('quantity', 12);

    const steps = ['name', 'category', 'price', 'quantity'];
    final missing = steps.where((s) => !_slots.containsKey(s)).toList();
    final ready = missing.isEmpty;

    return VoiceResponse(
      messageEn: ready ? 'Confirm?' : 'Next step',
      messageHi: ready ? 'पुष्टि करें?' : 'अगला चरण',
      action: ready
          ? VoiceActionType.requestConfirmation
          : VoiceActionType.requestClarification,
      kind: ready ? VoiceResponseKind.confirmation : VoiceResponseKind.clarify,
      intentName: 'createProduct',
      sellerIntent: SellerIntent.createProduct,
      isSimulated: false,
      requiresConfirmation: ready,
      conversationToken: 'conv-1',
      clarification: ready
          ? null
          : VoiceClarification(
              field: missing.first,
              questionEn: 'Provide ${missing.first}',
              questionHi: '${missing.first} बताएं',
              clarifyToken: 'clarify-${missing.first}',
            ),
      confirmation: ready
          ? const VoiceConfirmation(
              pendingActionId: 'pending-1',
              titleEn: 'Add product',
              titleHi: 'उत्पाद जोड़ें',
              lines: [],
            )
          : null,
      taskProgress: VoiceTaskProgress(
        intent: 'createProduct',
        steps: steps,
        slots: Map.unmodifiable(_slots),
        changedSlots: changed,
        correctedSlots: corrected,
        nextField: ready ? null : missing.first,
        confirmationNeeded: ready,
        pendingActionId: ready ? 'pending-1' : null,
      ),
    );
  }

  @override
  Future<VoiceResponse> submitConfirmation({
    required String pendingActionId,
    required bool confirmed,
    String? conversationToken,
  }) async {
    confirmCalls++;
    lastDecision = confirmed;
    if (confirmed && failConfirm) {
      throw StateError('confirm failed');
    }
    return const VoiceResponse(
      messageEn: 'Saved',
      messageHi: 'सेव हो गया',
      action: VoiceActionType.replyOnly,
      intentName: 'confirmationReply',
      isSimulated: false,
    );
  }
}

Future<void> _holdAndSend(WidgetTester tester) async {
  final mic = find.byIcon(Icons.mic_rounded).first;
  final gesture = await tester.startGesture(tester.getCenter(mic));
  await tester.pump(kLongPressTimeout + const Duration(milliseconds: 60));
  await gesture.up();
  await tester.pumpAndSettle();
  await tester.tap(find.text('Send'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('canonical category renders in the checklist for EN, HI and MR', (
    tester,
  ) async {
    for (final (code, label) in [
      ('en', 'Category: Textiles'),
      (
        'hi',
        '${lookupAppLocalizations(const Locale('hi')).categoryField}: कपड़े',
      ),
      (
        'mr',
        '${lookupAppLocalizations(const Locale('mr')).categoryField}: वस्त्रोद्योग',
      ),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(code),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SaathiTaskChecklistPanel(
              progress: const VoiceTaskProgress(
                intent: 'createProduct',
                steps: ['category'],
                slots: {'category': 'textiles'},
                confirmationNeeded: true,
              ),
              languageCode: code,
              formatPrice: (inr) => '$inr',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(label), findsOneWidget);
      expect(find.textContaining(': textiles'), findsNothing);
    }
  });

  testWidgets(
    'live step checklist updates per turn, highlights mid-flow correction, confirms once, and cancel writes nothing',
    (tester) async {
      SharedPreferences.setMockInitialValues({'mode': 'seller'});
      final prefs = await SharedPreferences.getInstance();
      final speech = _HoldVoiceCapture([
        'Add Clay kulhad',
        'bhai category to textile hai',
        'price 200',
        'correction pottery and 250',
        '12 pieces',
      ]);
      final assistant = _StepLoopVoiceAssistant();
      final store = MarketStore(
        prefs,
        isDemo: false,
        speechCapture: speech,
        voiceAssistant: assistant,
        authRepository: LocalAuthRepository(
          initialUser: const UserAccount(
            id: 'seller-loop-1',
            email: 'meera@example.com',
            displayName: 'Meera',
          ),
        ),
      );
      addTearDown(store.dispose);

      await tester.binding.setSurfaceSize(const Size(430, 960));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(KarigarApp(store: store));
      await tester.pumpAndSettle();

      // Turn 1: product name -> checklist appears with Name ticked.
      await _holdAndSend(tester);
      expect(find.byType(SaathiTaskChecklistPanel), findsOneWidget);
      expect(find.text('Name: Clay kulhad'), findsOneWidget);

      // Turn 2: Hinglish category -> localized English "Textiles".
      await _holdAndSend(tester);
      expect(find.text('Category: Textiles'), findsOneWidget);

      // Turn 3: price 200.
      await _holdAndSend(tester);
      expect(find.text('Price (₹): ₹200'), findsOneWidget);

      // Turn 4: mid-flow correction of BOTH earlier steps (category + price).
      await _holdAndSend(tester);
      expect(find.text('Category: Pottery'), findsOneWidget);
      expect(find.text('Price (₹): ₹250'), findsOneWidget);
      expect(find.text('Updated'), findsWidgets);
      expect(assistant.confirmCalls, 0);

      // Turn 5: stock 12 -> summary card with Confirm and save & Change appears.
      await _holdAndSend(tester);
      expect(find.text('Review summary'), findsOneWidget);
      expect(
        find.widgetWithText(FilledButton, 'Confirm and save'),
        findsOneWidget,
      );
      expect(assistant.confirmCalls, 0);

      // Cancel via close button -> writes nothing (confirmed == false).
      await tester.ensureVisible(find.byIcon(Icons.close_rounded));
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      expect(assistant.confirmCalls, 1);
      expect(assistant.lastDecision, isFalse);
      expect(find.byType(SaathiTaskChecklistPanel), findsNothing);
    },
  );

  testWidgets('summary Confirm button commits once and clears checklist', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'mode': 'seller'});
    final prefs = await SharedPreferences.getInstance();
    final speech = _HoldVoiceCapture([
      'Add Clay kulhad, pottery, 250, 12 pieces',
    ]);
    final assistant = _StepLoopVoiceAssistant();
    final store = MarketStore(
      prefs,
      isDemo: false,
      speechCapture: speech,
      voiceAssistant: assistant,
      authRepository: LocalAuthRepository(
        initialUser: const UserAccount(
          id: 'seller-loop-2',
          email: 'meera@example.com',
          displayName: 'Meera',
        ),
      ),
    );
    addTearDown(store.dispose);

    await tester.binding.setSurfaceSize(const Size(430, 960));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(KarigarApp(store: store));
    await tester.pumpAndSettle();

    await _holdAndSend(tester);
    expect(find.text('Review summary'), findsOneWidget);
    expect(assistant.confirmCalls, 0);

    await tester.dragFrom(const Offset(215, 200), const Offset(0, -180));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Confirm and save'));
    await tester.pumpAndSettle();

    expect(assistant.confirmCalls, 1);
    expect(assistant.lastDecision, isTrue);
    expect(find.byType(SaathiTaskChecklistPanel), findsNothing);
  });

  testWidgets(
    'createShop checklist displays localized Shop name, Artisan name, City, and Craft labels',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: SaathiTaskChecklistPanel(
              languageCode: 'en',
              formatPrice: (inr) => '₹$inr',
              progress: const VoiceTaskProgress(
                intent: 'createShop',
                steps: ['name', 'artisan', 'city', 'craft'],
                slots: {
                  'name': 'Rajasthan Textile',
                  'artisan': 'Rajesh',
                  'city': 'Jaipur',
                  'craft': 'Handloom',
                },
                pendingSlot: 'craft',
                lastQuestion: 'What craft do you make?',
                confirmationNeeded: true,
                pendingActionId: 'act-shop-1',
              ),
            ),
          ),
        ),
      );

      expect(find.text('Shop name: Rajasthan Textile'), findsOneWidget);
      expect(find.text('Artisan name: Rajesh'), findsOneWidget);
      expect(find.text('City: Jaipur'), findsOneWidget);
      expect(find.text('Craft: Handloom'), findsOneWidget);
    },
  );

  testWidgets(
    'confirm failure keeps checklist visible and cancelled voice clears stale checklist',
    (tester) async {
      SharedPreferences.setMockInitialValues({'mode': 'seller'});
      final prefs = await SharedPreferences.getInstance();
      final assistant = _StepLoopVoiceAssistant()..failConfirm = true;
      final speech = _HoldVoiceCapture([
        'kulhad pottery 200 rupees 12 pieces',
        'cancel',
      ]);
      final store = MarketStore(
        prefs,
        isDemo: false,
        speechCapture: speech,
        voiceAssistant: assistant,
        authRepository: LocalAuthRepository(
          initialUser: const UserAccount(
            id: 'seller-loop-2',
            email: 'meera@example.com',
            displayName: 'Meera',
          ),
        ),
      );
      addTearDown(store.dispose);

      await tester.binding.setSurfaceSize(const Size(430, 960));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(KarigarApp(store: store));
      await tester.pumpAndSettle();

      await _holdAndSend(tester);
      expect(find.byType(SaathiTaskChecklistPanel), findsOneWidget);

      await tester.dragFrom(const Offset(215, 200), const Offset(0, -180));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm and save'));
      await tester.pumpAndSettle();

      // Failure keeps checklist visible and shows friendly fallback reply instead of crashing.
      expect(assistant.confirmCalls, 1);
      expect(find.byType(SaathiTaskChecklistPanel), findsOneWidget);
      expect(
        find.textContaining('Voice could not save this action'),
        findsOneWidget,
      );
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      // Voice cancellation clears the stale checklist panel cleanly.
      await _holdAndSend(tester);
      expect(find.byType(SaathiTaskChecklistPanel), findsNothing);
    },
  );
}
