import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/contracts/contracts.dart';
import '../../../core/localization/language_capabilities.dart';
import '../../../core/repositories/repositories.dart';

/// SharedPreferences-backed implementation of [PreferencesRepository].
class LocalPreferencesRepository implements PreferencesRepository {
  LocalPreferencesRepository(this._prefs);

  final SharedPreferences _prefs;

  static const _languageCodeKey = 'language_code';
  static const _hindiKey = 'hindi';
  static const _modeKey = 'mode';
  static const _savedKey = 'saved';
  static const _tourKey = 'saathi_tour_completed';
  static const _hideTipsKey = 'hide_tips';
  static const _speakRepliesKey = 'speak_replies';
  static String _tipSeenKey(String tipId) => 'tip_seen_$tipId';

  @override
  String get languageCode {
    final stored = _prefs.getString(_languageCodeKey);
    if (stored != null && stored.trim().isNotEmpty) {
      return LanguageCapabilities.resolveSupportedLocale(stored).languageCode;
    }
    return (_prefs.getBool(_hindiKey) ?? false) ? 'hi' : 'en';
  }

  @override
  Future<void> setLanguageCode(String code) async {
    final normalized = LanguageCapabilities.resolveSupportedLocale(code)
        .languageCode;
    await _prefs.setString(_languageCodeKey, normalized);
    await _prefs.setBool(_hindiKey, normalized == 'hi');
  }

  @override
  bool get isHindi => languageCode == 'hi';

  @override
  Future<void> setHindi(bool value) => setLanguageCode(value ? 'hi' : 'en');

  @override
  Experience? get selectedExperience =>
      Experience.values.asNameMap()[_prefs.getString(_modeKey)];

  @override
  Future<void> setSelectedExperience(Experience experience) async {
    await _prefs.setString(_modeKey, experience.name);
  }

  @override
  List<String> get savedProductIds =>
      _prefs.getStringList(_savedKey) ?? const <String>[];

  @override
  Future<void> setSavedProductIds(List<String> ids) async {
    await _prefs.setStringList(_savedKey, ids);
  }

  @override
  bool get saathiTourCompleted => _prefs.getBool(_tourKey) ?? false;

  @override
  Future<void> setSaathiTourCompleted(bool completed) async {
    await _prefs.setBool(_tourKey, completed);
  }

  @override
  bool isTipSeen(String tipId) => _prefs.getBool(_tipSeenKey(tipId)) ?? false;

  @override
  Future<void> markTipSeen(String tipId) async {
    await _prefs.setBool(_tipSeenKey(tipId), true);
  }

  @override
  bool? get hideTipsPreference => _prefs.getBool(_hideTipsKey);

  @override
  Future<void> setHideTips(bool hidden) async {
    await _prefs.setBool(_hideTipsKey, hidden);
  }

  @override
  bool get speakRepliesPreference => _prefs.getBool(_speakRepliesKey) ?? true;

  @override
  Future<void> setSpeakReplies(bool enabled) async {
    await _prefs.setBool(_speakRepliesKey, enabled);
  }
}
