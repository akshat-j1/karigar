import '../../../core/contracts/contracts.dart';
import '../../../core/repositories/repositories.dart';

/// Deterministic local rule-based voice assistant used before cloud AI wiring.
///
/// Marks all responses with [VoiceResponse.isSimulated] = `true` so callers
/// never mistake local pattern matching for LLM/AI intent extraction.
class LocalVoiceAssistant implements VoiceAssistantService {
  const LocalVoiceAssistant();

  @override
  String normalizeBuyerQuery(String input) {
    final text = input.trim().toLowerCase();
    if (text.contains('diya') || text.contains('diye')) return 'diy';
    if (text.contains('दीय')) return 'दीय';
    if (text.contains('दिय')) return 'दिय';
    if (RegExp(r'pottery|ceramic|मिट्टी|सिरेमिक').hasMatch(text)) {
      return 'pottery';
    }
    if (RegExp(r'sari|saree|साड़ी').hasMatch(text)) return 'textiles';
    return text;
  }

  @override
  SellerIntent parseSellerIntent(String input) {
    final text = input.toLowerCase();
    if (SellerDestinationRegistry.resolveOrderTransition(input) != null) {
      return SellerIntent.transitionOrder;
    }
    if (RegExp(
      r'hello|hi\b|namaste|नमस्ते|मदद|madad|help|क्या कर सकते हो|what can you do',
    ).hasMatch(text)) {
      return SellerIntent.help;
    }
    if (RegExp(r'verify|verification|approved|सत्यापन').hasMatch(text) &&
        SellerDestinationRegistry.resolvePhrase(input) == null) {
      return SellerIntent.verificationStatus;
    }
    if (RegExp(
      r'new shop|create.*shop|open a shop|shop banao|dukaan (banao|kholo)|दुकान (बना|खोल)|नई दुकान',
    ).hasMatch(text)) {
      return SellerIntent.createShop;
    }
    if (RegExp(
      r'new product|add.*product|create.*product|product (banao|jodo|add)|naya product|नया उत्पाद|उत्पाद जोड़|प्रोडक्ट जोड़',
    ).hasMatch(text)) {
      return SellerIntent.createProduct;
    }
    if (RegExp(r'earnings|revenue|sales today|kamai|कमाई|बिक्री')
            .hasMatch(text) &&
        SellerDestinationRegistry.resolvePhrase(input) == null) {
      return SellerIntent.queryTodaySummary;
    }
    if (RegExp(r'order|ऑर्डर|आर्डर').hasMatch(text) &&
        SellerDestinationRegistry.resolvePhrase(input)?.destination !=
            SellerDestination.orderDetail &&
        SellerDestinationRegistry.resolvePhrase(input)?.todayOnly != true) {
      if (RegExp(r'today|aaj|आज|kitne|कितने|how many').hasMatch(text)) {
        return SellerIntent.todayOrders;
      }
      return SellerIntent.showOrders;
    }
    if (SellerDestinationRegistry.resolvePhrase(input) != null ||
        RegExp(
          r'saved|सेव|पसंदीदा|show products|open products|my products|products dikhao|उत्पाद दिखा',
        ).hasMatch(text)) {
      return SellerIntent.navigate;
    }
    if (RegExp(r'price|कीमत|भाव|दाम').hasMatch(text)) {
      return SellerIntent.updateProductPrice;
    }
    if (RegExp(r'stock|स्टॉक').hasMatch(text)) {
      return SellerIntent.updateStock;
    }
    if (RegExp(r'record (a )?payment|paid|भुगतान|चुका|chuka').hasMatch(text)) {
      return SellerIntent.recordPayment;
    }
    if (RegExp(r'receivable|owes|khata|उधार|बकाया|udhaar|baaki')
        .hasMatch(text)) {
      return SellerIntent.recordReceivable;
    }
    if (!RegExp(r'order|ऑर्डर|आर्डर').hasMatch(text)) {
      return SellerIntent.unknown;
    }
    if (RegExp(r'today|aaj|आज|kitne|कितने|how many').hasMatch(text)) {
      return SellerIntent.todayOrders;
    }
    return SellerIntent.showOrders;
  }

  @override
  bool validateCommand(VoiceCommand command) =>
      command.rawText.trim().isNotEmpty;

