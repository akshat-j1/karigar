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

/// Wraps a mic button with pointer-based hold-to-talk (>= 220ms) and quick-tap
/// fallback (< 220ms), avoiding mobile Tooltip/InkWell long-press conflicts.
class HoldToTalkGesture extends StatefulWidget {
  const HoldToTalkGesture({
    super.key,
    required this.onTap,
    required this.onHoldStart,
    required this.onHoldEnd,
    required this.child,
    this.holdDelay = const Duration(milliseconds: 220),
  });

  final VoidCallback onTap;
  final VoidCallback? onHoldStart;
  final VoidCallback? onHoldEnd;
  final Widget child;
  final Duration holdDelay;

  @override
  State<HoldToTalkGesture> createState() => _HoldToTalkGestureState();
}

class _HoldToTalkGestureState extends State<HoldToTalkGesture> {
  Timer? _holdTimer;
  int? _activePointer;
  bool _holdTriggered = false;

  @override
  void dispose() {
    _holdTimer?.cancel();
    super.dispose();
  }

  void _onPointerDown(PointerDownEvent event) {
    if (_activePointer != null) return;
    _activePointer = event.pointer;
    _holdTriggered = false;
    _holdTimer?.cancel();
    if (widget.onHoldStart == null) return;
    _holdTimer = Timer(widget.holdDelay, () {
      if (!mounted || _activePointer != event.pointer) return;
      _holdTriggered = true;
      widget.onHoldStart?.call();
    });
  }

  void _onPointerEnd(PointerEvent event, {required bool isCancel}) {
    if (_activePointer != event.pointer) return;
    _holdTimer?.cancel();
    _holdTimer = null;
    _activePointer = null;
    if (_holdTriggered) {
      _holdTriggered = false;
      widget.onHoldEnd?.call();
    } else if (!isCancel) {
      widget.onTap();
    }
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerDown: _onPointerDown,
    onPointerUp: (e) => _onPointerEnd(e, isCancel: false),
    onPointerCancel: (e) => _onPointerEnd(e, isCancel: true),
    child: widget.child,
  );
}

/// Coordinates hold-to-talk (long-press start, release to stop & preview)
/// against a [SpeechCaptureService] without showing provider selection UI.
class PushToTalkController {
  PushToTalkController({
    required this.context,
    required this.speechService,
    required this.languageCode,
    required this.onResult,
    this.onErrorMessage,
    this.onStateChanged,
    Future<bool> Function()? openSettings,
  }) : _openSettings = openSettings ?? openAppSettings {
    _lifecycle = AppLifecycleListener(onHide: _cancelOnBackground);
  }

  final BuildContext context;
  final SpeechCaptureService speechService;
  final String languageCode;
  final Future<void> Function(VoiceSheetResult result) onResult;
  final void Function(String message)? onErrorMessage;
  final ValueChanged<VoiceSessionState>? onStateChanged;
  final Future<bool> Function() _openSettings;
  late final AppLifecycleListener _lifecycle;

  OverlayEntry? _overlay;
  final ValueNotifier<_HoldOverlayState> _overlayState = ValueNotifier(
    const _HoldOverlayState(isTranscribing: false, partialTranscript: ''),
  );

  bool _active = false;
  bool _disposed = false;
  bool _handledPermissionFailure = false;
  bool _isListening = false;
  bool _releaseRequested = false;
  String _transcript = '';
  String? _errorReason;
  Completer<void>? _doneCompleter;
  int _captureGeneration = 0;

  bool get isActive => _active;

  void _updateOverlay(_HoldOverlayState state) {
    if (!_disposed) {
      _overlayState.value = state;
    }
  }

