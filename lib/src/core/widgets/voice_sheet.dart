import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;
import 'package:karigar/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart'
    show openAppSettings;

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
  Future<bool> Function()? openSettings,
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
    openSettings: openSettings,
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
  Future<bool> Function()? openSettings,
}) async => (await openVoiceInputSheet(
  context,
  speechService: speechService,
  languageCode: languageCode,
  hint: hint,
  usesProviderCheck: usesProviderCheck,
  onCaptureFailure: onCaptureFailure,
  config: config,
  openSettings: openSettings,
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
    this.openSettings,
  });

  final SpeechCaptureService speechService;
  final String languageCode;
  final String hint;
  final VoiceSessionConfig config;
  final bool usesProviderCheck;
  final void Function()? onCaptureFailure;
  final Widget? guidance;
  final Future<bool> Function()? openSettings;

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
  bool _showOpenSettings = false;
  bool autoListen = false;
  bool typedInput = false;
  bool _fromMic = false;
  bool _submitted = false;
  late bool _autoSubmitOnPause = widget.config.autoSubmitOnPause;
  Timer? _handsFreeStop;
  Timer? _pauseSubmitTimer;
  late final AppLifecycleListener _lifecycle;
  int _captureGeneration = 0;

  bool get _micSupported =>
      LanguageCapabilities.supportsVoiceCapture(widget.languageCode);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _cancelOnBackground);
    autoListen = widget.config.handsFreeEnabled && _micSupported;
    if (autoListen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) useMicrophone();
      });
    }
  }

  void _cancelOnBackground() {
    _pauseSubmitTimer?.cancel();
    if (_submitted ||
        sessionState != VoiceSessionState.listening &&
            sessionState != VoiceSessionState.processing) {
      return;
    }
    ++_captureGeneration;
    _handsFreeStop?.cancel();
    setState(() {
      autoListen = false;
      busy = false;
      sessionState = VoiceSessionState.idle;
    });
    unawaited(
      widget.speechService.cancel().catchError((Object error) {
        if (kDebugMode) {
          debugPrint('Voice input cancellation failed (${error.runtimeType})');
        }
      }),
    );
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
      } catch (error) {
        if (kDebugMode) {
          debugPrint('Voice input could not stop (${error.runtimeType})');
        }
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

    final generation = ++_captureGeneration;
    bool isCurrent() =>
        mounted && generation == _captureGeneration && !_submitted;
    setState(() {
      busy = true;
      error = null;
      _showOpenSettings = false;
      typedInput = false;
      _fromMic = false;
      sessionState = VoiceSessionState.processing;
    });

    try {
      final service = widget.speechService;
      if (service is MicrophonePermissionRequester) {
        var permission = await service.checkPermission();
        if (!isCurrent()) return;
        if (permission != MicrophonePermissionStatus.granted &&
            permission != MicrophonePermissionStatus.permanentlyDenied &&
            permission != MicrophonePermissionStatus.insecureContextWeb) {
          permission = await (service as MicrophonePermissionRequester)
              .requestPermission();
        }
        if (!isCurrent()) return;
        if (permission != MicrophonePermissionStatus.granted) {
          final code = switch (permission) {
            MicrophonePermissionStatus.permanentlyDenied =>
              'permanently_denied',
            MicrophonePermissionStatus.insecureContextWeb =>
              'insecure_context_web',
            MicrophonePermissionStatus.busyOtherApp => 'busy_other_app',
            MicrophonePermissionStatus.unavailableNoHardware =>
              'unavailable_no_hardware',
            MicrophonePermissionStatus.unknown => 'unknown_mic_error',
            _ => 'permission_denied',
          };
          showError(code);
          return;
        }
      }
      await service.startListening(
        languageCode: widget.languageCode,
        onTranscript: (transcript) {
          if (!isCurrent() || typedInput) return;
          final cleaned = transcript.trim();
          if (cleaned == 'बस' || cleaned.toLowerCase() == 'bas') {
            autoListen = false;
            _submitted = true;
            Navigator.pop(context);
            return;
          }
          controller.text = transcript;
          _fromMic = true;
          failedAttempts = 0;
        },
        onListeningChanged: (listening) {
          if (!isCurrent()) return;
          _handsFreeStop?.cancel();
          if (listening && autoListen) {
            _handsFreeStop = Timer(const Duration(seconds: 8), () {
              if (isCurrent()) {
                unawaited(
                  widget.speechService.stopListening().catchError((
                    Object error,
                  ) {
                    if (kDebugMode) {
                      debugPrint(
                        'Voice input timeout stop failed (${error.runtimeType})',
                      );
                    }
                    if (isCurrent()) showError();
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
        onError: (reason) {
          if (isCurrent()) showError(reason);
        },
      );
    } catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint(
          '[VoiceSheet.useMicrophone] ${error.runtimeType}: $error\n$stackTrace',
        );
      }
      if (isCurrent()) showError();
    } finally {
      if (isCurrent()) setState(() => busy = false);
    }
  }

  void showError([String? reason]) {
    if (!mounted) return;
    autoListen = false;
    _handsFreeStop?.cancel();
    _pauseSubmitTimer?.cancel();
    widget.onCaptureFailure?.call();
    final l10n = AppLocalizations.of(context)!;
    final isHindi = widget.languageCode.startsWith('hi');
    final isInsecureLanHttp =
        kIsWeb &&
        Uri.base.scheme == 'http' &&
        Uri.base.host != 'localhost' &&
        Uri.base.host != '127.0.0.1';
    setState(() {
      failedAttempts += 1;
      sessionState = failedAttempts >= widget.config.maxFailuresBeforeManual
          ? VoiceSessionState.manual
          : VoiceSessionState.failed;
      _showOpenSettings = reason == 'permanently_denied' && !kIsWeb;
      error = switch (reason) {
        DailyVoiceQuotaExceeded.code => l10n.voiceDailyQuota,
        'insecure_context_web' =>
          isHindi
              ? 'माइक के लिए HTTPS लिंक खोलें या Android ऐप इस्तेमाल करें — नीचे टाइप करें।'
              : 'Open the HTTPS link or use the Android app. You can also type below.',
        'permission_denied' when isInsecureLanHttp =>
          isHindi
              ? 'माइक के लिए HTTPS लिंक खोलें या Android ऐप इस्तेमाल करें — नीचे टाइप करें।'
              : 'Open the HTTPS link or use the Android app. You can also type below.',
        'permanently_denied' =>
          kIsWeb
              ? (isHindi
                    ? 'ब्राउज़र में माइक ब्लॉक है। साइट सेटिंग्स से माइक चालू करें या नीचे टाइप करें।'
                    : 'Microphone is blocked in browser settings. Allow mic access or type below.')
              : (isHindi
                    ? 'माइक्रोफ़ोन अनुमति स्थायी रूप से बंद है। सेटिंग्स खोलकर अनुमति दें या नीचे टाइप करें।'
                    : 'Microphone permission is blocked. Open settings to enable it, or type below.'),
        'busy_other_app' =>
          isHindi
              ? 'कोई अन्य ऐप माइक इस्तेमाल कर रहा है। उसे बंद करें या नीचे टाइप करें।'
              : 'Another app is using the microphone. Close it and try again, or type below.',
        'unavailable_no_hardware' =>
          isHindi ? 'इस डिवाइस पर माइक उपलब्ध नहीं है। नीचे टाइप करके लिखें।' : 'No working microphone is available on this device. Type below instead.',
        'unknown_mic_error' =>
          isHindi
              ? 'माइक्रोफ़ोन शुरू नहीं हो सका। दोबारा कोशिश करें या नीचे टाइप करें।'
              : 'Could not access the microphone. Try again or type below.',
        _ => l10n.speechUnavailableError,
      };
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
    _lifecycle.dispose();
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
              ?widget.guidance,
              _buildPathOptions(context, l10n),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(error!),
                      if (_showOpenSettings) ...[
                        const SizedBox(height: 6),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final opener =
                                widget.openSettings ?? openAppSettings;
                            await opener();
                          },
                          icon: const Icon(Icons.settings_outlined, size: 18),
                          label: Text(
                            widget.languageCode.startsWith('hi')
                                ? 'सेटिंग्स खोलें'
                                : 'Open settings',
                          ),
                        ),
                      ],
                    ],
                  ),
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
