import 'dart:convert';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_cashier/core/database/app_database.dart';
import 'package:flutter_cashier/core/database/seed_data.dart';
import 'package:flutter_cashier/core/utils/normalization.dart';
import 'package:flutter_cashier/features/products/data/open_food_facts_service.dart';
import 'package:flutter_cashier/features/products/data/product_import_export_service.dart';
import 'package:flutter_cashier/features/products/data/product_repository.dart';
import 'package:flutter_cashier/features/products/domain/product_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  late AppDatabase db;
  late ProductRepository repo;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await SeedData.ensureSeeded(db);
    repo = ProductRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'supports multiple barcodes with pack sizes and computes stock from movements',
    () async {
      final cats = await repo.getCategories();
      final units = await repo.getUnits();

      final saved = await repo.saveProduct(
        name: '  Mango   Juice  ',
        categoryId: cats.first.id,
        unitId: units.first.id,
        sellPrice: 200,
        buyPrice: 110,
        taxRateBps: 500,
        minStockMilli: 5000,
        targetStockMilli: 24000,
        batchNumber: 'B-42',
        barcodes: const [
          ProductBarcodeDraft(
            barcode: ' \u200B9000111222\r\n ',
            packSizeMilli: 1000,
            label: 'Single',
          ),
          ProductBarcodeDraft(
            barcode: '9000111223',
            packSizeMilli: 12000,
            label: 'Box',
          ),
        ],
        userId: SeedData.adminUserId,
      );

      expect(saved, isA<ProductSaved>());
      final item = (saved as ProductSaved).item;
      expect(item.product.name, 'Mango Juice');
      expect(item.product.taxRateBps, 500);
      expect(item.stockMilli, 24000);
      expect(item.barcodes, hasLength(2));

      // Either barcode resolves to the same product.
      expect(
        (await repo.findByBarcode('9000111222'))?.product.id,
        item.product.id,
      );
      expect(
        (await repo.findByBarcode(' 9000111223 '))?.product.id,
        item.product.id,
      );
    },
  );

  test(
    'enforces duplicate name, duplicate barcode, and duplicate category rules',
    () async {
      await repo.saveProduct(
        name: 'Fresh Yogurt',
        sellPrice: 180,
        targetStockMilli: 10000,
        barcodes: const [ProductBarcodeDraft(barcode: '777888999')],
      );

      final dupName = await repo.saveProduct(
        name: '  FRESH   yogurt ',
        sellPrice: 190,
        targetStockMilli: 5000,
        barcodes: const [ProductBarcodeDraft(barcode: '777888000')],
      );
      expect(dupName, isA<DuplicateProductName>());

      final dupBc = await repo.saveProduct(
        name: 'Another Yogurt',
        sellPrice: 190,
        targetStockMilli: 5000,
        barcodes: const [ProductBarcodeDraft(barcode: ' 777888999\uFEFF ')],
      );
      expect(dupBc, isA<DuplicateProductBarcode>());

      final catRes = await repo.createCategory('  beverages  ');
      expect(catRes, isA<DuplicateCategoryName>());
    },
  );

  test(
    'soft delete preserves stock movement history and frees barcode for reuse',
    () async {
      final created =
          (await repo.saveProduct(
                    name: 'Temp Item',
                    sellPrice: 100,
                    targetStockMilli: 3000,
                    barcodes: const [ProductBarcodeDraft(barcode: '123123123')],
                  )
                  as ProductSaved)
              .item;

      await repo.softDeleteProduct(
        created.product.id,
        userId: SeedData.adminUserId,
      );

      expect(await repo.findByBarcode('123123123'), isNull);
      final movements = await (db.select(
        db.stockMovements,
      )..where((t) => t.productId.equals(created.product.id))).get();
      expect(movements, hasLength(1));

      // Reusing the soft-deleted barcode succeeds cleanly.
      final reused = await repo.saveProduct(
        name: 'New Item With Same Code',
        sellPrice: 150,
        targetStockMilli: 2000,
        barcodes: const [ProductBarcodeDraft(barcode: '123123123')],
      );
      expect(reused, isA<ProductSaved>());
    },
  );

  test(
    'filters catalog by query, category, low stock, no barcode, and active flag',
    () async {
      await repo.saveProduct(
        name: 'Unbarcoded Honey',
        sellPrice: 900,
        minStockMilli: 10000,
        targetStockMilli: 2000,
        isActive: true,
        barcodes: const [],
      );

      final lowStockItems = await repo
          .watchCatalog(filter: const ProductFilter(lowStockOnly: true))
          .first;
      expect(
        lowStockItems.map((i) => i.product.name),
        contains('Unbarcoded Honey'),
      );

      final noBarcodeItems = await repo
          .watchCatalog(filter: const ProductFilter(noBarcodeOnly: true))
          .first;
      expect(noBarcodeItems.map((i) => i.product.name), ['Unbarcoded Honey']);

      final partialSearch = await repo
          .watchCatalog(filter: const ProductFilter(query: '5449000000997'))
          .first;
      expect(partialSearch.map((i) => i.product.name), ['Cola 330ml']);
    },
  );

  test(
    'bulk price edit updates prices with integer math and writes audit logs',
    () async {
      final water = (await repo.findByBarcode('5449000011220'))!;
      expect(water.product.sellPrice, 75);

      final updated = await repo.applyBulkPriceEdit(
        BulkPriceEditRequest(
          productIds: {water.product.id},
          isPercent: true,
          signedValue: 2000, // +20%
        ),
        userId: SeedData.adminUserId,
      );
      expect(updated, 1);

      final reloaded = await repo.getProductById(water.product.id);
      expect(reloaded!.product.sellPrice, 90);

      final logs =
          await (db.select(db.auditLogs)..where(
                (t) =>
                    t.entityId.equals(water.product.id) &
                    t.action.equals('product.bulk_price_changed'),
              ))
              .get();
      expect(logs, hasLength(1));
    },
  );

  test(
    'duplicate cleanup finds similar products and merges barcodes, stock, and sales history',
    () async {
      final p1 =
          (await repo.saveProduct(
                    name: 'Pepsi 330ml',
                    sellPrice: 150,
                    targetStockMilli: 10000,
                    barcodes: const [ProductBarcodeDraft(barcode: '111000111')],
                  )
                  as ProductSaved)
              .item;
      final p2 =
          (await repo.saveProduct(
                    name: '330ml Pepsi',
                    sellPrice: 150,
                    targetStockMilli: 5000,
                    barcodes: const [ProductBarcodeDraft(barcode: '111000222')],
                  )
                  as ProductSaved)
              .item;

      // Attach a sale item to p2 so merge must transfer sales history too.
      final now = utcNow();
      await db
          .into(db.sales)
          .insert(
            SalesCompanion.insert(
              id: 'sale-merge-1',
              createdAt: now,
              updatedAt: now,
              receiptNumber: 'R-MERGE-1',
              deviceId: 'dev-1',
              paymentMethod: 'cash',
              subtotalAmount: 150,
              totalAmount: 150,
            ),
          );
      await db
          .into(db.saleItems)
          .insert(
            SaleItemsCompanion.insert(
              id: 'si-merge-1',
              createdAt: now,
              updatedAt: now,
              saleId: 'sale-merge-1',
              productId: p2.product.id,
              productName: p2.product.name,
              quantityMilli: 1000,
              unitPrice: 150,
              lineTotal: 150,
            ),
          );

      final pairs = await repo.findSimilarProducts();
      expect(
        pairs.any(
          (pair) =>
              (pair.first.product.id == p1.product.id &&
                  pair.second.product.id == p2.product.id) ||
              (pair.first.product.id == p2.product.id &&
                  pair.second.product.id == p1.product.id),
        ),
        isTrue,
      );

      await repo.mergeProducts(
        sourceProductId: p2.product.id,
        targetProductId: p1.product.id,
        userId: SeedData.adminUserId,
      );

      final merged = await repo.getProductById(p1.product.id);
      expect(
        merged!.barcodes.map((b) => b.barcode),
        containsAll(['111000111', '111000222']),
      );
      expect(merged.stockMilli, 15000);
      expect(await repo.getProductById(p2.product.id), isNull);

      final transferredSaleItem = await (db.select(
        db.saleItems,
      )..where((t) => t.id.equals('si-merge-1'))).getSingle();
      expect(transferredSaleItem.productId, p1.product.id);
    },
  );

  test(
    'CSV and Excel export/import skip duplicate barcodes and report skipped rows',
    () async {
      final service = ProductImportExportService(repo);
      final items = await repo.getAllActiveProductsForExport();

      final csvBytes = service.exportCsvBytes(items);
      final xlsxBytes = service.exportExcelBytes(items);
      expect(csvBytes, isNotEmpty);
      expect(xlsxBytes, isNotEmpty);

      // Import CSV containing 1 existing barcode (skipped), 1 new product, 1 invalid row.
      const csvInput =
          'name,barcode,pack_size,category,unit,sell_price,buy_price,tax_percent,min_stock,stock,batch,expiry_utc,active\n'
          'Duplicate Cola,5449000000996,1,Beverages,Piece,1.50,0.90,0,5,10,,,1\n'
          'Imported Dates,6281001001001,1,Snacks,Piece,4.25,2.50,5,3,15,B1,,1\n'
          ',999999,1,Snacks,Piece,invalid,,,,,,\n';

      final report = await service.importFromBytes(
        bytes: Uint8List.fromList(utf8.encode(csvInput)),
        fileName: 'import.csv',
        userId: SeedData.adminUserId,
      );

      expect(report.importedCount, 1);
      expect(report.skippedDuplicateCount, 1);
      expect(report.skippedInvalidCount, 1);
      expect(report.skippedReasons, hasLength(2));

      final importedDates = await repo.findByBarcode('6281001001001');
      expect(importedDates, isNotNull);
      expect(importedDates!.product.name, 'Imported Dates');
      expect(importedDates.product.sellPrice, 425);
      expect(importedDates.stockMilli, 15000);
    },
  );

  test(
    'OpenFoodFactsService returns name online and null silently offline',
    () async {
      final online = OpenFoodFactsService(
        client: MockClient(
          (_) async => http.Response(
            '{"status":1,"product":{"product_name":"  Sparkling  Water "}}',
            200,
          ),
        ),
      );
      expect(await online.lookupProductName('123456'), 'Sparkling Water');

      final offline = OpenFoodFactsService(
        client: MockClient((_) async => throw Exception('offline')),
      );
      expect(await offline.lookupProductName('123456'), isNull);
    },
  );
}
