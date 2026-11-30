import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show Locale;

import 'package:flutter/services.dart';
import 'package:karigar/l10n/app_localizations.dart';

import '../../../core/contracts/contracts.dart';
import '../../../core/repositories/voice_service.dart';

class DemoScriptLine {
  DemoScriptLine(Map<String, dynamic> row)
    : id = row['id'] as String,
      variants = (row['variants'] as List)
          .cast<String>()
          .map(normalize)
          .toList(),
      replies = Map<String, String>.from(row['reply_ui'] as Map),
      slots = Map<String, Object?>.from(row['slots'] as Map),
      steps = (row['steps'] as List).cast<String>(),
      action = row['action'] as String;

  final String id;
  final List<String> variants;
  final Map<String, String> replies;
  final Map<String, Object?> slots;
  final List<String> steps;
  final String action;

  static Future<List<DemoScriptLine>> load() async => (jsonDecode(
    await rootBundle.loadString('assets/demo/demo_script.json'),
  ) as List).cast<Map<String, dynamic>>().map(DemoScriptLine.new).toList();

  static String normalize(String text) => text
      .toLowerCase()
      .replaceAll(RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true), ' ')
      .split(' ')
      .where((word) => word.isNotEmpty && !_fillers.contains(word))
      .join(' ');

  static const _fillers = {
    'अरे',
    'भैया',
    'भाई',
    'यार',
    'bhai',
    'yaar',
    'arre',
    'arey',
    'bhaiya',
  };

  bool matches(String input) =>
      variants.contains(input) ||
      action != 'confirm' &&
          variants.any((variant) {
            if (input.isEmpty) return false;
            final left = input.split(' ').toSet();
            final right = variant.split(' ').toSet();
            return left.intersection(right).length / left.union(right).length >=
                    .7 ||
                _editDistanceAtMostTwo(input, variant);
          });

  static bool _editDistanceAtMostTwo(String a, String b) {
    if ((a.length - b.length).abs() > 2) return false;
    var previous = List.generate(b.length + 1, (index) => index);
    for (var i = 1; i <= a.length; i++) {
      final current = [i];
      for (var j = 1; j <= b.length; j++) {
        current.add(
          math.min(
            math.min(current[j - 1] + 1, previous[j] + 1),
            previous[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1),
          ),
        );
      }
      if (current.reduce(math.min) > 2) return false;
      previous = current;
    }
    return previous.last <= 2;
  }
}

/// Scripts interpretation while committing through the demo marketplace.
class ScriptedDemoAssistant implements VoiceAssistantService {
  ScriptedDemoAssistant({
    required this.loadScript,
    required this.fallback,
    required this.commit,
    required this.ordersToday,
    required this.findKulhad,
    this.think = _think,
  });

  final Future<List<DemoScriptLine>> Function() loadScript;
  late final _script = loadScript();
  final VoiceAssistantService fallback;
  final Future<void> Function(String action, Map<String, Object?> slots) commit;
  final List<SellerOrderLine> Function() ordersToday;
  final Product? Function() findKulhad;
  final Future<void> Function() think;
  final _slots = <String, Object?>{};
  ({String id, String action, Map<String, Object?> slots, String language})?
  _pending;
  String? _next;
  int _sequence = 0;

  static Future<void> _think() => Future<void>.delayed(
    Duration(milliseconds: 600 + math.Random().nextInt(301)),
  );

  @override
  String normalizeBuyerQuery(String input) =>
      fallback.normalizeBuyerQuery(input);
  @override
  SellerIntent parseSellerIntent(String input) =>
      fallback.parseSellerIntent(input);
  @override
  bool validateCommand(VoiceCommand command) =>
      fallback.validateCommand(command);

