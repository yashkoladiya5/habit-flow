import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/data/repositories/settings_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('settings default to a calm, local-first configuration', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final settings = SettingsStore(prefs).read();
    expect(settings.themeMode, ThemeMode.system);
    expect(settings.notificationsEnabled, isTrue);
    expect(settings.hapticsEnabled, isTrue);
    expect(settings.firstDayOfWeek, DateTime.monday);
  });

  test('settings persist and reload', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = SettingsStore(prefs);

    await store.writeThemeMode(ThemeMode.dark);
    await store.writeNotificationsEnabled(false);
    await store.writeHapticsEnabled(false);
    await store.writeFirstDayOfWeek(DateTime.sunday);

    final reloaded = SettingsStore(prefs).read();
    expect(reloaded.themeMode, ThemeMode.dark);
    expect(reloaded.notificationsEnabled, isFalse);
    expect(reloaded.hapticsEnabled, isFalse);
    expect(reloaded.firstDayOfWeek, DateTime.sunday);
  });

  test('reset restores defaults', () async {
    SharedPreferences.setMockInitialValues({
      'settings.theme_mode': 'dark',
      'settings.notifications_enabled': false,
      'settings.haptics_enabled': false,
      'settings.first_day_of_week': 7,
    });
    final prefs = await SharedPreferences.getInstance();
    final store = SettingsStore(prefs);
    await store.reset();
    final settings = store.read();
    expect(settings.themeMode, ThemeMode.system);
    expect(settings.notificationsEnabled, isTrue);
    expect(settings.hapticsEnabled, isTrue);
    expect(settings.firstDayOfWeek, DateTime.monday);
  });

  test('invalid stored values fall back safely', () async {
    SharedPreferences.setMockInitialValues({
      'settings.theme_mode': 'neon',
      'settings.first_day_of_week': 4,
    });
    final prefs = await SharedPreferences.getInstance();
    final settings = SettingsStore(prefs).read();
    expect(settings.themeMode, ThemeMode.system);
    expect(settings.firstDayOfWeek, DateTime.monday);
  });
}
