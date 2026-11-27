import 'package:material_ui/material_ui.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'market.dart';

enum SellerIntent { todayOrders, showOrders, unknown }

SellerIntent sellerIntent(String input) {
  final text = input.toLowerCase();
  if (!RegExp(r'order|ऑर्डर|आर्डर').hasMatch(text)) return SellerIntent.unknown;
  if (RegExp(r'today|aaj|आज|kitne|कितने|how many').hasMatch(text)) {
    return SellerIntent.todayOrders;
  }
  return SellerIntent.showOrders;
}

String buyerQuery(String input) {
  final text = input.trim().toLowerCase();
  if (RegExp(r'diya|diye|दीय|दिय').hasMatch(text)) return 'diyas';
  if (RegExp(r'pottery|ceramic|मिट्टी|सिरेमिक').hasMatch(text)) {
    return 'pottery';
  }
  if (RegExp(r'sari|saree|साड़ी').hasMatch(text)) return 'textiles';
  return text;
}

Future<String?> openVoice(
  BuildContext context,
  MarketStore store,
  String hint,
) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) => _VoiceSheet(store: store, hint: hint),
);

class _VoiceSheet extends StatefulWidget {
  const _VoiceSheet({required this.store, required this.hint});
  final MarketStore store;
  final String hint;

  @override
  State<_VoiceSheet> createState() => _VoiceSheetState();
}

final _speech = SpeechToText();
_VoiceSheetState? _activeSheet;

class _VoiceSheetState extends State<_VoiceSheet> {
  final controller = TextEditingController();
  bool busy = false;
  bool listening = false;
  String? error;

  String t(String en, String hi) => widget.store.t(en, hi);

  Future<void> useMicrophone() async {
    if (listening) {
      await _speech.stop();
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    _activeSheet = this;
    try {
      final ready = await _speech.initialize(
        options: [SpeechToText.androidNoBluetooth],
        onStatus: (status) => _activeSheet?.onSpeechStatus(status),
        onError: (reason) => _activeSheet?.showError(),
      );
      if (!mounted) return;
      if (!ready) {
        showError();
        return;
      }
      final locales = await _speech.locales();
      if (!mounted) return;
      final language = widget.store.hindi ? 'hi' : 'en';
      final matches = locales.where(
        (locale) => locale.localeId.split(RegExp(r'[-_]')).first == language,
      );
      final selected =
          matches
              .where((locale) => locale.localeId.toLowerCase().endsWith('in'))
              .firstOrNull ??
          matches.firstOrNull;
      if (selected == null) {
        showError();
        return;
      }
      await _speech.listen(
        listenOptions: SpeechListenOptions(
          localeId: selected.localeId,
          listenFor: const Duration(seconds: 20),
        ),
        onResult: (result) {
          if (!mounted) return;
          controller.text = result.recognizedWords;
        },
      );
    } catch (_) {
      showError();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void onSpeechStatus(String status) {
    if (mounted) setState(() => listening = status == 'listening');
  }

  void showError() {
    if (!mounted) return;
    setState(() {
      listening = false;
      error = t(
        'Speech is unavailable. Check your microphone permission and speech language, or type below.',
        'आवाज़ उपलब्ध नहीं है। माइक्रोफ़ोन की अनुमति और भाषा जाँचें या नीचे लिखें।',
      );
    });
  }

  void submit() {
    final text = controller.text.trim();
    if (text.isNotEmpty) Navigator.pop(context, text);
  }

  @override
  void dispose() {
    if (identical(_activeSheet, this)) {
      _activeSheet = null;
      _speech.cancel();
    }
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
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
              t('Speak or type', 'बोलें या लिखें'),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              t(
                'Your device speech service processes microphone input.',
                'आपके फ़ोन की वॉइस सेवा माइक्रोफ़ोन की आवाज़ को पहचानती है।',
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: busy ? null : useMicrophone,
              icon: Icon(
                listening ? Icons.stop_circle_outlined : Icons.mic_none,
              ),
              label: Text(
                listening
                    ? t('Stop listening', 'सुनना बंद करें')
                    : t('Use microphone', 'माइक्रोफ़ोन चालू करें'),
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
            FilledButton(
              onPressed: submit,
              child: Text(t('Continue', 'आगे बढ़ें')),
            ),
          ],
        ),
      ),
    ),
  );
}
