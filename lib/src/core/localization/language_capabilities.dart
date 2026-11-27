import 'dart:ui';

import 'package:intl/intl.dart';

/// Implementation status for each language capability across the app.
enum CapabilitySupport { implemented, mocked, planned, unavailable }

/// Language capability matrix separating UI, STT, AI responses, and TTS.
class LanguageOption {
  const LanguageOption({
    required this.code,
    required this.nativeName,
    required this.englishName,
    required this.interfaceSupport,
    required this.speechToTextSupport,
    required this.aiResponseSupport,
    required this.textToSpeechSupport,
    this.isSelectableInUi = false,
  });

  final String code;
  final String nativeName;
  final String englishName;
  final CapabilitySupport interfaceSupport;
  final CapabilitySupport speechToTextSupport;
  final CapabilitySupport aiResponseSupport;
  final CapabilitySupport textToSpeechSupport;
  final bool isSelectableInUi;

  Locale get locale => Locale(code);
}

/// Centralized registry of supported and planned Indian languages.
class LanguageCapabilities {
  static const Locale fallbackLocale = Locale('en');

  static const List<LanguageOption> all = [
    LanguageOption(
      code: 'en',
      nativeName: 'English',
      englishName: 'English',
      interfaceSupport: CapabilitySupport.implemented,
      speechToTextSupport: CapabilitySupport.implemented,
      aiResponseSupport: CapabilitySupport.mocked,
      textToSpeechSupport: CapabilitySupport.unavailable,
      isSelectableInUi: true,
    ),
    LanguageOption(
      code: 'hi',
      nativeName: 'हिन्दी',
      englishName: 'Hindi',
      interfaceSupport: CapabilitySupport.implemented,
      speechToTextSupport: CapabilitySupport.implemented,
      aiResponseSupport: CapabilitySupport.mocked,
      textToSpeechSupport: CapabilitySupport.unavailable,
      isSelectableInUi: true,
    ),
    LanguageOption(
      code: 'mr',
      nativeName: 'मराठी',
      englishName: 'Marathi',
      interfaceSupport: CapabilitySupport.planned,
      speechToTextSupport: CapabilitySupport.planned,
      aiResponseSupport: CapabilitySupport.planned,
      textToSpeechSupport: CapabilitySupport.planned,
    ),
    LanguageOption(
      code: 'kn',
      nativeName: 'ಕನ್ನಡ',
      englishName: 'Kannada',
      interfaceSupport: CapabilitySupport.planned,
      speechToTextSupport: CapabilitySupport.planned,
      aiResponseSupport: CapabilitySupport.planned,
      textToSpeechSupport: CapabilitySupport.planned,
    ),
    LanguageOption(
      code: 'ta',
      nativeName: 'தமிழ்',
      englishName: 'Tamil',
      interfaceSupport: CapabilitySupport.planned,
      speechToTextSupport: CapabilitySupport.planned,
      aiResponseSupport: CapabilitySupport.planned,
      textToSpeechSupport: CapabilitySupport.planned,
    ),
    LanguageOption(
      code: 'te',
      nativeName: 'తెలుగు',
      englishName: 'Telugu',
      interfaceSupport: CapabilitySupport.planned,
      speechToTextSupport: CapabilitySupport.planned,
      aiResponseSupport: CapabilitySupport.planned,
      textToSpeechSupport: CapabilitySupport.planned,
    ),
    LanguageOption(
      code: 'bn',
      nativeName: 'বাংলা',
      englishName: 'Bengali',
      interfaceSupport: CapabilitySupport.planned,
      speechToTextSupport: CapabilitySupport.planned,
      aiResponseSupport: CapabilitySupport.planned,
      textToSpeechSupport: CapabilitySupport.planned,
    ),
    LanguageOption(
      code: 'gu',
      nativeName: 'ગુજરાતી',
      englishName: 'Gujarati',
      interfaceSupport: CapabilitySupport.planned,
      speechToTextSupport: CapabilitySupport.planned,
      aiResponseSupport: CapabilitySupport.planned,
      textToSpeechSupport: CapabilitySupport.planned,
    ),
    LanguageOption(
      code: 'ml',
      nativeName: 'മലയാളം',
      englishName: 'Malayalam',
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
}

/// Locale-aware Indian Rupee formatter (always displays `₹` with Indian grouping).
String rupees(int amount, {String languageCode = 'en'}) {
  final localeName = languageCode == 'hi' ? 'hi_IN' : 'en_IN';
  final formatter = NumberFormat('#,##,##0', localeName);
  return '₹${formatter.format(amount)}';
}

/// Returns English or Hindi string from localized data fields.
String localize(bool hindi, String en, String hi) => hindi ? hi : en;
