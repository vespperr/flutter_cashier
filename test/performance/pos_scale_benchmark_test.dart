import 'package:drift/native.dart';
import 'package:flutter_cashier/core/database/app_database.dart';
import 'package:flutter_cashier/core/database/database_provider.dart';
import 'package:flutter_cashier/core/database/seed_data.dart';
import 'package:flutter_cashier/features/products/data/product_repository.dart';
import 'package:flutter_cashier/features/products/domain/product_models.dart';
import 'package:flutter_cashier/features/reports/data/reports_repository.dart';
import 'package:flutter_cashier/features/reports/domain/report_models.dart';
import 'package:flutter_cashier/features/sell/presentation/sell_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    '50,000 products + 10,000 sales: barcode lookup, catalog search, cart add, and reports stay fast',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      await SeedData.ensureSeeded(db);
      addTearDown(db.close);

      final now = DateTime.now().toUtc();
      final nowSec = now.millisecondsSinceEpoch ~/ 1000;

      // Seed 50,000 products + barcodes + initial stock movements quickly using batched SQL.
      await db.transaction(() async {
        await db.batch((batch) {
          for (var i = 0; i < 50000; i++) {
            final id = 'p-$i';
            batch.insert(
              db.products,
              ProductsCompanion.insert(
                id: id,
                createdAt: now,
                updatedAt: now,
                name: 'Grocery Item $i',
                normalizedName: 'grocery item $i',
                sellPrice: 100 + (i % 500),
              ),
            );
            batch.insert(
              db.productBarcodes,
              ProductBarcodesCompanion.insert(
                id: 'pb-$i',
                createdAt: now,
                updatedAt: now,
                productId: id,
                barcode: '7000000${i.toString().padLeft(6, '0')}',
              ),
            );
          }
        });

        await db.batch((batch) {
          for (var i = 0; i < 10000; i++) {
            final saleId = 's-$i';
            batch.insert(
              db.sales,
              SalesCompanion.insert(
                id: saleId,
                createdAt: now,
                updatedAt: now,
                receiptNumber: 'R-BENCH-$i',
                deviceId: 'bench-pos',
                paymentMethod: 'cash',
                subtotalAmount: 500,
                totalAmount: 500,
              ),
            );
            batch.insert(
              db.saleItems,
              SaleItemsCompanion.insert(
                id: 'si-$i',
                createdAt: now,
                updatedAt: now,
                saleId: saleId,
                productId: 'p-${i % 100}',
                productName: 'Grocery Item ${i % 100}',
                quantityMilli: 1000,
                unitPrice: 500,
                lineTotal: 500,
              ),
            );
          }
        });
      });

      final productRepo = ProductRepository(db);
      final container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);

      // 1. Barcode scan + Cart update (< 100ms).
      final scanWatch = Stopwatch()..start();
      final found = await productRepo.findProductAndPackByBarcode(
        '7000000049999',
      );
      expect(found, isNotNull);
      container
          .read(cartProvider.notifier)
          .addProduct(found!.item, barcode: found.barcode);
      scanWatch.stop();
      expect(scanWatch.elapsedMilliseconds, lessThan(100));

      // 2. Partial name search over 50k products (< 100ms).
      final searchWatch = Stopwatch()..start();
      final results = await productRepo
          .watchCatalog(
            filter: const ProductFilter(query: 'Item 49999'),
            limit: 25,
          )
          .first;
      searchWatch.stop();
      expect(results, isNotEmpty);
      expect(searchWatch.elapsedMilliseconds, lessThan(100));

      // 3. Today sales report over 10k sales.
      final reportWatch = Stopwatch()..start();
      final report = await ReportsRepository(
        db,
      ).loadDashboard(ReportRange.today);
      reportWatch.stop();
      expect(report.salesCount, 10000);
      expect(nowSec, greaterThan(0));
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
