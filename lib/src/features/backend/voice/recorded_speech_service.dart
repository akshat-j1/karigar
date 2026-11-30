import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:record/record.dart';

import '../../../core/contracts/contracts.dart';
import '../../../core/repositories/repositories.dart';
import 'browser_mic_permission.dart';
import 'mic_permission_classifier.dart';
import 'supabase_voice_transport.dart';

class SupabaseAudioTranscription implements AudioTranscriptionService {
  SupabaseAudioTranscription(this._transport);

  final SupabaseVoiceTransport _transport;

  @override
  SpeechProviderId get providerId => SpeechProviderId.sarvam;

  @override
  Future<SpeechProviderStatus> providerStatus() async {
    final available = await _transport.supports('transcription');
    return SpeechProviderStatus(
      providerId: providerId,
      isConfigured: available,
      isAvailable: available,
    );
  }

  @override
  Future<SpeechTranscriptionResult> transcribeAudio({
    required List<int> audioBytes,
    required String mimeType,
    required String languageCode,
  }) async {
    final response = await _transport.invoke(
      'voice-transcribe',
      body: Uint8List.fromList(audioBytes),
      headers: {'content-type': mimeType, 'x-language-code': languageCode},
    );
    return SpeechTranscriptionResult(
      transcript: response['transcript'] as String,
      languageCode: response['languageCode'] as String,
      latencyMs: response['latencyMs'] as int,
      providerId: providerId,
    );
  }
}

