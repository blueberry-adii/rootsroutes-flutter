import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persistent user-controlled app settings. Kept small on purpose — anything
/// backend-owned belongs in [TouristPreferences].
class Settings {
  final ThemeMode themeMode;
  final bool forceMocks;
  final bool tripSharingOn;

  const Settings({
    this.themeMode = ThemeMode.light,
    this.forceMocks = false,
    this.tripSharingOn = true,
  });

  Settings copyWith({
    ThemeMode? themeMode,
    bool? forceMocks,
    bool? tripSharingOn,
  }) =>
      Settings(
        themeMode: themeMode ?? this.themeMode,
        forceMocks: forceMocks ?? this.forceMocks,
        tripSharingOn: tripSharingOn ?? this.tripSharingOn,
      );
}

class SettingsController extends StateNotifier<Settings> {
  static const _kTheme = 'rr.settings.theme';
  static const _kForceMocks = 'rr.settings.force_mocks';
  static const _kTripSharing = 'rr.settings.trip_sharing';

  SettingsController() : super(const Settings()) {
    _hydrate();
  }

  Future<void> _hydrate() async {
    final prefs = await SharedPreferences.getInstance();
    final theme = prefs.getString(_kTheme);
    state = Settings(
      themeMode: switch (theme) {
        'dark' => ThemeMode.dark,
        'system' => ThemeMode.system,
        _ => ThemeMode.light,
      },
      forceMocks: prefs.getBool(_kForceMocks) ?? false,
      tripSharingOn: prefs.getBool(_kTripSharing) ?? true,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTheme, mode.name);
  }

  Future<void> setForceMocks(bool v) async {
    state = state.copyWith(forceMocks: v);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kForceMocks, v);
  }

  Future<void> setTripSharing(bool v) async {
    state = state.copyWith(tripSharingOn: v);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kTripSharing, v);
  }
}

final settingsProvider =
    StateNotifierProvider<SettingsController, Settings>((ref) {
  return SettingsController();
});