  @override
  Future<VoiceResponse> processCommand(
    VoiceCommand command, {
    int todayOrderCount = 0,
  }) async {
    if (!validateCommand(command)) {
      return VoiceResponse(
        messageEn: 'Please speak or type a command first.',
        messageHi: 'कृपया पहले कुछ बोलें या लिखें।',
        action: VoiceActionType.showGuidance,
        kind: VoiceResponseKind.retry,
        languageCode: command.languageCode,
        status: VoiceSessionState.failed,
        isSimulated: true,
      );
    }

    if (command.scope == VoiceScope.buyer) {
      final normalized = normalizeBuyerQuery(command.rawText);
      return VoiceResponse(
        messageEn: 'Showing results for "$normalized".',
        messageHi: '"$normalized" के परिणाम दिखा रहे हैं।',
        action: VoiceActionType.filterCatalog,
        kind: VoiceResponseKind.answer,
        intentName: 'searchCatalog',
        parameters: {'query': normalized},
        languageCode: command.languageCode,
        buyerIntent: BuyerIntent.searchCatalog,
        searchQuery: normalized,
        status: VoiceSessionState.completed,
        isSimulated: true,
      );
    }

    final intent = parseSellerIntent(command.rawText);
    if (SpokenAmountGuardrail.requiresExplicitConfirmation(intent)) {
      final transition = intent == SellerIntent.transitionOrder
          ? SellerDestinationRegistry.resolveOrderTransition(command.rawText)
          : null;
      return VoiceResponse(
        messageEn: 'Please review and confirm this change before saving.',
        messageHi: 'सहेजने से पहले कृपया इस बदलाव की पुष्टि करें।',
        action: VoiceActionType.requestConfirmation,
        kind: VoiceResponseKind.confirmation,
        intentName: intent.name,
        parameters: transition != null
            ? {
                'orderRef': transition.orderRef,
                'nextStatus': transition.nextStatus.name,
              }
            : const {},
        languageCode: command.languageCode,
        sellerIntent: intent,
        requiresConfirmation: true,
        status: VoiceSessionState.confirming,
        confirmation: VoiceConfirmation(
          pendingActionId: 'local_preview_${intent.name}',
          titleEn: 'Confirm action',
          titleHi: 'कार्रवाई की पुष्टि करें',
          lines: transition != null
              ? [
                  VoiceConfirmationLine(
                    label: 'orderRef',
                    value: transition.orderRef,
                  ),
                  VoiceConfirmationLine(
                    label: 'nextStatus',
                    value: transition.nextStatus.name,
                  ),
                ]
              : [
                  VoiceConfirmationLine(
                    label: 'transcript',
                    value: command.rawText,
                  ),
                ],
        ),
        isSimulated: true,
      );
    }

    final navTarget = SellerDestinationRegistry.resolvePhrase(command.rawText);
    return switch (intent) {
      SellerIntent.navigate => VoiceResponse(
        messageEn: '',
        messageHi: '',
        kind: VoiceResponseKind.navigate,
        intentName: 'navigate',
        sellerIntent: SellerIntent.navigate,
        navigationTarget: navTarget,
        action:
            RegExp(r'saved|सेव|पसंदीदा').hasMatch(command.rawText.toLowerCase())
            ? VoiceActionType.navigateToSaved
            : navTarget != null
            ? VoiceActionType.navigateToDestination
            : VoiceActionType.openProductDraft,
      ),
      SellerIntent.help => VoiceResponse(
        messageEn: '',
        messageHi: '',
        action: VoiceActionType.showHelp,
        kind: VoiceResponseKind.answer,
        intentName: 'help',
        languageCode: command.languageCode,
        sellerIntent: intent,
        status: VoiceSessionState.completed,
        isSimulated: true,
      ),
      SellerIntent.verificationStatus => VoiceResponse(
        messageEn: '',
        messageHi: '',
        action: VoiceActionType.replyOnly,
        kind: VoiceResponseKind.answer,
        intentName: 'verificationStatus',
        languageCode: command.languageCode,
        sellerIntent: intent,
        status: VoiceSessionState.completed,
        isSimulated: true,
      ),
      SellerIntent.queryTodaySummary => const VoiceResponse(
        messageEn: '',
        messageHi: '',
        action: VoiceActionType.replyOnly,
        intentName: 'todayEarnings',
      ),
      SellerIntent.showOrders => VoiceResponse(
        messageEn: 'Opening your demo orders.',
        messageHi: 'आपके डेमो ऑर्डर खोल रहे हैं।',
        action: VoiceActionType.navigateToOrders,
        kind: VoiceResponseKind.navigate,
        intentName: 'showOrders',
        navigationTarget: const SellerNavigationTarget(
          destination: SellerDestination.orders,
        ),
        languageCode: command.languageCode,
        sellerIntent: intent,
        status: VoiceSessionState.completed,
        isSimulated: true,
      ),
      SellerIntent.todayOrders => VoiceResponse(
        messageEn:
            'You received ${todayOrderCount == 1 ? '1 demo order' : '$todayOrderCount demo orders'} today.',
        messageHi: 'आज आपको $todayOrderCount डेमो ऑर्डर मिले।',
        action: VoiceActionType.replyOnly,
        kind: VoiceResponseKind.answer,
        intentName: 'todayOrders',
        parameters: {'count': todayOrderCount},
        languageCode: command.languageCode,
        sellerIntent: intent,
        cards: [VoiceMetricCard(label: 'Orders', value: '$todayOrderCount')],
        status: VoiceSessionState.completed,
        isSimulated: true,
      ),
      _ => VoiceResponse(
        messageEn: 'Try asking for today’s order count or say “show orders”.',
        messageHi: 'आज के ऑर्डर की संख्या पूछें या “ऑर्डर दिखाओ” कहें।',
        action: VoiceActionType.showHelp,
        kind: VoiceResponseKind.answer,
        intentName: intent.name,
        languageCode: command.languageCode,
        sellerIntent: intent,
        status: VoiceSessionState.completed,
        isSimulated: true,
      ),
    };
  }

  @override
  Future<VoiceResponse> submitConfirmation({
    required String pendingActionId,
    required bool confirmed,
    String? conversationToken,
  }) async => VoiceResponse(
    messageEn: confirmed
        ? 'Local confirmation is preview-only until backend persistence is enabled.'
        : 'Cancelled.',
    messageHi: confirmed
        ? 'बैकएंड जुड़ने तक यह पुष्टि केवल पूर्वावलोकन है।'
        : 'रद्द कर दिया गया।',
    action: VoiceActionType.replyOnly,
    kind: confirmed
        ? VoiceResponseKind.confirmationReply
        : VoiceResponseKind.cancelled,
    status: confirmed
        ? VoiceSessionState.completed
        : VoiceSessionState.cancelled,
    conversationToken: conversationToken,
    isSimulated: true,
  );
}