class RecordedSpeechService
    implements
        SpeechCaptureService,
        FinalTranscriptCapture,
        MicrophonePermissionRequester {
  RecordedSpeechService(
    this._transcription,
    this._fallback, {
    AudioRecorder? initialRecorder,
    this.isWeb = kIsWeb,
    Future<MicrophonePermissionStatus> Function()? checkBrowserPermission,
    Future<MicrophonePermissionStatus> Function()? requestBrowserPermission,
    Future<MicrophonePermissionStatus?> Function()? checkNativePermission,
    Future<MicrophonePermissionStatus?> Function()? requestNativePermission,
  }) : _recorder = initialRecorder,
       _checkBrowserPermission =
           checkBrowserPermission ?? checkBrowserMicPermission,
       _requestBrowserPermission =
           requestBrowserPermission ?? requestBrowserMicPermission,
       _checkNativePermission =
           checkNativePermission ?? nativeCheckMicrophonePermission,
       _requestNativePermission =
           requestNativePermission ?? nativeRequestMicrophonePermission;

  static const _maxBytes = 25 * 16000 * 2;
  final AudioTranscriptionService _transcription;
  final SpeechCaptureService _fallback;
  final bool isWeb;
  final Future<MicrophonePermissionStatus> Function() _checkBrowserPermission;
  final Future<MicrophonePermissionStatus> Function() _requestBrowserPermission;
  final Future<MicrophonePermissionStatus?> Function() _checkNativePermission;
  final Future<MicrophonePermissionStatus?> Function() _requestNativePermission;
  AudioRecorder? _recorder;
  Future<void>? _closing;
  Future<void> get _ready => _closing ?? Future.value();
  Timer? _deadline;
  StreamSubscription<Uint8List>? _subscription;
  BytesBuilder? _samples;
  _RecordingCallbacks? _callbacks;
  bool _usingFallback = false;
  @override
  bool get canAutoSubmitTranscript => !_usingFallback;
  int _generation = 0;

  @override
  SpeechProviderId get providerId => _transcription.providerId;

  @override
  Future<SpeechProviderStatus> providerStatus() =>
      _transcription.providerStatus();

  @override
  Future<bool> supportsLanguage(String languageCode) async =>
      (await providerStatus()).isAvailable
      ? const {'hi', 'en', 'hi-IN', 'en-IN'}.contains(languageCode)
      : _fallback.supportsLanguage(languageCode);

  @override
  Future<MicrophonePermissionStatus> checkPermission() async {
    if (isWeb) {
      return _checkBrowserPermission();
    }
    final nativeStatus = await _checkNativePermission();
    if (nativeStatus != null) return nativeStatus;
    try {
      return (await (_recorder ??= AudioRecorder()).hasPermission(
            request: false,
          ))
          ? MicrophonePermissionStatus.granted
          : MicrophonePermissionStatus.denied;
    } catch (error, stackTrace) {
      return classifyMicrophoneException(
        error,
        stackTrace,
        source: 'RecordedSpeechService.checkPermission',
        isWeb: false,
      );
    }
  }

  @override
  Future<MicrophonePermissionStatus> requestPermission() async {
    if (isWeb) {
      return _requestBrowserPermission();
    }
    final nativeStatus = await _requestNativePermission();
    if (nativeStatus != null &&
        nativeStatus != MicrophonePermissionStatus.granted) {
      return nativeStatus;
    }
    try {
      final granted = await (_recorder ??= AudioRecorder()).hasPermission();
      if (granted) return MicrophonePermissionStatus.granted;
      return nativeStatus ?? MicrophonePermissionStatus.denied;
    } catch (error, stackTrace) {
      return classifyMicrophoneException(
        error,
        stackTrace,
        source: 'RecordedSpeechService.requestPermission',
        isWeb: false,
      );
    }
  }

  @override
  Future<void> startListening({
    required String languageCode,
    required void Function(String transcript) onTranscript,
    required void Function(bool listening) onListeningChanged,
    required void Function(String? reason) onError,
  }) async {
    final generation = ++_generation;
    await _ready;
    if (generation != _generation) return;
    if (_usingFallback) {
      await _fallback.cancel();
      if (generation != _generation) return;
      _usingFallback = false;
    }
    final available = (await providerStatus()).isAvailable;
    if (generation != _generation) return;
    if (!available) {
      _usingFallback = true;
      await _fallback.startListening(
        languageCode: languageCode,
        onTranscript: (text) {
          if (generation == _generation) onTranscript(text);
        },
        onListeningChanged: (listening) {
          if (generation == _generation) onListeningChanged(listening);
        },
        onError: (error) {
          if (generation == _generation) onError(error);
        },
      );
      if (generation != _generation) await _fallback.cancel();
      return;
    }
    var permission = await checkPermission();
    if (permission != MicrophonePermissionStatus.granted) {
      permission = await requestPermission();
    }
    if (generation != _generation) return;
    if (permission != MicrophonePermissionStatus.granted) {
      onError(micErrorCodeForStatus(permission) ?? 'permission_denied');
      return;
    }
    final recorder = _recorder ??= AudioRecorder();
    final Stream<Uint8List> stream;
    try {
      stream = await recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
        ),
      );
    } catch (error, stackTrace) {
      final classified = classifyMicrophoneException(
        error,
        stackTrace,
        source: 'RecordedSpeechService.startStream',
        isWeb: isWeb,
        isSecureContext: isBrowserSecureContext,
      );
      if (generation == _generation) {
        onError(
          classified == MicrophonePermissionStatus.unknown
              ? 'recording_failed'
              : micErrorCodeForStatus(classified),
        );
      }
      return;
    }
    if (generation != _generation) {
      await recorder.cancel();
      return;
    }
    _callbacks = _RecordingCallbacks(
      languageCode,
      onTranscript,
      onListeningChanged,
      onError,
    );
    final samples = _samples = BytesBuilder(copy: false);
    _subscription = stream.listen(
      (chunk) {
        final remaining = _maxBytes - samples.length;
        if (remaining <= 0) return;
        samples.add(
          chunk.length <= remaining
              ? chunk
              : Uint8List.sublistView(chunk, 0, remaining),
        );
        if (samples.length == _maxBytes) unawaited(stopListening());
      },
      onError: (Object _) {
        if (_generation == generation) {
          onError('recording_failed');
          unawaited(cancel());
        }
      },
    );
    _deadline = Timer(
      const Duration(seconds: 25),
      () => unawaited(stopListening()),
    );
    onListeningChanged(true);
  }

  @override
  Future<void> stopListening() async {
    if (_usingFallback) {
      await _fallback.stopListening();
      return;
    }
    final callbacks = _callbacks;
    final samples = _samples;
    if (callbacks == null || samples == null) return;
    _callbacks = null;
    _samples = null;
    final generation = _generation;
    _deadline?.cancel();
    try {
      _closing = _stopCapture();
      await _closing;
      final bytes = samples.takeBytes();
      if (generation != _generation) return;
      final result = await _transcription.transcribeAudio(
        audioBytes: pcm16Wav(bytes),
        mimeType: 'audio/wav',
        languageCode: callbacks.languageCode,
      );
      if (generation == _generation) callbacks.onTranscript(result.transcript);
    } on DailyVoiceQuotaExceeded {
      if (generation == _generation) {
        callbacks.onError(DailyVoiceQuotaExceeded.code);
      }
    } catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint(
          '[RecordedSpeechService.transcribe] ${error.runtimeType}: $error\n$stackTrace',
        );
      }
      if (generation == _generation) callbacks.onError('transcription_failed');
    } finally {
      if (generation == _generation) callbacks.onListeningChanged(false);
    }
  }

  Future<void> _stopCapture() async {
    final subscription = _subscription;
    _subscription = null;
    try {
      await _recorder?.stop();
    } finally {
      await subscription?.cancel();
      _closing = null;
    }
  }

  @override
  Future<void> cancel() async {
    ++_generation;
    _deadline?.cancel();
    _callbacks = null;
    _samples = null;
    if (_usingFallback) {
      _usingFallback = false;
      await _fallback.cancel();
    }
    final recorder = _recorder;
    _recorder = null;
    final subscription = _subscription;
    _subscription = null;
    await subscription?.cancel();
    try {
      await _ready;
      await recorder?.cancel();
    } finally {
      await recorder?.dispose();
    }
  }
}

class _RecordingCallbacks {
  const _RecordingCallbacks(
    this.languageCode,
    this.onTranscript,
    this.onListeningChanged,
    this.onError,
  );
  final String languageCode;
  final void Function(String) onTranscript;
  final void Function(bool) onListeningChanged;
  final void Function(String?) onError;
}

Uint8List pcm16Wav(Uint8List samples) {
  final size = samples.length & ~1;
  if (size == 0 || size > 800000) throw ArgumentError('Invalid PCM length');
  final bytes = Uint8List(size + 44);
  final header = ByteData.sublistView(bytes);
  bytes.setRange(0, 4, 'RIFF'.codeUnits);
  header.setUint32(4, size + 36, Endian.little);
  bytes.setRange(8, 16, 'WAVEfmt '.codeUnits);
  header.setUint32(16, 16, Endian.little);
  header.setUint16(20, 1, Endian.little);
  header.setUint16(22, 1, Endian.little);
  header.setUint32(24, 16000, Endian.little);
  header.setUint32(28, 32000, Endian.little);
  header.setUint16(32, 2, Endian.little);
  header.setUint16(34, 16, Endian.little);
  bytes.setRange(36, 40, 'data'.codeUnits);
  header.setUint32(40, size, Endian.little);
  bytes.setRange(44, bytes.length, samples);
  return bytes;
}
