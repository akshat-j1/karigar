import 'dart:async';

import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../contracts/contracts.dart';
import '../localization/language_capabilities.dart';
import '../repositories/repositories.dart';

/// Opens the voice-first input sheet and returns both transcript and source.
Future<VoiceSheetResult?> openVoiceInputSheet(
  BuildContext context, {
  required SpeechCaptureService speechService,
  required String languageCode,
  required String hint,
  bool usesProviderCheck = false,
  void Function()? onCaptureFailure,
  VoiceSessionConfig config = const VoiceSessionConfig(),
  Widget? guidance,
}) => showModalBottomSheet<VoiceSheetResult>(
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
    guidance: guidance,
  ),
);

/// Opens the voice-first input sheet with a permanently available typed path.
Future<String?> openVoiceSheet(
  BuildContext context, {
  required SpeechCaptureService speechService,
  required String languageCode,
  required String hint,
  bool usesProviderCheck = false,
  void Function()? onCaptureFailure,
  VoiceSessionConfig config = const VoiceSessionConfig(),
}) async => (await openVoiceInputSheet(
  context,
  speechService: speechService,
  languageCode: languageCode,
  hint: hint,
  usesProviderCheck: usesProviderCheck,
  onCaptureFailure: onCaptureFailure,
  config: config,
))?.transcript;

class _VoiceSheet extends StatefulWidget {
  const _VoiceSheet({
    required this.speechService,
    required this.languageCode,
    required this.hint,
    required this.config,
    required this.usesProviderCheck,
    this.onCaptureFailure,
    this.guidance,
  });

  final SpeechCaptureService speechService;
  final String languageCode;
  final String hint;
  final VoiceSessionConfig config;
  final bool usesProviderCheck;
  final void Function()? onCaptureFailure;
  final Widget? guidance;

  @override
  State<_VoiceSheet> createState() => _VoiceSheetState();
}

class _VoiceSheetState extends State<_VoiceSheet> {
  final controller = TextEditingController();
  final _inputFocusNode = FocusNode();
  VoiceSessionState sessionState = VoiceSessionState.idle;
  int failedAttempts = 0;
  bool busy = false;
  String? error;
  bool autoListen = false;
  bool typedInput = false;
  bool _fromMic = false;
  bool _submitted = false;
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
      _fromMic = false;
      sessionState = VoiceSessionState.processing;
    });

    try {
      await widget.speechService.startListening(
        languageCode: widget.languageCode,
        onTranscript: (transcript) {
          if (!mounted || typedInput) return;
          controller.text = transcript;
          _fromMic = true;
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
    if (_submitted || !mounted) return;
    final text = controller.text.trim();
    if (text.isEmpty) return;
    _submitted = true;
    final source = _fromMic && !typedInput
        ? VoiceInputSource.microphone
        : VoiceInputSource.typed;
    Navigator.pop(context, VoiceSheetResult(transcript: text, source: source));
  }

  @override
  void dispose() {
    _handsFreeStop?.cancel();
    unawaited(widget.speechService.cancel().catchError((Object _) {}));
    _inputFocusNode.dispose();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isHindi = widget.languageCode.startsWith('hi');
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
                isHindi ? 'अपना कमांड लिखें' : 'Type your command',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              Text(
                isHindi
                    ? 'बोलने के लिए माइक बटन दबाकर रखें, या नीचे टाइप करें।'
                    : 'Hold the mic button to speak directly, or type below.',
              ),
              const SizedBox(height: 12),
              ?widget.guidance,
              if (error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(error!),
                ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                focusNode: _inputFocusNode,
                autofocus: true,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.send,
                minLines: 3,
                maxLines: 5,
                autocorrect: false,
                enableSuggestions: false,
                textCapitalization: TextCapitalization.none,
                autofillHints: null,
                onChanged: (value) {
                  setState(() {
                    typedInput = true;
                    _fromMic = false;
                    autoListen = false;
                  });
                },
                decoration: InputDecoration(
                  labelText: widget.hint,
                  alignLabelWithHint: true,
                  border: const OutlineInputBorder(),
                ),
                onSubmitted: (_) => submit(),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: submit,
                icon: const Icon(Icons.send_rounded, size: 18),
                label: Text(isHindi ? 'भेजें' : 'Send'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
