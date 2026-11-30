import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/contracts/contracts.dart';
import '../../core/localization/localized_labels.dart';

enum VoiceEdit { speak }

class VoiceRevision {
  const VoiceRevision(this.transcript, {required this.replaceTranscript});

  final String transcript;
  final bool replaceTranscript;
}

String voiceFieldLabel(AppLocalizations l10n, String field) => switch (field) {
  'name' => l10n.voiceName,
  'artisan' => l10n.artisanNameField,
  'category' => l10n.categoryField,
  'price' => l10n.priceField,
  'quantity' => l10n.stockField,
  'description' => l10n.voiceDescription,
  'customer' => l10n.voiceCustomer,
  'product' => l10n.voiceProduct,
  'amount' => l10n.voiceAmount,
  'orderRef' => l10n.voiceOrderRef,
  'nextStatus' => l10n.voiceNextStatus,
  _ => l10n.voiceTranscript,
};

Future<Object?> reviewVoiceAction(
  BuildContext context,
  VoiceResponse response,
  String transcript,
) => showDialog<Object>(
  context: context,
  builder: (context) => _VoiceReview(response, transcript),
);

class _VoiceReview extends StatefulWidget {
  const _VoiceReview(this.response, this.transcript);

  final VoiceResponse response;
  final String transcript;

  @override
  State<_VoiceReview> createState() => _VoiceReviewState();
}

class _VoiceReviewState extends State<_VoiceReview> {
  late final _transcript = TextEditingController(text: widget.transcript);
  late final _fields = {
    for (final line in widget.response.confirmation!.lines)
      line.label: TextEditingController(text: line.value),
  };

  @override
  void dispose() {
    _transcript.dispose();
    for (final controller in _fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  VoiceRevision? get _edited {
    final submitted = _transcript.text.trim();
    final changes = [
      for (final line in widget.response.confirmation!.lines)
        if (_fields[line.label]!.text.trim() != line.value)
          '${line.label}: ${_fields[line.label]!.text.trim()}',
    ];
    final replaced = submitted != widget.transcript;
    if (replaced) changes.insert(0, submitted);
    return changes.isEmpty
        ? null
        : VoiceRevision(changes.join('\n'), replaceTranscript: replaced);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final updated = _edited;
    return AlertDialog(
      title: Text(l10n.voiceReview),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _transcript,
              keyboardType: TextInputType.multiline,
              minLines: 1,
              maxLines: 3,
              autocorrect: false,
              enableSuggestions: false,
              textCapitalization: TextCapitalization.none,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(labelText: l10n.voiceTranscript),
            ),
            for (final field in _fields.entries) ...[
              if (field.key == 'category')
                if (Category.values.asNameMap()[field.value.text.trim()]
                    case final cat?)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        '${voiceFieldLabel(l10n, field.key)}: ${categoryLabel(l10n, cat)}',
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
              TextField(
                controller: field.value,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: voiceFieldLabel(l10n, field.key),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.cancelButton),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, VoiceEdit.speak),
          child: Text(l10n.voiceSpeakCorrection),
        ),
        FilledButton(
          onPressed: updated?.transcript.trim().isEmpty == true
              ? null
              : () => Navigator.pop<Object>(context, updated ?? true),
          child: Text(
            updated == null ? l10n.voiceConfirm : l10n.voiceReviewChanges,
          ),
        ),
      ],
    );
  }
}
