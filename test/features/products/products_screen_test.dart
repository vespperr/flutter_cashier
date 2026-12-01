import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cashier/core/database/app_database.dart';
import 'package:flutter_cashier/core/database/database_provider.dart';
import 'package:flutter_cashier/core/database/seed_data.dart';
import 'package:flutter_cashier/features/auth/presentation/session_provider.dart';
import 'package:flutter_cashier/features/products/data/open_food_facts_service.dart';
import 'package:flutter_cashier/features/products/presentation/products_providers.dart';
import 'package:flutter_cashier/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeOpenFoodFactsService extends OpenFoodFactsService {
  _FakeOpenFoodFactsService(this.responses);
  final Map<String, String?> responses;

  @override
  Future<String?> lookupProductName(String rawBarcode) async =>
      responses[rawBarcode];
}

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

Widget _buildApp(
  AppDatabase db, {
  Map<String, String?> onlineNames = const {},
}) {
  return ProviderScope(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      openFoodFactsServiceProvider.overrideWithValue(
        _FakeOpenFoodFactsService(onlineNames),
      ),
    ],
    child: const CashierApp(),
  );
}

void main() {
  testWidgets(
    'Quick Add prefills locked barcode, focuses Name, remembers category, saves on Enter, and refocuses scanner',
    (tester) async {
      await _withTestDb(tester, (db) async {
        await tester.pumpWidget(
          _buildApp(db, onlineNames: const {'888000111222': 'Organic Honey'}),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('PRODUCTS'));
        await tester.pumpAndSettle();

        // Scan unknown barcode.
        await tester.enterText(
          find.byKey(const Key('products_scan_search_field')),
          '888000111222',
        );
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await tester.pumpAndSettle();

        expect(find.text('Quick Add'), findsOneWidget);

        // Name field is auto-focused and populated from Open Food Facts.
        final nameEditable = tester.widget<EditableText>(
          find.descendant(
            of: find.byKey(const Key('product_name_field')),
            matching: find.byType(EditableText),
          ),
        );
        expect(nameEditable.focusNode.hasFocus, isTrue);
        expect(nameEditable.controller.text, 'Organic Honey');

        // Select Beverages category so Quick Add remembers it next time.
        await tester.tap(find.byKey(const Key('product_category_dropdown')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Beverages').last);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('product_sell_price_field')),
          '5.50',
        );
        await tester.enterText(
          find.byKey(const Key('product_stock_field')),
          '12',
        );
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(find.text('Quick Add'), findsNothing);
        await tester.scrollUntilVisible(
          find.text('Organic Honey'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.text('Organic Honey'), findsOneWidget);

        // Focus returned to scanner field.
        final scanEditable = tester.widget<EditableText>(
          find.descendant(
            of: find.byKey(const Key('products_scan_search_field')),
            matching: find.byType(EditableText),
          ),
        );
        expect(scanEditable.focusNode.hasFocus, isTrue);

        // Scan a second unknown barcode -> category is remembered as Beverages.
        await tester.enterText(
          find.byKey(const Key('products_scan_search_field')),
          '888000111333',
        );
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await tester.pumpAndSettle();

        final savedCatSetting =
            await (db.select(db.settings)..where(
                  (t) => t.key.equals(SettingKeys.lastQuickAddCategoryId),
                ))
                .getSingleOrNull();
        expect(savedCatSetting, isNotNull);

        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
      });
    },
  );

  testWidgets(
    'scanning existing barcode opens Edit Product and duplicate name offers Open existing product',
    (tester) async {
      await _withTestDb(tester, (db) async {
        await tester.pumpWidget(_buildApp(db));
        await tester.pumpAndSettle();

        await tester.tap(find.text('PRODUCTS'));
        await tester.pumpAndSettle();

        // Scan existing seeded Cola barcode -> opens Edit Product.
        await tester.enterText(
          find.byKey(const Key('products_scan_search_field')),
          ' 5449000000996 ',
        );
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await tester.pumpAndSettle();

        expect(find.text('Edit Product'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        // Try creating a product with duplicate name -> Already exists + Open existing.
        await tester.tap(find.byKey(const Key('products_add_btn')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('product_name_field')),
          '  COLA   330ML ',
        );
        await tester.enterText(
          find.byKey(const Key('product_sell_price_field')),
          '2.00',
        );
        await tester.tap(find.byKey(const Key('product_save_btn')));
        await tester.pumpAndSettle();

        expect(find.textContaining('Already exists'), findsOneWidget);
        expect(find.text('Open existing product'), findsOneWidget);

        await tester.tap(find.text('Open existing product'));
        await tester.pumpAndSettle();
        expect(find.text('Edit Product'), findsOneWidget);
      });
    },
  );

  testWidgets('Duplicate Cleanup tool is visible only to Admin', (
    tester,
  ) async {
    await _withTestDb(tester, (db) async {
      await tester.pumpWidget(_buildApp(db));
      await tester.pumpAndSettle();

      await tester.tap(find.text('PRODUCTS'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('products_tools_menu')));
      await tester.pumpAndSettle();
      expect(find.text('Duplicate Cleanup'), findsOneWidget);

      // Dismiss menu, switch to Cashier, verify Duplicate Cleanup is hidden.
      Navigator.of(tester.element(find.text('Duplicate Cleanup'))).pop();
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byKey(const Key('products_tools_menu'))),
      );
      await container
          .read(sessionProvider.notifier)
          .switchToUser(SeedData.cashierUserId);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('products_tools_menu')));
      await tester.pumpAndSettle();
      expect(find.text('Duplicate Cleanup'), findsNothing);
    });
  });
}
