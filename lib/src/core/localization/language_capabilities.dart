import 'dart:ui';

import 'package:intl/intl.dart';

/// Implementation status for each language capability across the app.
enum CapabilitySupport { implemented, mocked, beta, planned, unavailable }

/// Writing script family for typography and line-height handling.
enum ScriptFamily {
  latin,
  devanagari,
  gujarati,
  kannada,
  tamil,
  telugu,
  bengali,
  malayalam,
}

/// Language capability matrix separating UI, STT, AI responses, and TTS.
class LanguageOption {
  const LanguageOption({
    required this.code,
    required this.bcp47Tag,
    required this.nativeName,
    required this.englishName,
    required this.scriptFamily,
    required this.interfaceSupport,
    required this.speechToTextSupport,
    required this.aiResponseSupport,
    required this.textToSpeechSupport,
    this.isSelectableInUi = false,
    this.isFeatureFlagged = false,
    this.isBeta = false,
  });

  final String code;
  final String bcp47Tag;
  final String nativeName;
  final String englishName;
  final ScriptFamily scriptFamily;
  final CapabilitySupport interfaceSupport;
  final CapabilitySupport speechToTextSupport;
  final CapabilitySupport aiResponseSupport;
  final CapabilitySupport textToSpeechSupport;
  final bool isSelectableInUi;
  final bool isFeatureFlagged;
  final bool isBeta;

  Locale get locale => Locale(code);
}

/// Centralized registry of supported and planned Indian languages.
class LanguageCapabilities {
  static const Locale fallbackLocale = Locale('en');

  static const List<LanguageOption> all = [
    LanguageOption(
      code: 'en',
      bcp47Tag: 'en-IN',
      nativeName: 'English',
      englishName: 'English',
      scriptFamily: ScriptFamily.latin,
      interfaceSupport: CapabilitySupport.implemented,
      speechToTextSupport: CapabilitySupport.implemented,
      aiResponseSupport: CapabilitySupport.mocked,
      textToSpeechSupport: CapabilitySupport.unavailable,
      isSelectableInUi: true,
    ),
    LanguageOption(
      code: 'hi',
      bcp47Tag: 'hi-IN',
      nativeName: 'हिन्दी',
      englishName: 'Hindi',
      scriptFamily: ScriptFamily.devanagari,
      interfaceSupport: CapabilitySupport.implemented,
      speechToTextSupport: CapabilitySupport.implemented,
      aiResponseSupport: CapabilitySupport.mocked,
      textToSpeechSupport: CapabilitySupport.unavailable,
      isSelectableInUi: true,
    ),
    LanguageOption(
      code: 'mr',
      bcp47Tag: 'mr-IN',
      nativeName: 'मराठी',
      englishName: 'Marathi',
      scriptFamily: ScriptFamily.devanagari,
      interfaceSupport: CapabilitySupport.beta,
      speechToTextSupport: CapabilitySupport.planned,
      aiResponseSupport: CapabilitySupport.planned,
      textToSpeechSupport: CapabilitySupport.unavailable,
      isSelectableInUi: true,
      isFeatureFlagged: true,
      isBeta: true,
    ),
    LanguageOption(
      code: 'kn',
      bcp47Tag: 'kn-IN',
      nativeName: 'ಕನ್ನಡ',
      englishName: 'Kannada',
      scriptFamily: ScriptFamily.kannada,
      interfaceSupport: CapabilitySupport.planned,
      speechToTextSupport: CapabilitySupport.planned,
      aiResponseSupport: CapabilitySupport.planned,
      textToSpeechSupport: CapabilitySupport.planned,
    ),
    LanguageOption(
      code: 'ta',
      bcp47Tag: 'ta-IN',
      nativeName: 'தமிழ்',
      englishName: 'Tamil',
      scriptFamily: ScriptFamily.tamil,
      interfaceSupport: CapabilitySupport.planned,
      speechToTextSupport: CapabilitySupport.planned,
      aiResponseSupport: CapabilitySupport.planned,
      textToSpeechSupport: CapabilitySupport.planned,
    ),
    LanguageOption(
      code: 'te',
      bcp47Tag: 'te-IN',
      nativeName: 'తెలుగు',
      englishName: 'Telugu',
      scriptFamily: ScriptFamily.telugu,
      interfaceSupport: CapabilitySupport.planned,
      speechToTextSupport: CapabilitySupport.planned,
      aiResponseSupport: CapabilitySupport.planned,
      textToSpeechSupport: CapabilitySupport.planned,
    ),
    LanguageOption(
      code: 'bn',
      bcp47Tag: 'bn-IN',
      nativeName: 'বাংলা',
      englishName: 'Bengali',
      scriptFamily: ScriptFamily.bengali,
      interfaceSupport: CapabilitySupport.planned,
      speechToTextSupport: CapabilitySupport.planned,
      aiResponseSupport: CapabilitySupport.planned,
      textToSpeechSupport: CapabilitySupport.planned,
    ),
    LanguageOption(
      code: 'gu',
      bcp47Tag: 'gu-IN',
      nativeName: 'ગુજરાતી',
      englishName: 'Gujarati',
      scriptFamily: ScriptFamily.gujarati,
      interfaceSupport: CapabilitySupport.planned,
      speechToTextSupport: CapabilitySupport.planned,
      aiResponseSupport: CapabilitySupport.planned,
      textToSpeechSupport: CapabilitySupport.planned,
    ),
    LanguageOption(
      code: 'ml',
      bcp47Tag: 'ml-IN',
      nativeName: 'മലയാളം',
      englishName: 'Malayalam',
      scriptFamily: ScriptFamily.malayalam,
      interfaceSupport: CapabilitySupport.planned,
      speechToTextSupport: CapabilitySupport.planned,
      aiResponseSupport: CapabilitySupport.planned,
      textToSpeechSupport: CapabilitySupport.planned,
    ),
  ];

