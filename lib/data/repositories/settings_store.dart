import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

@immutable
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.notificationsEnabled = true,
    this.hapticsEnabled = true,
    this.firstDayOfWeek = DateTime.monday,
  });

  final ThemeMode themeMode;
  final bool notificationsEnabled;
  final bool hapticsEnabled;

  /// `DateTime.monday` (1) or `DateTime.sunday` (7).
  final int firstDayOfWeek;

  AppSettings copyWith({
    ThemeMode? themeMode,
    bool? notificationsEnabled,
    bool? hapticsEnabled,
    int? firstDayOfWeek,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      notificationsEnabled:
          notificationsEnabled ?? this.notificationsEnabled,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      firstDayOfWeek: firstDayOfWeek ?? this.firstDayOfWeek,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is AppSettings &&
        other.themeMode == themeMode &&
        other.notificationsEnabled == notificationsEnabled &&
        other.hapticsEnabled == hapticsEnabled &&
        other.firstDayOfWeek == firstDayOfWeek;
  }

  @override
  int get hashCode => Object.hash(
        themeMode,
        notificationsEnabled,
        hapticsEnabled,
        firstDayOfWeek,
      );
}

class SettingsStore {
  SettingsStore(this._prefs);

  final SharedPreferences _prefs;

  static const _themeKey = 'settings.theme_mode';
  static const _notificationsKey = 'settings.notifications_enabled';
  static const _hapticsKey = 'settings.haptics_enabled';
  static const _firstDayKey = 'settings.first_day_of_week';

  AppSettings read() {
    final themeName = _prefs.getString(_themeKey);
    final themeMode = ThemeMode.values.firstWhere(
      (mode) => mode.name == themeName,
      orElse: () => ThemeMode.system,
    );
    final firstDay = _prefs.getInt(_firstDayKey);
    return AppSettings(
      themeMode: themeMode,
      notificationsEnabled: _prefs.getBool(_notificationsKey) ?? true,
      hapticsEnabled: _prefs.getBool(_hapticsKey) ?? true,
      firstDayOfWeek:
          (firstDay == DateTime.monday || firstDay == DateTime.sunday)
              ? firstDay!
              : DateTime.monday,
    );
  }

  Future<void> writeThemeMode(ThemeMode mode) =>
      _prefs.setString(_themeKey, mode.name);

  Future<void> writeNotificationsEnabled(bool value) =>
      _prefs.setBool(_notificationsKey, value);

  Future<void> writeHapticsEnabled(bool value) =>
      _prefs.setBool(_hapticsKey, value);

  Future<void> writeFirstDayOfWeek(int value) =>
      _prefs.setInt(_firstDayKey, value);

  Future<void> reset() async {
    await _prefs.remove(_themeKey);
    await _prefs.remove(_notificationsKey);
    await _prefs.remove(_hapticsKey);
    await _prefs.remove(_firstDayKey);
  }
}
