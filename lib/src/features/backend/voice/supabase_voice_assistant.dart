import '../../../core/contracts/contracts.dart';
import '../../../core/repositories/repositories.dart';
import 'local_voice_assistant.dart';
import 'supabase_voice_transport.dart';

class SupabaseVoiceAssistant implements VoiceAssistantService {
  SupabaseVoiceAssistant(this._transport);

  final SupabaseVoiceTransport _transport;
  static const _local = LocalVoiceAssistant();

  @override
  String normalizeBuyerQuery(String input) => _local.normalizeBuyerQuery(input);

  @override
  SellerIntent parseSellerIntent(String input) =>
      _local.parseSellerIntent(input);

  @override
  bool validateCommand(VoiceCommand command) =>
      command.rawText.trim().isNotEmpty && command.rawText.length <= 1200;

  @override
  Future<VoiceResponse> processCommand(
    VoiceCommand command, {
    int todayOrderCount = 0,
  }) async {
    try {
      if (!validateCommand(command)) throw ArgumentError('Invalid voice input');
      final row = await _transport.invoke(
        'voice-interpret',
        body: {
          'transcript': command.rawText,
          'scope': command.scope.name,
          'appLanguage': command.languageCode,
          'inputPath': inputPathForSource(command.source),
          if (command.clarifyToken != null)
            'clarifyToken': command.clarifyToken,
          if (command.conversationToken != null)
            'conversationToken': command.conversationToken,
          if (command.replaceTranscript) 'replaceTranscript': true,
        },
      );
      return voiceResponseFromJson(row);
    } on DailyVoiceQuotaExceeded {
      return const VoiceResponse(
        messageEn: '',
        messageHi: '',
        action: VoiceActionType.replyOnly,
        intentName: 'dailyVoiceQuota',
      );
    } catch (_) {
      // Use the existing safe local fallback below.
    }
    if (command.conversationToken != null || command.clarifyToken != null) {
      return const VoiceResponse(
        messageEn: '',
        messageHi: '',
        action: VoiceActionType.showGuidance,
        kind: VoiceResponseKind.retry,
        intentName: 'voiceUnavailable',
      );
    }
    return _local.processCommand(command, todayOrderCount: todayOrderCount);
  }

  @override
  Future<VoiceResponse> submitConfirmation({
    required String pendingActionId,
    required bool confirmed,
    String? conversationToken,
  }) async => voiceResponseFromJson(
    await _transport.invoke(
      'actions-execute',
      body: {'pendingActionId': pendingActionId, 'decision': confirmed},
    ),
  );
}

String inputPathForSource(VoiceInputSource source) => switch (source) {
  VoiceInputSource.microphone => 'sarvam_mic',
  VoiceInputSource.typed || VoiceInputSource.touchChoice => 'typed_or_flow',
};

VoiceResponse voiceResponseFromJson(Map<String, dynamic> row) {
  final kind = VoiceResponseKind.values.byName(row['kind'] as String);
  final intent = row['intent'] as String;
  final token = row['conversationToken'] as String?;
  final slots = Map<String, Object?>.from(row['slots'] as Map? ?? {});
  final destination = SellerDestinationRegistry.fromName(
    row['destination'] as String?,
  );
  final navTarget = destination == null
      ? null
      : SellerNavigationTarget(
          destination: destination,
          productQuery: slots['product'] as String?,
          orderRef: slots['orderRef'] as String?,
          customerQuery: slots['customer'] as String?,
          todayOnly: slots['period'] == 'today',
          focusPrice: slots['name'] == 'focusPrice',
        );
  final resolvedIntent =
      kind == VoiceResponseKind.navigate &&
          intent == 'navigate' &&
          navTarget == null
      ? 'unknown'
      : intent;
  final rawSteps = row['steps'] as List?;
  final parsedSteps = <VoiceTaskStep>[
    if (rawSteps != null)
      for (final item in rawSteps.whereType<Map>())
        VoiceTaskStep(
          key: '${item['key'] ?? ''}',
          status:
              VoiceStepStatus.values.asNameMap()[item['status']] ??
              VoiceStepStatus.missing,
          value: item['value'],
        ),
  ];
  final changedSlots = Set<String>.unmodifiable(
    (row['changedSlots'] as List? ?? const []).map((e) => '$e'),
  );
  final missingSlots = List<String>.unmodifiable(
    (row['missingSlots'] as List? ?? const []).map((e) => '$e'),
  );
  return VoiceResponse(
    messageEn: '',
    messageHi: '',
    action: switch (kind) {
      VoiceResponseKind.clarify => VoiceActionType.requestClarification,
      VoiceResponseKind.confirmation => VoiceActionType.requestConfirmation,
      VoiceResponseKind.navigate => switch (resolvedIntent) {
        'openSaved' => VoiceActionType.navigateToSaved,
        'showOrders' =>
          navTarget != null
              ? VoiceActionType.navigateToDestination
              : VoiceActionType.navigateToOrders,
        'showProducts' =>
          navTarget != null
              ? VoiceActionType.navigateToDestination
              : VoiceActionType.openProductDraft,
        _ =>
          navTarget != null
              ? VoiceActionType.navigateToDestination
              : VoiceActionType.showHelp,
      },
      _ when resolvedIntent == 'help' || resolvedIntent == 'unknown' =>
        VoiceActionType.showHelp,
      _ => VoiceActionType.replyOnly,
    },
    kind: kind,
    intentName: resolvedIntent,
    navigationTarget: navTarget,
    steps: List.unmodifiable(parsedSteps),
    changedSlots: changedSlots,
    missingSlots: missingSlots,
    summaryText: row['summaryText'] as String?,
    replyText: row['replyText'] as String?,
    parameters: Map.unmodifiable(
      kind == VoiceResponseKind.answer && row.containsKey('summary')
          ? {'summary': row['summary']}
          : slots,
    ),
    conversationToken: token,
    sellerIntent: SellerIntent.values.asNameMap()[resolvedIntent],
    requiresConfirmation: kind == VoiceResponseKind.confirmation,
    isSimulated: false,
    isSimpleMode: row['simpleMode'] == true,
    clarification: kind == VoiceResponseKind.clarify
        ? VoiceClarification(
            field: row['field'] as String,
            questionEn: '',
            questionHi: '',
            clarifyToken: row['clarifyToken'] as String,
          )
        : null,
    confirmation: kind == VoiceResponseKind.confirmation
        ? VoiceConfirmation(
            pendingActionId: row['pendingActionId'] as String,
            titleEn: '',
            titleHi: '',
            lines: [
              for (final entry in slots.entries)
                VoiceConfirmationLine(
                  label: entry.key,
                  value: entry.value.toString(),
                ),
            ],
          )
        : null,
  );
}
