import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/more/data/settings_repository.dart';
import '../database/database_provider.dart';
import '../database/seed_data.dart';

class LocaleNotifier extends Notifier<Locale> {
  static const supportedLocales = [Locale('en'), Locale('ckb')];

  @override
  Locale build() {
    ref.listen<AsyncValue<void>>(databaseSeedProvider, (_, next) {
      if (next.hasValue) {
        _syncFromDatabase();
      }
    });
    _syncFromDatabase();
    return const Locale('en');
  }

  Future<void> _syncFromDatabase() async {
    final saved = await ref
        .read(settingsRepositoryProvider)
        .getSetting(SettingKeys.locale);
    if (saved == 'ckb' && state.languageCode != 'ckb') {
      state = const Locale('ckb');
    } else if (saved == 'en' && state.languageCode != 'en') {
      state = const Locale('en');
    }
  }

  Future<void> setLocale(Locale locale) async {
    final code = locale.languageCode == 'ckb' ? 'ckb' : 'en';
    state = Locale(code);
    await ref
        .read(settingsRepositoryProvider)
        .setSetting(SettingKeys.locale, code);
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(
  LocaleNotifier.new,
);
