import 'package:shared_preferences/shared_preferences.dart';

/// Tiny typed wrapper over SharedPreferences. Mirrors the original
/// `preferences_service.dart` keys for onboarding + locale.
class PreferencesService {
  PreferencesService(this._prefs);

  final SharedPreferences _prefs;

  static const _kLanguage = 'language_code';
  static const _kLanguageChosen = 'language_chosen';
  static const _kOnboardingDone = 'onboarding_done';

  String get languageCode => _prefs.getString(_kLanguage) ?? 'id';
  bool get languageChosen => _prefs.getBool(_kLanguageChosen) ?? false;
  bool get onboardingDone => _prefs.getBool(_kOnboardingDone) ?? false;

  Future<void> setLanguage(String code) => _prefs.setString(_kLanguage, code);
  Future<void> setLanguageChosen() => _prefs.setBool(_kLanguageChosen, true);
  Future<void> setOnboardingDone() => _prefs.setBool(_kOnboardingDone, true);

  List<String> stringList(String key) => _prefs.getStringList(key) ?? [];
  Future<void> setStringList(String key, List<String> value) =>
      _prefs.setStringList(key, value);

  static const _kExports = 'export_count';
  int get exportCount => _prefs.getInt(_kExports) ?? 0;
  Future<void> bumpExportCount() => _prefs.setInt(_kExports, exportCount + 1);

  /// Event ids whose promo sheet was already shown/dismissed.
  List<String> get seenPromos => _prefs.getStringList('seen_promos') ?? [];
  Future<void> markPromoSeen(String id) =>
      _prefs.setStringList('seen_promos', [...seenPromos, id]);

  static const _kExportFormat = 'export_format';
  static const _kExportSize = 'export_size';

  /// 'jpg', 'png' or 'webp'. Original default is JPG.
  String get exportFormat => _prefs.getString(_kExportFormat) ?? 'jpg';
  Future<void> setExportFormat(String v) => _prefs.setString(_kExportFormat, v);

  /// 'medsos', 'full', 'strip', 'photo', 'story' or 'light'. Original default
  /// is Medsos.
  String get exportSize => _prefs.getString(_kExportSize) ?? 'medsos';
  Future<void> setExportSize(String v) => _prefs.setString(_kExportSize, v);

  static const _kUpdateSkippedTag = 'update_skipped_tag';

  /// Tag rilis yang user pilih "Lewati versi ini"; '' = tidak ada.
  String get updateSkippedTag => _prefs.getString(_kUpdateSkippedTag) ?? '';
  Future<void> setUpdateSkippedTag(String tag) =>
      _prefs.setString(_kUpdateSkippedTag, tag);

  static const _kThemeMode = 'theme_mode';

  /// 'system', 'light' or 'dark'. Keep dark as the default.
  String get themeMode => _prefs.getString(_kThemeMode) ?? 'dark';
  Future<void> setThemeMode(String v) => _prefs.setString(_kThemeMode, v);

  static const _kSpecialDate = 'special_anniversary';
  static const _kSpecialPin = 'special_pin';
  static const _kSpecialMessage = 'special_message';
  static const _kSpecialUnlocked = 'special_unlocked';

  /// 'yyyy-MM-dd'; '' = belum diatur.
  String get specialAnniversary => _prefs.getString(_kSpecialDate) ?? '';
  Future<void> setSpecialAnniversary(String iso) =>
      _prefs.setString(_kSpecialDate, iso);

  /// '' atau 4 digit.
  String get specialPin => _prefs.getString(_kSpecialPin) ?? '';
  Future<void> setSpecialPin(String pin) => _prefs.setString(_kSpecialPin, pin);

  String get specialMessage => _prefs.getString(_kSpecialMessage) ?? '';
  Future<void> setSpecialMessage(String m) =>
      _prefs.setString(_kSpecialMessage, m);

  bool get specialUnlocked => _prefs.getBool(_kSpecialUnlocked) ?? false;
  Future<void> setSpecialUnlocked(bool v) =>
      _prefs.setBool(_kSpecialUnlocked, v);
}