  /// Begins recording/listening immediately when the user starts holding the mic.
  Future<void> startHold() async {
    if (_active || _disposed) return;
    if (!LanguageCapabilities.supportsVoiceCapture(languageCode)) {
      final l10n = AppLocalizations.of(context);
      onErrorMessage?.call(
        l10n?.voiceUnsupportedLanguageNotice ?? 'Voice is not supported here.',
      );
      return;
    }

    _active = true;
    final generation = ++_captureGeneration;
    _handledPermissionFailure = false;
    _isListening = false;
    _releaseRequested = false;
    _transcript = '';
    _errorReason = null;
    _doneCompleter = Completer<void>();

    MicrophonePermissionStatus permission;
    try {
      permission = await speechService.checkPermission();
    } catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint(
          '[PushToTalkController.checkPermission] ${error.runtimeType}: $error\n$stackTrace',
        );
      }
      permission = MicrophonePermissionStatus.unknown;
    }

    if (generation != _captureGeneration) return;
    if (!context.mounted || _disposed) {
      _active = false;
      _completeDone();
      return;
    }

    if (permission != MicrophonePermissionStatus.granted) {
      _active = false;
      _handledPermissionFailure = true;
      _completeDone();
      await _handleNonGrantedPermission(permission);
      return;
    }

    if (_releaseRequested) {
      _active = false;
      _completeDone();
      return;
    }

    _showOverlay();
    onStateChanged?.call(VoiceSessionState.listening);

    try {
      await speechService.startListening(
        languageCode: languageCode,
        onTranscript: (text) {
          if (generation != _captureGeneration || _disposed) return;
          _transcript = text;
          _updateOverlay(_overlayState.value.copyWith(partialTranscript: text));
        },
        onListeningChanged: (listening) {
          if (generation != _captureGeneration || _disposed) return;
          _isListening = listening;
          if (listening && _releaseRequested) {
            unawaited(_stopAndAwait());
            return;
          }
          if (!listening && _releaseRequested) {
            _completeDone();
          }
        },
        onError: (reason) {
          if (generation != _captureGeneration || _disposed) return;
          _errorReason = reason ?? 'capture_failed';
          _completeDone();
        },
      );
      if (generation == _captureGeneration &&
          _releaseRequested &&
          _isListening) {
        await _stopAndAwait();
      }
    } catch (error) {
      if (generation != _captureGeneration || _disposed) return;
      if (kDebugMode) debugPrint('Hold capture failed (${error.runtimeType})');
      _errorReason = 'capture_failed';
      _completeDone();
    }
  }

  /// Stops recording when the user releases the mic, waits for transcription,
  /// and opens the transcript preview sheet before running the command.
  Future<void> endHold() async {
    if (!_active || _releaseRequested || _disposed) return;
    final generation = _captureGeneration;
    final done = _doneCompleter;
    _releaseRequested = true;
    _updateOverlay(_overlayState.value.copyWith(isTranscribing: true));
    onStateChanged?.call(VoiceSessionState.transcribing);

    if (_isListening) {
      await _stopAndAwait();
    }

    try {
      await done?.future.timeout(const Duration(seconds: 12), onTimeout: () {});
    } finally {
      if (generation == _captureGeneration && !_disposed) {
        _removeOverlay();
        _active = false;
        onStateChanged?.call(VoiceSessionState.idle);
      }
    }

    if (!context.mounted || _disposed || generation != _captureGeneration) {
      return;
    }

    final captured = _transcript.trim();
    if (captured.isEmpty) {
      if (_handledPermissionFailure) return;
      if (_errorReason == 'permission_denied') {
        await _handleNonGrantedPermission(MicrophonePermissionStatus.denied);
        return;
      }
      if (_errorReason == 'permanently_denied') {
        await _handleNonGrantedPermission(
          MicrophonePermissionStatus.permanentlyDenied,
        );
        return;
      }
      if (_errorReason == 'insecure_context_web') {
        await _handleNonGrantedPermission(
          MicrophonePermissionStatus.insecureContextWeb,
        );
        return;
      }
      if (_errorReason == 'busy_other_app') {
        await _handleNonGrantedPermission(
          MicrophonePermissionStatus.busyOtherApp,
        );
        return;
      }
      if (_errorReason == 'unavailable_no_hardware') {
        await _handleNonGrantedPermission(
          MicrophonePermissionStatus.unavailableNoHardware,
        );
        return;
      }
      final l10n = AppLocalizations.of(context);
      final message = _errorReason == DailyVoiceQuotaExceeded.code
          ? (l10n?.voiceDailyQuota ?? 'Daily voice quota reached.')
          : (l10n?.speechUnavailableError ??
                'Could not capture speech. Try holding longer.');
      onErrorMessage?.call(message);
      return;
    }

    final confirmed = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => _TranscriptPreviewSheet(
        initialTranscript: captured,
        languageCode: languageCode,
      ),
    );

    if (!context.mounted || confirmed == null || confirmed.trim().isEmpty) {
      return;
    }

    await onResult(
      VoiceSheetResult(
        transcript: confirmed.trim(),
        source: VoiceInputSource.microphone,
      ),
    );
  }

  void _cancelOnBackground() {
    if (!_active || _disposed) return;
    ++_captureGeneration;
    _active = false;
    _completeDone();
    _removeOverlay();
    onStateChanged?.call(VoiceSessionState.idle);
    unawaited(
      speechService.cancel().catchError((Object error) {
        if (kDebugMode) {
          debugPrint('Hold cancellation failed (${error.runtimeType})');
        }
      }),
    );
  }

  /// Cancels any active hold session and cleans up overlays.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _lifecycle.dispose();
    _completeDone();
    _removeOverlay();
    _overlayState.dispose();
    if (_active) {
      _active = false;
      unawaited(speechService.cancel().catchError((Object _) {}));
    }
  }

  Future<void> _handleNonGrantedPermission(
    MicrophonePermissionStatus initialStatus,
  ) async {
    if (!context.mounted) return;
    final isHindi = languageCode.startsWith('hi');
    final isInsecureLanHttp =
        initialStatus == MicrophonePermissionStatus.insecureContextWeb ||
        (kIsWeb &&
            Uri.base.scheme == 'http' &&
            Uri.base.host != 'localhost' &&
            Uri.base.host != '127.0.0.1');

    if (isInsecureLanHttp) {
      onErrorMessage?.call(
        isHindi
            ? 'माइक के लिए HTTPS लिंक खोलें या Android ऐप इस्तेमाल करें — नीचे टाइप करें।'
            : 'Open the HTTPS link or use the Android app. You can also type below.',
      );
      return;
    }

    if (initialStatus == MicrophonePermissionStatus.permanentlyDenied) {
      await _showOpenSettingsDialog(isHindi: isHindi);
      return;
    }

    if (initialStatus == MicrophonePermissionStatus.busyOtherApp) {
      onErrorMessage?.call(
        isHindi
            ? 'कोई अन्य ऐप (कॉल, रिकॉर्डर या डिक्टेशन) माइक इस्तेमाल कर रहा है। उसे बंद करें या टाइप करें।'
            : 'Another app is using the microphone. Close it and try again, or type below.',
      );
      return;
    }

    if (initialStatus == MicrophonePermissionStatus.unavailableNoHardware) {
      onErrorMessage?.call(
        isHindi ? 'इस डिवाइस पर माइक उपलब्ध नहीं है। कृपया टाइप करके लिखें।' : 'No working microphone is available on this device. Type your command instead.',
      );
      return;
    }

    if (initialStatus == MicrophonePermissionStatus.unknown) {
      onErrorMessage?.call(
        isHindi
            ? 'माइक्रोफ़ोन शुरू नहीं हो सका। कृपया दोबारा कोशिश करें या टाइप करें।'
            : 'Could not access the microphone. Try again or type your command.',
      );
      return;
    }

    final allowed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          isHindi ? 'माइक्रोफ़ोन की अनुमति दें' : 'Allow Microphone Permission',
        ),
        content: Text(
          isHindi ? 'बोलकर कमांड देने के लिए माइक्रोफ़ोन की अनुमति ज़रूरी है।' : 'Microphone access is required for hold-to-talk voice commands.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              MaterialLocalizations.of(dialogContext).cancelButtonLabel,
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(isHindi ? 'अनुमति दें' : 'Allow Permission'),
          ),
        ],
      ),
    );

    if (allowed != true || !context.mounted) return;

    var status = MicrophonePermissionStatus.denied;
    final service = speechService;
    if (service is MicrophonePermissionRequester) {
      status = await (service as MicrophonePermissionRequester)
          .requestPermission();
    } else {
      status = await service.checkPermission();
    }

    if (!context.mounted) return;
    if (status == MicrophonePermissionStatus.granted) {
      onErrorMessage?.call(
        isHindi
            ? 'माइक की अनुमति मिल गई! अब बोलने के लिए माइक दबाकर रखें।'
            : 'Microphone enabled! Hold the mic button to speak.',
      );
      return;
    }

    if (status == MicrophonePermissionStatus.permanentlyDenied) {
      await _showOpenSettingsDialog(isHindi: isHindi);
      return;
    }

    onErrorMessage?.call(_messageForNonGrantedStatus(status, isHindi: isHindi));
  }

  Future<void> _showOpenSettingsDialog({required bool isHindi}) async {
    if (!context.mounted) return;
    if (kIsWeb) {
      onErrorMessage?.call(
        isHindi
            ? 'ब्राउज़र में माइक ब्लॉक है। URL बार की साइट सेटिंग्स से माइक चालू करें।'
            : 'Microphone is blocked in your browser. Allow mic access in browser site settings.',
      );
      return;
    }
    final open = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          isHindi
              ? 'ऐप सेटिंग्स से माइक चालू करें'
              : 'Enable Microphone in Settings',
        ),
        content: Text(
          isHindi
              ? 'माइक्रोफ़ोन अनुमति स्थायी रूप से बंद है। बोलकर कमांड देने के लिए सेटिंग्स खोलकर अनुमति दें।'
              : 'Microphone permission was permanently denied. Open app settings to turn it on, or use typed input.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              MaterialLocalizations.of(dialogContext).cancelButtonLabel,
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(isHindi ? 'सेटिंग्स खोलें' : 'Open settings'),
          ),
        ],
      ),
    );
    if (open == true) {
      await _openSettings();
    }
  }

  String _messageForNonGrantedStatus(
    MicrophonePermissionStatus status, {
    required bool isHindi,
  }) => switch (status) {
    MicrophonePermissionStatus.insecureContextWeb =>
      isHindi
          ? 'माइक के लिए HTTPS लिंक खोलें या Android ऐप इस्तेमाल करें — नीचे टाइप करें।'
          : 'Open the HTTPS link or use the Android app. You can also type below.',
    MicrophonePermissionStatus.busyOtherApp =>
      isHindi
          ? 'कोई अन्य ऐप माइक इस्तेमाल कर रहा है। उसे बंद करें या टाइप करें।'
          : 'Another app is using the microphone. Close it and try again, or type below.',
    MicrophonePermissionStatus.unavailableNoHardware ||
    MicrophonePermissionStatus.unavailable =>
      isHindi ? 'इस डिवाइस पर माइक उपलब्ध नहीं है। कृपया टाइप करके लिखें।' : 'No working microphone is available on this device. Type your command instead.',
    MicrophonePermissionStatus.unknown =>
      isHindi
          ? 'माइक्रोफ़ोन शुरू नहीं हो सका। कृपया दोबारा कोशिश करें या टाइप करें।'
          : 'Could not access the microphone. Try again or type your command.',
    MicrophonePermissionStatus.permanentlyDenied =>
      isHindi
          ? 'माइक अनुमति बंद है। ऐप सेटिंग्स खोलकर अनुमति दें।'
          : 'Microphone permission is blocked. Open settings to enable it.',
    MicrophonePermissionStatus.denied || MicrophonePermissionStatus.granted =>
      isHindi
          ? 'माइक्रोफ़ोन की अनुमति नहीं मिली। ब्राउज़र/ऐप सेटिंग्स से माइक चालू करें।'
          : 'Microphone permission denied. Enable mic access in browser or app settings.',
  };

  Future<void> _stopAndAwait() async {
    try {
      await speechService.stopListening();
      if (!_isListening) {
        _completeDone();
      }
    } catch (_) {
      _errorReason ??= 'stop_failed';
      _completeDone();
    }
  }

  void _completeDone() {
    if (_doneCompleter != null && !_doneCompleter!.isCompleted) {
      _doneCompleter!.complete();
    }
  }

  void _showOverlay() {
    _removeOverlay();
    if (_disposed) return;
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;
    _updateOverlay(
      const _HoldOverlayState(isTranscribing: false, partialTranscript: ''),
    );
    _overlay = OverlayEntry(
      builder: (_) => _HoldToTalkOverlay(
        stateListenable: _overlayState,
        languageCode: languageCode,
      ),
    );
    overlay.insert(_overlay!);
  }

  void _removeOverlay() {
    _overlay?.remove();
    _overlay = null;
  }
}

