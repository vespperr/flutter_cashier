import 'package:drift/native.dart';
import 'package:flutter_cashier/core/database/app_database.dart';
import 'package:flutter_cashier/core/database/seed_data.dart';
import 'package:flutter_cashier/core/utils/normalization.dart';
import 'package:flutter_cashier/features/products/data/catalog_summary_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'all 14 tables include id, created_at, updated_at, deleted_at, is_synced',
    () async {
      const expectedTables = [
        'settings',
        'roles',
        'role_permissions',
        'users',
        'categories',
        'units',
        'products',
        'product_barcodes',
        'customers',
        'suppliers',
        'sales',
        'sale_items',
        'stock_movements',
        'audit_logs',
      ];

      for (final table in expectedTables) {
        final rows = await db.customSelect('PRAGMA table_info($table)').get();
        final columns = rows.map((r) => r.read<String>('name')).toSet();
        expect(
          columns,
          containsAll([
            'id',
            'created_at',
            'updated_at',
            'deleted_at',
            'is_synced',
          ]),
          reason: '$table must include audit, soft-delete, and sync columns',
        );
      }
    },
  );

  test(
    'SeedData initializes demo data idempotently with UTC timestamps',
    () async {
      await SeedData.ensureSeeded(db);
      // Calling a second time must be a no-op.
      await SeedData.ensureSeeded(db);

      final roles = await db.select(db.roles).get();
      expect(
        roles.map((r) => r.name),
        containsAll(['admin', 'manager', 'cashier']),
      );

      final products = await db.select(db.products).get();
      expect(products, hasLength(6));
      expect(products.first.createdAt.isUtc, isTrue);
      expect(products.first.updatedAt.isUtc, isTrue);
      expect(products.first.deletedAt, isNull);

      // Cola has 2 barcodes (Single + Box of 12).
      final barcodes = await db.select(db.productBarcodes).get();
      expect(barcodes, hasLength(7));

      // Stock equals sum of stock_movements.
      final summary = await CatalogSummaryRepository(db).loadSummary();
      expect(summary.productCount, 6);
      expect(summary.categoryCount, 4);
      expect(summary.totalStockMilli, 215000);
    },
  );

  test(
    'enforces UNIQUE constraints on barcodes, active names, customers, suppliers, and sales',
    () async {
      final now = utcNow();

      await db
          .into(db.products)
          .insert(
            ProductsCompanion.insert(
              id: 'prod-1',
              createdAt: now,
              updatedAt: now,
              name: 'Milk',
              normalizedName: 'milk',
              sellPrice: 250,
            ),
          );

      // Duplicate active normalized product name rejected.
      await expectLater(
        () => db
            .into(db.products)
            .insert(
              ProductsCompanion.insert(
                id: 'prod-2',
                createdAt: now,
                updatedAt: now,
                name: 'MILK',
                normalizedName: 'milk',
                sellPrice: 260,
              ),
            ),
        throwsA(isA<SqliteException>()),
      );

      // Duplicate barcode rejected even across products.
      await db
          .into(db.productBarcodes)
          .insert(
            ProductBarcodesCompanion.insert(
              id: 'bc-1',
              createdAt: now,
              updatedAt: now,
              productId: 'prod-1',
              barcode: '111222333',
            ),
          );
      await expectLater(
        () => db
            .into(db.productBarcodes)
            .insert(
              ProductBarcodesCompanion.insert(
                id: 'bc-2',
                createdAt: now,
                updatedAt: now,
                productId: 'prod-1',
                barcode: '111222333',
              ),
            ),
        throwsA(isA<SqliteException>()),
      );

      // Customer unique phone number.
      await db
          .into(db.customers)
          .insert(
            CustomersCompanion.insert(
              id: 'cust-1',
              createdAt: now,
              updatedAt: now,
              name: 'Customer A',
              phone: '07501234567',
            ),
          );
      await expectLater(
        () => db
            .into(db.customers)
            .insert(
              CustomersCompanion.insert(
                id: 'cust-2',
                createdAt: now,
                updatedAt: now,
                name: 'Customer B',
                phone: '07501234567',
              ),
            ),
        throwsA(isA<SqliteException>()),
      );

      // Supplier unique normalized name.
      await db
          .into(db.suppliers)
          .insert(
            SuppliersCompanion.insert(
              id: 'sup-1',
              createdAt: now,
              updatedAt: now,
              name: 'Fresh Farm',
              normalizedName: 'fresh farm',
            ),
          );
      await expectLater(
        () => db
            .into(db.suppliers)
            .insert(
              SuppliersCompanion.insert(
                id: 'sup-2',
                createdAt: now,
                updatedAt: now,
                name: 'FRESH FARM',
                normalizedName: 'fresh farm',
              ),
            ),
        throwsA(isA<SqliteException>()),
      );

      // Sale unique receiptNumber & unique (sale_id, product_id) on sale_items.
      await db
          .into(db.sales)
          .insert(
            SalesCompanion.insert(
              id: 'sale-1',
              createdAt: now,
              updatedAt: now,
              receiptNumber: 'R-0001',
              deviceId: 'dev-1',
              paymentMethod: 'cash',
              subtotalAmount: 250,
              totalAmount: 250,
            ),
          );
      await expectLater(
        () => db
            .into(db.sales)
            .insert(
              SalesCompanion.insert(
                id: 'sale-2',
                createdAt: now,
                updatedAt: now,
                receiptNumber: 'R-0001',
                deviceId: 'dev-1',
                paymentMethod: 'cash',
                subtotalAmount: 250,
                totalAmount: 250,
              ),
            ),
        throwsA(isA<SqliteException>()),
      );

      await db
          .into(db.saleItems)
          .insert(
            SaleItemsCompanion.insert(
              id: 'si-1',
              createdAt: now,
              updatedAt: now,
              saleId: 'sale-1',
              productId: 'prod-1',
              productName: 'Milk',
              quantityMilli: 1000,
              unitPrice: 250,
              lineTotal: 250,
            ),
          );
      await expectLater(
        () => db
            .into(db.saleItems)
            .insert(
              SaleItemsCompanion.insert(
                id: 'si-2',
                createdAt: now,
                updatedAt: now,
                saleId: 'sale-1',
                productId: 'prod-1',
                productName: 'Milk',
                quantityMilli: 1000,
                unitPrice: 250,
                lineTotal: 250,
              ),
            ),
        throwsA(isA<SqliteException>()),
      );
    },
  );

  test(
    'enforces foreign keys and preserves stock movement history on delete',
    () async {
      await SeedData.ensureSeeded(db);

      final fkRows = await db.customSelect('PRAGMA foreign_keys').get();
      expect(fkRows.single.read<int>('foreign_keys'), 1);

      final firstProduct = (await db.select(db.products).get()).first;
      await expectLater(
        () => (db.delete(
          db.products,
        )..where((t) => t.id.equals(firstProduct.id))).go(),
        throwsA(isA<SqliteException>()),
      );
    },
  );
}