  static List<LanguageOption> get uiSelectable =>
      all.where((option) => option.isSelectableInUi).toList(growable: false);

  static List<Locale> get supportedUiLocales =>
      uiSelectable.map((option) => option.locale).toList(growable: false);

  /// Resolves [languageCode] to a supported UI locale, falling back to [fallbackLocale].
  static Locale resolveSupportedLocale(String? languageCode) {
    if (languageCode == null || languageCode.trim().isEmpty) {
      return fallbackLocale;
    }
    final primary = languageCode
        .trim()
        .toLowerCase()
        .split(RegExp(r'[-_]'))
        .first;
    for (final option in uiSelectable) {
      if (option.code == primary) return option.locale;
    }
    return fallbackLocale;
  }

  /// Returns the capability metadata for [languageCode], or English fallback.
  static LanguageOption optionFor(String? languageCode) {
    final resolved = resolveSupportedLocale(languageCode).languageCode;
    return all.firstWhere(
      (option) => option.code == resolved,
      orElse: () => all.first,
    );
  }

  /// Returns registry entry by exact code (including planned/Beta languages).
  static LanguageOption? registryEntry(String? languageCode) {
    if (languageCode == null || languageCode.trim().isEmpty) return null;
    final primary = languageCode
        .trim()
        .toLowerCase()
        .split(RegExp(r'[-_]'))
        .first;
    for (final option in all) {
      if (option.code == primary) return option;
    }
    return null;
  }

  static LanguageOption? _capabilityTarget(String? languageCode) {
    if (languageCode == null || languageCode.trim().isEmpty) {
      return optionFor(null);
    }
    return registryEntry(languageCode);
  }

  /// Whether voice microphone capture (STT) is supported for [languageCode].
  static bool supportsVoiceCapture(String? languageCode) =>
      _capabilityTarget(languageCode)?.speechToTextSupport ==
      CapabilitySupport.implemented;

  /// Whether AI intent interpretation is wired (implemented or mocked) for [languageCode].
  static bool supportsAiAssistant(String? languageCode) {
    final support = _capabilityTarget(languageCode)?.aiResponseSupport;
    return support == CapabilitySupport.implemented ||
        support == CapabilitySupport.mocked;
  }

  /// Whether spoken TTS replies are enabled for [languageCode].
  static bool supportsTextToSpeech(String? languageCode) =>
      _capabilityTarget(languageCode)?.textToSpeechSupport ==
      CapabilitySupport.implemented;
}

/// Locale-aware Indian Rupee formatter (always displays `₹` with Indian grouping).
String rupees(int amount, {String languageCode = 'en'}) {
  final localeName = switch (languageCode) {
    'hi' => 'hi_IN',
    'mr' => 'en_IN',
    _ => 'en_IN',
  };
  final formatter = NumberFormat('#,##,##0', localeName);
  return '₹${formatter.format(amount)}';
}

/// Returns English or Hindi string from localized data fields.
String localize(bool hindi, String en, String hi) => hindi ? hi : en;