class _HoldOverlayState {
  const _HoldOverlayState({
    required this.isTranscribing,
    required this.partialTranscript,
  });

  final bool isTranscribing;
  final String partialTranscript;

  _HoldOverlayState copyWith({
    bool? isTranscribing,
    String? partialTranscript,
  }) => _HoldOverlayState(
    isTranscribing: isTranscribing ?? this.isTranscribing,
    partialTranscript: partialTranscript ?? this.partialTranscript,
  );
}

class _HoldToTalkOverlay extends StatelessWidget {
  const _HoldToTalkOverlay({
    required this.stateListenable,
    required this.languageCode,
  });

  final ValueNotifier<_HoldOverlayState> stateListenable;
  final String languageCode;

  @override
  Widget build(BuildContext context) {
    final isHindi = languageCode.startsWith('hi');
    return Positioned(
      left: 20,
      right: 20,
      bottom: 108,
      child: IgnorePointer(
        child: Material(
          color: Colors.transparent,
          child: ValueListenableBuilder<_HoldOverlayState>(
            valueListenable: stateListenable,
            builder: (context, state, _) {
              final title = state.isTranscribing
                  ? (isHindi ? 'आपकी आवाज़ समझ रहे हैं…' : 'Processing speech…')
                  : (isHindi
                        ? 'सुन रहे हैं… भेजने के लिए छोड़ें'
                        : 'Listening… Release to preview');
              return Center(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 380),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: rustDark,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x38000000),
                        blurRadius: 18,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            state.isTranscribing
                                ? Icons.hourglass_top_rounded
                                : Icons.mic_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (state.partialTranscript.trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          state.partialTranscript,
                          textAlign: TextAlign.center,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFFFEFE6),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TranscriptPreviewSheet extends StatefulWidget {
  const _TranscriptPreviewSheet({
    required this.initialTranscript,
    required this.languageCode,
  });

  final String initialTranscript;
  final String languageCode;

  @override
  State<_TranscriptPreviewSheet> createState() =>
      _TranscriptPreviewSheetState();
}

class _TranscriptPreviewSheetState extends State<_TranscriptPreviewSheet> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialTranscript,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _confirm() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) {
    final isHindi = widget.languageCode.startsWith('hi');
    return Padding(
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
              isHindi ? 'आपने यह बोला' : 'You said',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 6),
            Text(
              isHindi
                  ? 'कमांड चलाने से पहले जांच लें या सुधारें।'
                  : 'Review or edit your command before running.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              minLines: 2,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _confirm(),
              decoration: const InputDecoration(border: OutlineInputBorder()),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      MaterialLocalizations.of(context).cancelButtonLabel,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _confirm,
                    icon: const Icon(Icons.send_rounded, size: 18),
                    label: Text(isHindi ? 'भेजें' : 'Send'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
