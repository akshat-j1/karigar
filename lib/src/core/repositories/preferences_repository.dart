import '../contracts/contracts.dart';

/// Boundary for device-local session preferences (language, mode, saved IDs).
abstract class PreferencesRepository {
  String get languageCode;
  Future<void> setLanguageCode(String code);

  bool get isHindi;
  Future<void> setHindi(bool value);

  Experience? get selectedExperience;
  Future<void> setSelectedExperience(Experience experience);

  List<String> get savedProductIds;
  Future<void> setSavedProductIds(List<String> ids);

  bool get saathiTourCompleted;
  Future<void> setSaathiTourCompleted(bool completed);

  bool isTipSeen(String tipId);
  Future<void> markTipSeen(String tipId);

  bool? get hideTipsPreference;
  Future<void> setHideTips(bool hidden);

  bool get speakRepliesPreference;
  Future<void> setSpeakReplies(bool enabled);
}
