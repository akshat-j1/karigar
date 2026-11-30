import 'product.dart';
import 'seller_destination.dart';

class DailyVoiceQuotaExceeded implements Exception {
  const DailyVoiceQuotaExceeded();

  static const code = 'daily_voice_quota';
}

/// Supported progressive capability levels for Karigar voice interactions.
enum VoiceCapabilityLevel {
  /// Level 1: Single-turn command/search with typed fallback.
  basicCommand,

  /// Level 2: Multi-turn slot filling, inline correction, and confirmation cards.
  multiTurnAssistant,

  /// Level 3: Opt-in hands-free native-language conversation with TTS & VAD.
  handsFreeConversation,
}

/// Interchangeable speech-to-text providers.
enum SpeechProviderId { device, sarvam, wispr, manual }

/// Lifecycle states for a voice interaction session.
///
/// Mirrors the proven multi-turn voice machine: audio capture, transcription,
/// intent interpretation, optional single-question clarification, explicit
/// confirmation for mutations, execution, optional TTS speaking (with mic
/// muted), and automatic fallback to manual controls after repeated failures.
enum VoiceSessionState {
  idle,
  listening,
  transcribing,
  interpreting,
  processing,
  clarifying,
  confirming,
  executing,
  speaking,
  completed,
  cancelled,
  failed,
  manual,
}

/// Experience scope in which a voice or typed command was issued.
enum VoiceScope { buyer, seller }

/// How the command text was captured.
enum VoiceInputSource { microphone, typed, touchChoice }

/// Allowlisted seller-side studio intents aligned with server-side validation.
enum SellerIntent {
  todayOrders,
  showOrders,
  addProductDraft,
  verificationStatus,
  createShop,
  editShopName,
  createProduct,
  publishProduct,
  updateProductPrice,
  updateStock,
  transitionOrder,
  recordPurchase,
  recordPayment,
  recordReceivable,
  queryReceivables,
  queryPayables,
  queryInventory,
  queryTodaySummary,
  navigate,
  photoAction,
  help,
  confirm,
  reject,
  cancel,
  unknown;

  /// Whether executing this intent changes persistent business/financial state
  /// and therefore requires explicit user confirmation before execution.
  bool get isMutating => const {
    SellerIntent.createShop,
    SellerIntent.editShopName,
    SellerIntent.createProduct,
    SellerIntent.publishProduct,
    SellerIntent.updateProductPrice,
    SellerIntent.updateStock,
    SellerIntent.transitionOrder,
    SellerIntent.recordPurchase,
    SellerIntent.recordPayment,
    SellerIntent.recordReceivable,
  }.contains(this);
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
  navigateToDestination,
  openProductDraft,
  requestClarification,
  requestConfirmation,
  showHelp,
  showGuidance,
}

/// Response category returned by a conversational voice interpreter.
enum VoiceResponseKind {
  answer,
  clarify,
  confirmation,
  confirmationReply,
  repeatConfirmation,
  navigate,
  photoAction,
  cancelled,
  retry,
}

/// Configuration guardrails for optional hands-free and multi-turn voice.
class VoiceSessionConfig {
  const VoiceSessionConfig({
    this.capabilityLevel = VoiceCapabilityLevel.basicCommand,
    this.preferredProvider = SpeechProviderId.device,
    this.handsFreeEnabled = false,
    this.speakResponses = false,
    this.autoFocusTypedInput = false,
    this.autoSubmitOnPause = false,
    this.dictationPauseDuration = const Duration(milliseconds: 1500),
    this.maxFailuresBeforeManual = 2,
    this.maxRecordingDuration = const Duration(seconds: 25),
    this.echoTailDelay = const Duration(milliseconds: 280),
    this.maxHandsFreeTurns = 12,
    this.maxHandsFreeIdleTurns = 2,
  });

  final VoiceCapabilityLevel capabilityLevel;
  final SpeechProviderId preferredProvider;

  /// Hands-free mode is strictly opt-in; touch & typed paths stay available.
  final bool handsFreeEnabled;
  final bool speakResponses;

  /// Opt-in keyboard autofocus when opening the sheet for dictation/typing.
  final bool autoFocusTypedInput;

  /// Opt-in auto-submit after a dictation pause in the typed command field.
  final bool autoSubmitOnPause;
  final Duration dictationPauseDuration;
  final int maxFailuresBeforeManual;
  final Duration maxRecordingDuration;
  final Duration echoTailDelay;
  final int maxHandsFreeTurns;
  final int maxHandsFreeIdleTurns;
}

/// Result returned by the voice/dictation input sheet.
class VoiceSheetResult {
  const VoiceSheetResult({required this.transcript, required this.source});

  final String transcript;
  final VoiceInputSource source;
}

/// Selectable quick-reply chip offered during clarification turns.
class VoiceChoiceOption {
  const VoiceChoiceOption({required this.label, required this.value});

  final String label;
  final String value;
}

/// Single-question follow-up requested when required slots are missing/ambiguous.
class VoiceClarification {
  const VoiceClarification({
    required this.field,
    required this.questionEn,
    required this.questionHi,
    this.clarifyToken,
    this.pendingSlot,
    this.lastQuestion,
    this.options = const [],
  });

