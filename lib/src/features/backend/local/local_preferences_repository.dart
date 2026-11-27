import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/contracts/contracts.dart';
import '../../../core/repositories/repositories.dart';

/// SharedPreferences-backed implementation of [PreferencesRepository].
class LocalPreferencesRepository implements PreferencesRepository {
  LocalPreferencesRepository(this._prefs);

  final SharedPreferences _prefs;

  static const _hindiKey = 'hindi';
  static const _modeKey = 'mode';
  static const _savedKey = 'saved';

  @override
  bool get isHindi => _prefs.getBool(_hindiKey) ?? false;

  @override
  Future<void> setHindi(bool value) async {
    await _prefs.setBool(_hindiKey, value);
  }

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
}
