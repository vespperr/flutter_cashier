import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/database/database_provider.dart';
import 'core/database/seed_data.dart';
import 'core/l10n/ckb_localizations.dart';
import 'core/l10n/generated/app_localizations.dart';
import 'core/l10n/locale_provider.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'features/auth/presentation/session_provider.dart';
import 'features/more/data/settings_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: CashierApp()));
}

class CashierApp extends ConsumerStatefulWidget {
  const CashierApp({super.key});

  @override
  ConsumerState<CashierApp> createState() => _CashierAppState();
}

class _CashierAppState extends ConsumerState<CashierApp> {
  Timer? _idleTimer;

  @override
  void dispose() {
    _idleTimer?.cancel();
    super.dispose();
  }

  void _resetIdleTimer() {
    _idleTimer?.cancel();
    final settings = ref.read(allSettingsProvider).asData?.value;
    final mins =
        int.tryParse(settings?[SettingKeys.autoLockMinutes] ?? '') ?? 0;
    if (mins <= 0) return;
    _idleTimer = Timer(Duration(minutes: mins), () {
      if (mounted) {
        ref.read(posLockProvider.notifier).lock();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Trigger idempotent initial database seeding on startup.
    ref.watch(databaseSeedProvider);
    final locale = ref.watch(localeProvider);
    final themeMode = ref.watch(themeModeProvider);
    final router = ref.watch(appRouterProvider);

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _resetIdleTimer(),
      child: MaterialApp.router(
        onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
        debugShowCheckedModeBanner: false,
        locale: locale,
        supportedLocales: LocaleNotifier.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          CkbWidgetsLocalizations.delegate,
          CkbMaterialLocalizations.delegate,
          CkbCupertinoLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: themeMode,
        routerConfig: router,
      ),
    );
  }
}
