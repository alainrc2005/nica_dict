import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Réplica de UserPreferencesRepository.kt (DataStore → shared_preferences).
class UserPreferencesRepository {
  static const String _kActiveDictFile = 'active_dict_file';
  static const String _kActiveDictVersion = 'active_dict_version';
  static const String _kWifiOnly = 'wifi_only';
  static const String _kEnAccent = 'english_accent';
  static const String _kEsLocale = 'spanish_locale_tag';
  static const String _kTtsRate = 'tts_rate';
  static const String _kThemeMode = 'theme_mode';

  SharedPreferences? _prefs;
  final ValueNotifier<UserPrefs> notifier = ValueNotifier<UserPrefs>(UserPrefs());

  UserPrefs get value => notifier.value;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    notifier.value = _read();
  }

  UserPrefs _read() {
    final p = _prefs;
    if (p == null) return UserPrefs();
    return UserPrefs(
      activeDictFile: p.getString(_kActiveDictFile) ?? DictionaryPackage.core.fileName,
      activeDictVersion: p.getInt(_kActiveDictVersion) ?? 0,
      wifiOnly: p.getBool(_kWifiOnly) ?? true,
      englishAccent: p.getString(_kEnAccent) ?? 'US',
      spanishLocaleTag: p.getString(_kEsLocale) ?? 'es-NI',
      ttsRate: p.getDouble(_kTtsRate) ?? 1.0,
      themeMode: AppThemeMode.values.firstWhere(
        (m) => m.name == (p.getString(_kThemeMode) ?? AppThemeMode.system.name),
        orElse: () => AppThemeMode.system,
      ),
    );
  }

  Future<void> setActiveDictionary(String fileName, int version) async {
    await _prefs?.setString(_kActiveDictFile, fileName);
    await _prefs?.setInt(_kActiveDictVersion, version);
    notifier.value = _read();
  }

  Future<void> setWifiOnly(bool enabled) async {
    await _prefs?.setBool(_kWifiOnly, enabled);
    notifier.value = _read();
  }

  Future<void> setEnglishAccent(String accent) async {
    await _prefs?.setString(_kEnAccent, accent);
    notifier.value = _read();
  }

  Future<void> setSpanishLocaleTag(String tag) async {
    await _prefs?.setString(_kEsLocale, tag);
    notifier.value = _read();
  }

  Future<void> setTtsRate(double rate) async {
    await _prefs?.setDouble(_kTtsRate, rate);
    notifier.value = _read();
  }

  Future<void> setThemeMode(AppThemeMode mode) async {
    await _prefs?.setString(_kThemeMode, mode.name);
    notifier.value = _read();
  }
}
