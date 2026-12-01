import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cashier/core/database/app_database.dart';
import 'package:flutter_cashier/core/database/database_provider.dart';
import 'package:flutter_cashier/core/database/seed_data.dart';
import 'package:flutter_cashier/features/more/data/settings_repository.dart';
import 'package:flutter_cashier/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _withTestDb(
  WidgetTester tester,
  Future<void> Function(AppDatabase db) body,
) async {
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  try {
    await body(db);
  } finally {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await db.close();
  }
}

Widget _buildApp(AppDatabase db) {
  return ProviderScope(
    overrides: [appDatabaseProvider.overrideWithValue(db)],
    child: const CashierApp(),
  );
}

void main() {
  testWidgets(
    'starts on SELL, supports English LTR & Sorani Kurdish RTL, Dark/Light theme, and Admin-only More menu',
    (tester) async {
      await _withTestDb(tester, (db) async {
        await tester.pumpWidget(_buildApp(db));
        await tester.pumpAndSettle();

        // Starts on SELL with live scan field and 4 destinations (Admin).
        expect(find.byKey(const Key('sell_scan_field')), findsOneWidget);
        expect(find.text('Ready to scan'), findsOneWidget);
        expect(find.text('SELL'), findsOneWidget);
        expect(find.text('PRODUCTS'), findsOneWidget);
        expect(find.text('REPORTS'), findsOneWidget);
        expect(find.text('More'), findsOneWidget);

        // Navigate to PRODUCTS and REPORTS via go_router shell.
        await tester.tap(find.text('PRODUCTS'));
        await tester.pumpAndSettle();
        expect(find.text('6 items'), findsOneWidget);
        expect(find.text('Cola 330ml'), findsOneWidget);

        await tester.tap(find.text('REPORTS'));
        await tester.pumpAndSettle();
        expect(find.text('Reports'), findsWidgets);

        // Open Admin More screen.
        await tester.tap(find.text('More'));
        await tester.pumpAndSettle();
        expect(find.text('Admin & Settings'), findsOneWidget);

        // Switch to Sorani Kurdish (RTL) and verify Directionality + persistence.
        await tester.tap(find.byKey(const Key('lang_ckb_chip')));
        await tester.pumpAndSettle();

        final rtlContext = tester.element(
          find.byKey(const Key('lang_ckb_chip')),
        );
        expect(Directionality.of(rtlContext), TextDirection.rtl);
        expect(find.text('بەڕێوەبەر و ڕێکخستنەکان'), findsOneWidget);

        final savedLocale = await SettingsRepository(
          db,
        ).getSetting(SettingKeys.locale);
        expect(savedLocale, 'ckb');

        // Switch to Dark theme and verify persistence.
        await tester.tap(find.byKey(const Key('theme_dark_chip')));
        await tester.pumpAndSettle();
        final savedTheme = await SettingsRepository(
          db,
        ).getSetting(SettingKeys.themeMode);
        expect(savedTheme, 'dark');

        // Switch back to English LTR.
        await tester.tap(find.byKey(const Key('lang_en_chip')));
        await tester.pumpAndSettle();
        final ltrContext = tester.element(
          find.byKey(const Key('lang_en_chip')),
        );
        expect(Directionality.of(ltrContext), TextDirection.ltr);

        // Switch active role to Cashier -> redirects to SELL and hides More tab.
        await tester.tap(find.byKey(const Key('switch_role_cashier_btn')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('sell_scan_field')), findsOneWidget);
        expect(find.text('More'), findsNothing);
        expect(find.text('SELL'), findsOneWidget);
        expect(find.text('PRODUCTS'), findsOneWidget);
        expect(find.text('REPORTS'), findsOneWidget);
      });
    },
  );
}
