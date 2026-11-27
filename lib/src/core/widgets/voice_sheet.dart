import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../contracts/contracts.dart';
import '../repositories/repositories.dart';

/// Opens the voice-first input sheet with a permanently available typed path.
Future<String?> openVoiceSheet(
  BuildContext context, {
  required SpeechCaptureService speechService,
  required String languageCode,
  required String hint,
  VoiceSessionConfig config = const VoiceSessionConfig(),
}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) => _VoiceSheet(
    speechService: speechService,
    languageCode: languageCode,
    hint: hint,
    config: config,
  ),
);

class _VoiceSheet extends StatefulWidget {
  const _VoiceSheet({
    required this.speechService,
    required this.languageCode,
    required this.hint,
    required this.config,
  });

  final SpeechCaptureService speechService;
  final String languageCode;
  final String hint;
  final VoiceSessionConfig config;

  @override
  State<_VoiceSheet> createState() => _VoiceSheetState();
}

class _VoiceSheetState extends State<_VoiceSheet> {
  final controller = TextEditingController();
  VoiceSessionState sessionState = VoiceSessionState.idle;
  int failedAttempts = 0;
  bool busy = false;
  String? error;

  Future<void> useMicrophone() async {
    if (sessionState == VoiceSessionState.listening) {
      await widget.speechService.stopListening();
      if (mounted) {
        setState(() => sessionState = VoiceSessionState.idle);
      }
      return;
    }

    setState(() {
      busy = true;
      error = null;
      sessionState = VoiceSessionState.processing;
    });

    try {
      await widget.speechService.startListening(
        languageCode: widget.languageCode,
        onTranscript: (transcript) {
          if (!mounted) return;
          controller.text = transcript;
          failedAttempts = 0;
        },
        onListeningChanged: (listening) {
          if (!mounted) return;
          setState(() {
            sessionState = listening
                ? VoiceSessionState.listening
                : VoiceSessionState.idle;
          });
        },
        onError: (_) => showError(),
      );
    } catch (_) {
      showError();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void showError() {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      failedAttempts += 1;
      sessionState = failedAttempts >= widget.config.maxFailuresBeforeManual
          ? VoiceSessionState.manual
          : VoiceSessionState.failed;
      error = l10n.speechUnavailableError;
    });
  }

  void submit() {
    final text = controller.text.trim();
    if (text.isNotEmpty) Navigator.pop(context, text);
  }

  @override
  void dispose() {
    widget.speechService.cancel();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isListening = sessionState == VoiceSessionState.listening;
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          22,
          0,
          22,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.speakOrTypeTitle,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(l10n.deviceSpeechNotice),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: busy ? null : useMicrophone,
                icon: Icon(
                  isListening ? Icons.stop_circle_outlined : Icons.mic_none,
                ),
                label: Text(
                  isListening
                      ? l10n.stopListeningButton
                      : l10n.useMicrophoneButton,
                ),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(error!),
                ),
              const SizedBox(height: 10),
              TextField(
                controller: controller,
                decoration: InputDecoration(labelText: widget.hint),
                onSubmitted: (_) => submit(),
              ),
              const SizedBox(height: 10),
              FilledButton(onPressed: submit, child: Text(l10n.continueButton)),
            ],
          ),
        ),
      ),
    );
  }
}
