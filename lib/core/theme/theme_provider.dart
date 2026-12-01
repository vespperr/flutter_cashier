import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/more/data/settings_repository.dart';
import '../database/database_provider.dart';
import '../database/seed_data.dart';

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    ref.listen<AsyncValue<void>>(databaseSeedProvider, (_, next) {
      if (next.hasValue) {
        _syncFromDatabase();
      }
    });
    _syncFromDatabase();
    return ThemeMode.light;
  }

  Future<void> _syncFromDatabase() async {
    final saved = await ref
        .read(settingsRepositoryProvider)
        .getSetting(SettingKeys.themeMode);
    if (saved == 'dark' && state != ThemeMode.dark) {
      state = ThemeMode.dark;
    } else if (saved == 'light' && state != ThemeMode.light) {
      state = ThemeMode.light;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    final value = mode == ThemeMode.dark ? 'dark' : 'light';
    await ref
        .read(settingsRepositoryProvider)
        .setSetting(SettingKeys.themeMode, value);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);
