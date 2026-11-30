import 'dart:async';

import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../contracts/contracts.dart';
import '../localization/language_capabilities.dart';
import '../repositories/repositories.dart';
import '../theme/design.dart';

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
  Widget Function(void Function(String fieldKey) onTapStep)? guidanceBuilder,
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
    guidanceBuilder: guidanceBuilder,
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
    this.guidanceBuilder,
  });

  final SpeechCaptureService speechService;
  final String languageCode;
  final String hint;
  final VoiceSessionConfig config;
  final bool usesProviderCheck;
  final void Function()? onCaptureFailure;
  final Widget? guidance;
  final Widget Function(void Function(String fieldKey) onTapStep)?
  guidanceBuilder;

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
  late bool _autoSubmitOnPause = widget.config.autoSubmitOnPause;
  Timer? _handsFreeStop;
  Timer? _pauseSubmitTimer;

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

  void _schedulePauseSubmit() {
    _pauseSubmitTimer?.cancel();
    if (!_autoSubmitOnPause ||
        busy ||
        sessionState == VoiceSessionState.listening ||
        controller.text.trim().isEmpty) {
      return;
    }
    _pauseSubmitTimer = Timer(widget.config.dictationPauseDuration, submit);
  }

  void _focusStepForCorrection(String fieldKey) {
    _pauseSubmitTimer?.cancel();
    setState(() {
      typedInput = true;
      _fromMic = false;
      autoListen = false;
      controller.text = '$fieldKey: ';
      controller.selection = TextSelection.collapsed(
        offset: controller.text.length,
      );
    });
    _inputFocusNode.requestFocus();
  }

  Future<void> _activateKeyboardPath() async {
    _pauseSubmitTimer?.cancel();
    if (sessionState == VoiceSessionState.listening) {
      await useMicrophone();
      if (!mounted) return;
    }
    setState(() {
      typedInput = true;
      _fromMic = false;
      autoListen = false;
    });
    _inputFocusNode.requestFocus();
  }

  Future<void> useMicrophone() async {
    _pauseSubmitTimer?.cancel();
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
            _handsFreeStop = Timer(const Duration(seconds: 8), () {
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
    _pauseSubmitTimer?.cancel();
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
    _pauseSubmitTimer?.cancel();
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
    _pauseSubmitTimer?.cancel();
    unawaited(widget.speechService.cancel().catchError((Object _) {}));
    _inputFocusNode.dispose();
    controller.dispose();
    super.dispose();
  }

  Widget _buildPathOptions(BuildContext context, AppLocalizations l10n) {
    final isListening = sessionState == VoiceSessionState.listening;
    final keyboardButton = Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: typedInput ? sand : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadii.feature),
      ),
      child: OutlinedButton(
        onPressed: _activateKeyboardPath,
        child: Text(l10n.dictateKeyboardButton, textAlign: TextAlign.center),
      ),
    );

    if (!_micSupported) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [keyboardButton],
      );
    }

    final micButton = AnimatedContainer(
      duration: motionDuration(context, const Duration(milliseconds: 240)),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isListening ? sand : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadii.feature),
      ),
      child: AnimatedScale(
        scale: isListening ? 1.02 : 1.0,
        duration: motionDuration(context, const Duration(milliseconds: 180)),
        child: OutlinedButton(
          onPressed: busy ? null : useMicrophone,
          child: Text(
            isListening ? l10n.stopListeningButton : l10n.useMicrophoneButton,
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1.0);
        final useRow = constraints.maxWidth >= 460 && textScale <= 1.2;
        if (useRow) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: micButton),
              const SizedBox(width: 8),
              Expanded(child: keyboardButton),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [micButton, const SizedBox(height: 8), keyboardButton],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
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
              const SizedBox(height: 12),
              if (widget.guidanceBuilder != null)
                widget.guidanceBuilder!(_focusStepForCorrection)
              else
                ?widget.guidance,
              _buildPathOptions(context, l10n),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(error!),
                ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                focusNode: _inputFocusNode,
                autofocus: widget.config.autoFocusTypedInput && !autoListen,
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
                  _schedulePauseSubmit();
                },
                decoration: InputDecoration(
                  labelText: widget.hint,
                  hintText: l10n.dictateInputHint,
                  alignLabelWithHint: true,
                  border: const OutlineInputBorder(),
                ),
                onSubmitted: (_) => submit(),
              ),
              const SizedBox(height: 6),
              SwitchListTile.adaptive(
                value: _autoSubmitOnPause,
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(l10n.autoSendOnPauseLabel),
                onChanged: (enabled) {
                  setState(() => _autoSubmitOnPause = enabled);
                  if (enabled) {
                    _schedulePauseSubmit();
                  } else {
                    _pauseSubmitTimer?.cancel();
                  }
                },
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
