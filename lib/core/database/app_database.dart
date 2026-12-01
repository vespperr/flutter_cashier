import 'package:drift/drift.dart';

import 'converters.dart';
import 'database_connection.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Settings,
    Roles,
    RolePermissions,
    Users,
    Categories,
    Units,
    Suppliers,
    Products,
    ProductBarcodes,
    Customers,
    Shifts,
    CashMovements,
    Sales,
    SaleItems,
    SalePayments,
    SaleReturns,
    SaleReturnItems,
    CustomerPayments,
    Purchases,
    PurchaseItems,
    SupplierPayments,
    StockMovements,
    AuditLogs,
    SyncOutbox,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(openAppDatabase());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
        await _createIndexes();
      },
      onUpgrade: (Migrator m, int from, int to) async {
        if (from < 1) {
          await m.createAll();
        }
        if (from < 2) {
          await customStatement('PRAGMA foreign_keys = OFF;');
          await customStatement(
            'CREATE TABLE IF NOT EXISTS product_barcodes_v2 ('
            'id TEXT NOT NULL PRIMARY KEY, '
            'created_at INTEGER NOT NULL, '
            'updated_at INTEGER NOT NULL, '
            'deleted_at INTEGER, '
            'is_synced INTEGER NOT NULL DEFAULT 0 CHECK (is_synced IN (0, 1)), '
            'product_id TEXT NOT NULL REFERENCES products(id) ON DELETE CASCADE, '
            'barcode TEXT NOT NULL, '
            'pack_size_milli INTEGER NOT NULL DEFAULT 1000, '
            'label TEXT'
            ');',
          );
          await customStatement(
            'INSERT INTO product_barcodes_v2 '
            '(id, created_at, updated_at, deleted_at, is_synced, product_id, barcode, pack_size_milli, label) '
            'SELECT id, created_at, updated_at, deleted_at, is_synced, product_id, barcode, pack_size_milli, label '
            'FROM product_barcodes;',
          );
          await customStatement('DROP TABLE product_barcodes;');
          await customStatement(
            'ALTER TABLE product_barcodes_v2 RENAME TO product_barcodes;',
          );
          await customStatement('PRAGMA foreign_keys = ON;');
        }
        if (from < 3) {
          await m.addColumn(products, products.preferredSupplierId);
          await m.addColumn(sales, sales.shiftId);
          await m.createTable(shifts);
          await m.createTable(cashMovements);
          await m.createTable(salePayments);
          await m.createTable(saleReturns);
          await m.createTable(saleReturnItems);
          await m.createTable(customerPayments);
          await m.createTable(purchases);
          await m.createTable(purchaseItems);
          await m.createTable(supplierPayments);
          await m.createTable(syncOutbox);
        }
        await _createIndexes();
      },
      beforeOpen: (details) async {
        await customStatement('PRAGMA foreign_keys = ON;');
      },
    );
  }

  Future<void> _createIndexes() async {
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_products_normalized_name_active '
      'ON products (normalized_name) WHERE deleted_at IS NULL;',
    );
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_categories_normalized_name_active '
      'ON categories (normalized_name) WHERE deleted_at IS NULL;',
    );
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_role_permissions_active '
      'ON role_permissions (role_id, permission_key) WHERE deleted_at IS NULL;',
    );
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_sale_items_sale_product_active '
      'ON sale_items (sale_id, product_id) WHERE deleted_at IS NULL;',
    );
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_product_barcodes_active '
      'ON product_barcodes (barcode) WHERE deleted_at IS NULL;',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_products_category '
      'ON products (category_id);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_product_barcodes_product '
      'ON product_barcodes (product_id);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_stock_movements_product '
      'ON stock_movements (product_id, deleted_at);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_sales_completed_at '
      'ON sales (completed_at);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_sales_shift '
      'ON sales (shift_id);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_audit_logs_created_at '
      'ON audit_logs (created_at);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_sync_outbox_pending '
      'ON sync_outbox (synced_at, next_retry_at);',
    );
  }
}
