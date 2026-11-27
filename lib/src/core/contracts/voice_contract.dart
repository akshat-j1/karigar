import 'product.dart';

/// Lifecycle states for a voice interaction session.
enum VoiceSessionState {
  idle,
  listening,
  processing,
  confirming,
  completed,
  failed,
}

/// Experience scope in which a voice or typed command was issued.
enum VoiceScope { buyer, seller }

/// How the command text was captured.
enum VoiceInputSource { microphone, typed }

/// Supported seller-side studio voice intents.
enum SellerIntent {
  todayOrders,
  showOrders,
  addProductDraft,
  verificationStatus,
  unknown,
}

/// Supported buyer-side discovery voice intents.
enum BuyerIntent { searchCatalog, filterCategory, openSaved, unknown }

/// High-level UI action requested by a [VoiceResponse].
enum VoiceActionType {
  none,
  replyOnly,
  filterCatalog,
  navigateToOrders,
  navigateToSaved,
  openProductDraft,
  showGuidance,
}

/// Typed input contract sent to a voice/intent assistant service.
class VoiceCommand {
  const VoiceCommand({
    required this.rawText,
    required this.scope,
    required this.languageCode,
    this.source = VoiceInputSource.typed,
    this.timestamp,
  });

  final String rawText;
  final VoiceScope scope;
  final String languageCode;
  final VoiceInputSource source;
  final DateTime? timestamp;
}

/// Typed output contract returned by a voice/intent assistant service.
class VoiceResponse {
  const VoiceResponse({
    required this.messageEn,
    required this.messageHi,
    required this.action,
    this.intentName = 'unknown',
    this.parameters = const {},
    this.languageCode = 'en',
    this.confidence = 1.0,
    this.requiresConfirmation = false,
    this.status = VoiceSessionState.completed,
    this.searchQuery,
    this.categoryFilter,
    this.sellerIntent,
    this.buyerIntent,
    this.isSimulated = true,
  });

  final String messageEn;
  final String messageHi;
  final VoiceActionType action;
  final String intentName;
  final Map<String, Object?> parameters;
  final String languageCode;
  final double confidence;
  final bool requiresConfirmation;
  final VoiceSessionState status;
  final String? searchQuery;
  final Category? categoryFilter;
  final SellerIntent? sellerIntent;
  final BuyerIntent? buyerIntent;
  final bool isSimulated;

  String localizedMessage(bool hindi) => hindi ? messageHi : messageEn;
}