  final String field;
  final String questionEn;
  final String questionHi;
  final String? clarifyToken;
  final String? pendingSlot;
  final String? lastQuestion;
  final List<VoiceChoiceOption> options;

  String localizedQuestion(bool hindi) => hindi ? questionHi : questionEn;
}

/// One visual row displayed inside a voice confirmation card.
class VoiceConfirmationLine {
  const VoiceConfirmationLine({
    required this.label,
    required this.value,
    this.emphasis = false,
  });

  final String label;
  final String value;
  final bool emphasis;
}

/// Explicit confirmation payload required before executing any mutating action.
class VoiceConfirmation {
  const VoiceConfirmation({
    required this.pendingActionId,
    required this.titleEn,
    required this.titleHi,
    required this.lines,
    this.confirmToken,
    this.expiresAt,
  });

  final String pendingActionId;
  final String titleEn;
  final String titleHi;
  final List<VoiceConfirmationLine> lines;
  final String? confirmToken;
  final DateTime? expiresAt;

  String localizedTitle(bool hindi) => hindi ? titleHi : titleEn;
}

/// Optional guided next step after a completed voice action (e.g. add photo).
class VoiceFollowUp {
  const VoiceFollowUp({
    required this.type,
    required this.labelEn,
    required this.labelHi,
    this.targetId,
  });

  final String type;
  final String labelEn;
  final String labelHi;
  final String? targetId;
}

/// Structured key/value card returned in business query & khata responses.
class VoiceMetricCard {
  const VoiceMetricCard({required this.label, required this.value});

  final String label;
  final String value;
}

/// Financial and numeric bounds for spoken actions.
abstract final class SpokenAmountGuardrail {
  static const int maxRupees = 10000000; // ₹1 crore
  static const int maxQuantity = 100000;

  static bool isValidPriceInr(int amountInr) =>
      amountInr > 0 && amountInr <= maxRupees;

  static bool isValidQuantity(int quantity) =>
      quantity >= 0 && quantity <= maxQuantity;

  static bool requiresExplicitConfirmation(SellerIntent intent) =>
      intent.isMutating;
}

/// Typed input contract sent to a voice/intent assistant service.
class VoiceCommand {
  const VoiceCommand({
    required this.rawText,
    required this.scope,
    required this.languageCode,
    this.source = VoiceInputSource.typed,
    this.timestamp,
    this.currentScreen,
    this.clarifyToken,
    this.confirmToken,
    this.conversationToken,
    this.pendingSlot,
    this.lastQuestion,
    this.replaceTranscript = false,
  });

  final String rawText;
  final VoiceScope scope;
  final String languageCode;
  final VoiceInputSource source;
  final DateTime? timestamp;
  final String? currentScreen;
  final String? clarifyToken;
  final String? confirmToken;
  final String? conversationToken;
  final String? pendingSlot;
  final String? lastQuestion;
  final bool replaceTranscript;
}

/// Live multi-turn task progress rendered in the persistent Saathi panel.
class VoiceTaskProgress {
  const VoiceTaskProgress({
    required this.intent,
    required this.steps,
    this.slots = const {},
    this.changedSlots = const {},
    this.correctedSlots = const {},
    this.nextField,
    this.pendingSlot,
    this.lastQuestion,
    this.confirmationNeeded = false,
    this.pendingActionId,
    this.replyText,
  });

  final String intent;
  final List<String> steps;
  final Map<String, Object?> slots;
  final Set<String> changedSlots;
  final Set<String> correctedSlots;
  final String? nextField;
  final String? pendingSlot;
  final String? lastQuestion;
  final bool confirmationNeeded;
  final String? pendingActionId;
  final String? replyText;
}

/// Recording guidance displayed alongside the editable transcript.
class DemoVoiceTurn {
  const DemoVoiceTurn(
    this.reply, {
    this.steps = const {},
    this.summary,
    this.changed = const {},
  });

  final String reply;
  final Map<String, Object?> steps;
  final String? summary;
  final Set<String> changed;
}

/// Typed output contract returned by a voice/intent assistant service.
class VoiceResponse {
  const VoiceResponse({
    required this.messageEn,
    required this.messageHi,
    required this.action,
    this.kind = VoiceResponseKind.answer,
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
    this.navigationTarget,
    this.clarification,
    this.confirmation,
    this.followUp,
    this.cards = const [],
    this.conversationToken,
    this.supersedesPendingActionId,
    this.isTranscriptEditable = true,
    this.isSimulated = true,
    this.isSimpleMode = false,
    this.demoTurn,
    this.taskProgress,
  });

  final String messageEn;
  final String messageHi;
  final VoiceActionType action;
  final VoiceResponseKind kind;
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
  final SellerNavigationTarget? navigationTarget;
  final VoiceClarification? clarification;
  final VoiceConfirmation? confirmation;
  final VoiceFollowUp? followUp;
  final List<VoiceMetricCard> cards;
  final String? conversationToken;
  final String? supersedesPendingActionId;
  final bool isTranscriptEditable;
  final bool isSimulated;
  final bool isSimpleMode;
  final DemoVoiceTurn? demoTurn;
  final VoiceTaskProgress? taskProgress;

  String localizedMessage(bool hindi) => hindi ? messageHi : messageEn;
}
