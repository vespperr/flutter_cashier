import 'dart:typed_data';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cashier/core/database/app_database.dart';
import 'package:flutter_cashier/core/database/database_provider.dart';
import 'package:flutter_cashier/core/database/seed_data.dart';
import 'package:flutter_cashier/core/printing/printer_settings.dart';
import 'package:flutter_cashier/core/printing/receipt_printer.dart';
import 'package:flutter_cashier/features/customers/data/customers_repository.dart';
import 'package:flutter_cashier/features/more/data/settings_repository.dart';
import 'package:flutter_cashier/features/products/data/product_repository.dart';
import 'package:flutter_cashier/features/sell/data/beep_service.dart';
import 'package:flutter_cashier/features/sell/data/sales_repository.dart';
import 'package:flutter_cashier/features/sell/domain/scale_barcode_parser.dart';
import 'package:flutter_cashier/features/sell/presentation/sell_providers.dart';
import 'package:flutter_cashier/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeBeepService implements BeepService {
  int beepCount = 0;

  @override
  Future<void> playScanBeep() async {
    beepCount++;
  }
}

class _RecordingEscPosTransport implements EscPosTransport {
  final List<Uint8List> sent = [];
  bool shouldFail = false;

  @override
  Future<void> sendBytes(Uint8List bytes, PrinterSettings settings) async {
    if (shouldFail) throw StateError('Printer offline');
    sent.add(bytes);
  }
}

void main() {
  test('ScaleBarcodeParser extracts price and weight barcodes cleanly', () {
    const parser = ScaleBarcodeParser();

    final priceParsed = parser.tryParse(
      '2001050125004',
      const ScaleBarcodeConfig(mode: ScaleBarcodeMode.price, prefix: '2'),
    );
    expect(priceParsed, isNotNull);
    expect(priceParsed!.itemCode, '200105');
    expect(priceParsed.embeddedValue, 1250);
    expect(priceParsed.mode, ScaleBarcodeMode.price);

    final weightParsed = parser.tryParse(
      '2123450075001',
      const ScaleBarcodeConfig(mode: ScaleBarcodeMode.weight, prefix: '2'),
    );
    expect(weightParsed, isNotNull);
    expect(weightParsed!.itemCode, '212345');
    expect(weightParsed.embeddedValue, 750);
    expect(weightParsed.mode, ScaleBarcodeMode.weight);
  });

  test(
    'Cart enforces single line per product, warnings, hold/recall, and checkout',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      await SeedData.ensureSeeded(db);
      addTearDown(db.close);

      final productRepo = ProductRepository(db);
      final cola = await productRepo.findByBarcode('5449000000996');
      final milk = await productRepo.findByBarcode('4901234567890');
      expect(cola, isNotNull);
      expect(milk, isNotNull);

      final container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);

      final controller = container.read(cartProvider.notifier);
      controller.addProduct(cola!, barcode: '5449000000996');
      controller.addProduct(
        cola,
        barcode: '5449000000996',
        quantityMilli: 2000,
      );
      controller.addProduct(milk!, barcode: '4901234567890');

      var cart = container.read(cartProvider);
      expect(cart.lines.length, 2);
      expect(cart.lines.first.quantityMilli, 3000);

      // Below-cost price override triggers warning (not blocked).
      controller.setLinePrice(cola.product.id, 10);
      cart = container.read(cartProvider);
      expect(cart.lines.first.isBelowCost, isTrue);

      // Hold and recall.
      controller.holdCurrentCart();
      expect(container.read(cartProvider).isEmpty, isTrue);
      expect(container.read(cartProvider).heldCarts.length, 1);

      final heldId = container.read(cartProvider).heldCarts.first.id;
      controller.recallHeldCart(heldId);
      expect(container.read(cartProvider).lines.length, 2);

      // Split payment with customer credit + duplicate sale UUID rejection.
      final customersRepo = CustomersRepository(db);
      final custRes = await customersRepo.saveCustomer(
        name: 'Ali',
        phone: '07701234567',
        creditLimit: 5000,
      );
      final customer = (custRes as CustomerSaved).customer;
      controller.attachCustomer(customer);

      final salesRepo = SalesRepository(db);
      cart = container.read(cartProvider);
      final total = cart.totalAmount;
      const saleUuid = '11111111-1111-4111-8111-111111111111';
      final receipt = await salesRepo.completeSale(
        saleId: saleUuid,
        cart: cart,
        payments: [
          const PaymentAllocation(method: 'cash', amount: 100),
          PaymentAllocation(method: 'credit', amount: total - 100),
        ],
        userId: SeedData.adminUserId,
      );
      expect(receipt.sale.receiptNumber, matches(RegExp(r'^[A-Z0-9]+-\d{6}$')));

      // Same sale UUID must never double-save.
      expect(
        () => salesRepo.completeSale(
          saleId: saleUuid,
          cart: cart,
          payments: [PaymentAllocation(method: 'cash', amount: total)],
          userId: SeedData.adminUserId,
        ),
        throwsStateError,
      );

      // Stock decreased & customer balance increased.
      final updatedCola = await productRepo.getProductById(cola.product.id);
      expect(updatedCola!.stockMilli, cola.stockMilli - 3000);
      final updatedCustomer = await (db.select(
        db.customers,
      )..where((t) => t.id.equals(customer.id))).getSingle();
      expect(updatedCustomer.balance, total - 100);
    },
  );

  testWidgets(
    'SELL scan-to-add, Quick Add new barcode -> auto cart, and Pay even when print fails',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final fakeBeep = _FakeBeepService();
      final fakeTransport = _RecordingEscPosTransport();

      try {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              beepServiceProvider.overrideWithValue(fakeBeep),
              escPosTransportProvider.overrideWithValue(fakeTransport),
            ],
            child: const CashierApp(),
          ),
        );
        await tester.pumpAndSettle();

        await SettingsRepository(
          db,
        ).setSetting(SettingKeys.printerType, 'network');
        fakeTransport.shouldFail = true;

        // 1. Scan existing barcode twice -> 1 line with qty 2 + 2 beeps.
        await tester.enterText(
          find.byKey(const Key('sell_scan_field')),
          '5449000000996',
        );
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('sell_scan_field')),
          '5449000000996',
        );
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(find.text('Cola 330ml'), findsOneWidget);
        expect(fakeBeep.beepCount, 2);

        // 2. Scan unknown barcode -> Quick Add opens, save -> automatically in cart.
        await tester.enterText(
          find.byKey(const Key('sell_scan_field')),
          '9988776655443',
        );
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(find.text('Quick Add'), findsOneWidget);
        await tester.enterText(
          find.byKey(const Key('product_name_field')),
          'Fresh Juice',
        );
        await tester.enterText(
          find.byKey(const Key('product_sell_price_field')),
          '2.50',
        );
        await tester.enterText(
          find.byKey(const Key('product_stock_field')),
          '10',
        );
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(find.text('Fresh Juice'), findsOneWidget);

        // 3. Pay with cash -> even though printer fails, sale saves and Reprint shows.
        await tester.tap(find.byKey(const Key('sell_pay_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('pay_confirm_btn')));
        await tester.pumpAndSettle();

        final savedSales = await db.select(db.sales).get();
        expect(savedSales.length, 1);
        expect(find.byKey(const Key('sell_reprint_btn')), findsOneWidget);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(Duration.zero);
        await db.close();
      }
    },
  );
}