  @override
  Future<VoiceResponse> processCommand(
    VoiceCommand command, {
    int todayOrderCount = 0,
  }) async {
    if (command.scope != VoiceScope.seller || !validateCommand(command)) {
      return fallback.processCommand(command, todayOrderCount: todayOrderCount);
    }
    final List<DemoScriptLine> lines;
    try {
      lines = await _script;
    } catch (_) {
      return fallback.processCommand(command, todayOrderCount: todayOrderCount);
    }
    final input = DemoScriptLine.normalize(command.rawText);
    final isPriceReview = _pending?.action == 'review_price';
    final candidates = lines.where(
      (line) =>
          line.id == 'cancel' ||
          line.id == _next &&
              (!isPriceReview ||
                  const {
                    'yes confirm',
                    'haan kar do',
                    'हाँ कर दो',
                  }.contains(input)) ||
          (_next == null &&
              const {
                'create_shop',
                'add_product',
                'today_orders',
                'edit_price',
              }.contains(line.id)),
    );
    final line =
        candidates.where((line) => line.variants.contains(input)).firstOrNull ??
        candidates.where((line) => line.matches(input)).firstOrNull;
    if (line == null) {
      return fallback.processCommand(command, todayOrderCount: todayOrderCount);
    }
    await think();
    final language = command.languageCode;
    final pending = _pending;
    if (line.action == 'confirm' || line.action == 'cancel') {
      if (line.action == 'cancel' && pending == null) {
        _clear();
      } else if (pending != null) {
        _pending = (
          id: pending.id,
          action: pending.action,
          slots: pending.slots,
          language: language,
        );
      }
      return _response(line, language, confirmationId: pending?.id);
    }
    if (line.action == 'orders') {
      final orders = ordersToday();
      return _response(
        line,
        language,
        substitutions: {
          'count': orders.map((entry) => entry.orderId).toSet().length,
          'items': orders
              .map(
                (entry) => language == 'en'
                    ? entry.item.productTitleEn
                    : entry.item.productTitleHi,
              )
              .toSet()
              .join(', '),
          'total': orders.fold<int>(
            0,
            (sum, entry) => sum + entry.item.lineTotalInr,
          ),
        },
        emptyOrders: orders.isEmpty,
      );
    }

    _slots.addAll(line.slots);
    var previousPrice = 0;
    if (line.action == 'review_price') {
      final product = findKulhad();
      if (product == null) {
        _clear();
        return fallback.processCommand(
          command,
          todayOrderCount: todayOrderCount,
        );
      }
      previousPrice = product.price;
      _slots.addAll({
        'productId': product.id,
        'name': product.hi,
        'nameEn': product.en,
        'previousPrice': previousPrice,
      });
    }
    _next = switch (line.id) {
      'create_shop' => 'shop_name',
      'shop_name' => 'shop_details',
      'shop_details' => 'confirm_shop',
      'add_product' => 'product_price',
      'product_price' => 'product_stock',
      'product_stock' => 'product_category',
      'product_category' => 'correct_product',
      'correct_product' || 'edit_price' => 'confirm_product',
      _ => null,
    };
    if (line.action.startsWith('review_')) {
      _pending = (
        id: 'demo-${++_sequence}',
        action: line.action,
        slots: Map.unmodifiable(_slots),
        language: language,
      );
    }
    final summary = line.action == 'review_product'
        ? lines.firstWhere((entry) => entry.id == 'product_summary')
        : null;
    return _response(
      line,
      language,
      confirmationId: _pending?.id,
      substitutions: {'previousPrice': previousPrice},
      summary: summary,
    );
  }

  VoiceResponse _response(
    DemoScriptLine line,
    String language, {
    String? confirmationId,
    Map<String, Object?> substitutions = const {},
    DemoScriptLine? summary,
    bool emptyOrders = false,
  }) {
    String reply(String locale) {
      var template = line.replies[locale] ?? line.replies['en']!;
      if (emptyOrders) {
        return lookupAppLocalizations(Locale(locale)).sellerTodayOrdersReply(0);
      }
      for (final entry in substitutions.entries) {
        template = template.replaceAll('{${entry.key}}', '${entry.value}');
      }
      return template;
    }

    final steps = {
      for (final key in summary?.steps ?? line.steps)
        key: key == 'name' && language == 'en' ? _slots['nameEn'] : _slots[key],
    };
    return VoiceResponse(
      messageEn: reply('en'),
      messageHi: reply('hi'),
      action: confirmationId == null
          ? VoiceActionType.replyOnly
          : VoiceActionType.requestConfirmation,
      kind: line.action == 'cancel'
          ? VoiceResponseKind.cancelled
          : confirmationId == null
          ? VoiceResponseKind.answer
          : VoiceResponseKind.confirmation,
      intentName: line.action,
      parameters: Map.unmodifiable(_slots),
      requiresConfirmation: confirmationId != null,
      confirmation: confirmationId == null
          ? null
          : VoiceConfirmation(
              pendingActionId: confirmationId,
              titleEn: '',
              titleHi: '',
              lines: [
                for (final entry in steps.entries)
                  if (entry.value != null)
                    VoiceConfirmationLine(
                      label: entry.key,
                      value: '${entry.value}',
                    ),
              ],
            ),
      demoTurn: DemoVoiceTurn(
        reply(language),
        steps: steps,
        summary: summary?.replies[language],
        changed: summary == null ? const {} : line.slots.keys.toSet(),
      ),
    );
  }

  void _clear() {
    _pending = null;
    _next = null;
    _slots.clear();
  }

  @override
  Future<VoiceResponse> submitConfirmation({
    required String pendingActionId,
    required bool confirmed,
    String? conversationToken,
  }) async {
    final pending = _pending;
    if (pending == null || pending.id != pendingActionId) {
      throw StateError('Demo confirmation expired');
    }
    _clear();
    final lines = await _script;
    if (confirmed) await commit(pending.action, pending.slots);
    final line = lines.firstWhere(
      (entry) =>
          entry.id ==
          (!confirmed
              ? 'cancel'
              : pending.action == 'review_shop'
              ? 'confirm_shop'
              : 'confirm_product'),
    );
    if (confirmed && pending.action == 'review_price') {
      return const VoiceResponse(
        messageEn: '',
        messageHi: '',
        action: VoiceActionType.replyOnly,
        intentName: 'demoPriceSaved',
      );
    }
    return _response(line, pending.language);
  }
}
