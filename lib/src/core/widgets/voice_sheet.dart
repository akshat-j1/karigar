import 'dart:async';

import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../contracts/contracts.dart';
import '../localization/language_capabilities.dart';
import '../repositories/repositories.dart';
import '../theme/design.dart';

/// Opens the voice-first input sheet with a permanently available typed path.
Future<String?> openVoiceSheet(
  BuildContext context, {
  required SpeechCaptureService speechService,
  required String languageCode,
  required String hint,
  bool usesProviderCheck = false,
  void Function()? onCaptureFailure,
  VoiceSessionConfig config = const VoiceSessionConfig(),
}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) => _VoiceSheet(
    speechService: speechService,
    languageCode: languageCode,
    hint: hint,
    usesProviderCheck: usesProviderCheck,
    onCaptureFailure: onCaptureFailure,
    config: config,
  ),
);

class _VoiceSheet extends StatefulWidget {
  const _VoiceSheet({
    required this.speechService,
    required this.languageCode,
    required this.hint,
    required this.config,
    required this.usesProviderCheck,
    this.onCaptureFailure,
  });

  final SpeechCaptureService speechService;
  final String languageCode;
  final String hint;
  final VoiceSessionConfig config;
  final bool usesProviderCheck;
  final void Function()? onCaptureFailure;

  @override
  State<_VoiceSheet> createState() => _VoiceSheetState();
}

class _VoiceSheetState extends State<_VoiceSheet> {
  final controller = TextEditingController();
  VoiceSessionState sessionState = VoiceSessionState.idle;
  int failedAttempts = 0;
  bool busy = false;
  String? error;
  bool autoListen = false;
  bool typedInput = false;
  Timer? _handsFreeStop;

  bool get _micSupported =>
      LanguageCapabilities.supportsVoiceCapture(widget.languageCode);

  @override
  void initState() {
    super.initState();
    autoListen = widget.config.handsFreeEnabled && _micSupported;
    if (autoListen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) useMicrophone();
      });
    }
  }

  Future<void> useMicrophone() async {
    if (sessionState == VoiceSessionState.listening) {
      autoListen = false;
      setState(() => busy = true);
      try {
        await widget.speechService.stopListening();
      } catch (_) {
        showError();
      } finally {
        if (mounted) {
          setState(() {
            busy = false;
            if (sessionState == VoiceSessionState.listening) {
              sessionState = VoiceSessionState.idle;
            }
          });
        }
      }
      return;
    }

    setState(() {
      busy = true;
      error = null;
      typedInput = false;
      sessionState = VoiceSessionState.processing;
    });

    try {
      await widget.speechService.startListening(
        languageCode: widget.languageCode,
        onTranscript: (transcript) {
          if (!mounted || typedInput) return;
          controller.text = transcript;
          failedAttempts = 0;
        },
        onListeningChanged: (listening) {
          if (!mounted) return;
          _handsFreeStop?.cancel();
          if (listening && autoListen) {
            _handsFreeStop = Timer(const Duration(seconds: 7), () {
              if (mounted) {
                unawaited(
                  widget.speechService.stopListening().catchError((Object _) {
                    showError();
                  }),
                );
              }
            });
          }
          setState(() {
            if (listening) {
              sessionState = VoiceSessionState.listening;
            } else if (sessionState == VoiceSessionState.listening) {
              sessionState = VoiceSessionState.idle;
            }
          });
          final capture = widget.speechService;
          if (!listening &&
              autoListen &&
              !typedInput &&
              capture is FinalTranscriptCapture &&
              (capture as FinalTranscriptCapture).canAutoSubmitTranscript &&
              controller.text.trim().isNotEmpty) {
            autoListen = false;
            submit();
          }
        },
        onError: showError,
      );
    } catch (_) {
      showError();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void showError([String? reason]) {
    if (!mounted) return;
    autoListen = false;
    _handsFreeStop?.cancel();
    widget.onCaptureFailure?.call();
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      failedAttempts += 1;
      sessionState = failedAttempts >= widget.config.maxFailuresBeforeManual
          ? VoiceSessionState.manual
          : VoiceSessionState.failed;
      error = reason == DailyVoiceQuotaExceeded.code
          ? l10n.voiceDailyQuota
          : l10n.speechUnavailableError;
    });
  }

  void submit() {
    final text = controller.text.trim();
    if (text.isNotEmpty) Navigator.pop(context, text);
  }

  @override
  void dispose() {
    _handsFreeStop?.cancel();
    unawaited(widget.speechService.cancel().catchError((Object _) {}));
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
              Text(
                !_micSupported
                    ? l10n.voiceUnsupportedLanguageNotice
                    : widget.usesProviderCheck
                    ? l10n.voiceProviderNotice
                    : l10n.deviceSpeechNotice,
              ),
              if (_micSupported) ...[
                const SizedBox(height: 12),
                AnimatedContainer(
                  duration: motionDuration(
                    context,
                    const Duration(milliseconds: 240),
                  ),
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: isListening ? sand : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadii.feature),
                  ),
                  child: AnimatedScale(
                    scale: isListening ? 1.02 : 1.0,
                    duration: motionDuration(
                      context,
                      const Duration(milliseconds: 180),
                    ),
                    child: OutlinedButton.icon(
                      onPressed: busy ? null : useMicrophone,
                      icon: Icon(
                        isListening
                            ? Icons.stop_circle_outlined
                            : Icons.mic_none,
                      ),
                      label: Text(
                        isListening
                            ? l10n.stopListeningButton
                            : l10n.useMicrophoneButton,
                      ),
                    ),
                  ),
                ),
              ],
              if (error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(error!),
                ),
              const SizedBox(height: 10),
              TextField(
                controller: controller,
                onChanged: (_) {
                  typedInput = true;
                  autoListen = false;
                },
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
