import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../utils/normalization.dart';
import 'app_database.dart';

/// Known setting keys persisted in the `settings` table.
abstract final class SettingKeys {
  static const String shopName = 'shop_name';
  static const String shopSubtitle = 'shop_subtitle';
  static const String receiptFooter = 'receipt_footer';
  static const String receiptShowQr = 'receipt_show_qr';
  static const String locale = 'locale';
  static const String themeMode = 'theme_mode';
  static const String currencySymbol = 'currency_symbol';
  static const String currencyDecimals = 'currency_decimals';
  static const String scaleBarcodePrefix = 'scale_barcode_prefix';
  static const String scaleBarcodeMode = 'scale_barcode_mode';
  static const String scaleItemDigits = 'scale_item_digits';
  static const String scaleValueDigits = 'scale_value_digits';
  static const String roundingUnit = 'rounding_unit';
  static const String receiptCounter = 'receipt_counter';
  static const String deviceId = 'device_id';
  static const String lastQuickAddCategoryId = 'last_quick_add_category_id';
  static const String printerType = 'printer_type';
  static const String printerHost = 'printer_host';
  static const String printerPort = 'printer_port';
  static const String printerDevicePath = 'printer_device_path';
  static const String openCashDrawerOnCash = 'open_cash_drawer_on_cash';
  static const String cashierMaxDiscountBps = 'cashier_max_discount_bps';
  static const String returnPinThreshold = 'return_pin_threshold';
  static const String autoLockMinutes = 'auto_lock_minutes';
  static const String lastBackupAtUtc = 'last_backup_at_utc';
  static const String syncServerUrl = 'sync_server_url';
  static const String lastSyncAtUtc = 'last_sync_at_utc';
}

/// Seeds baseline roles, permissions, users, settings, units, categories,
/// and grocery demo products idempotently on first launch.
class SeedData {
  SeedData._();

  static const String adminRoleId = '00000000-0000-4000-8000-000000000001';
  static const String managerRoleId = '00000000-0000-4000-8000-000000000002';
  static const String cashierRoleId = '00000000-0000-4000-8000-000000000003';

  static const String adminUserId = '00000000-0000-4000-8000-000000000011';
  static const String cashierUserId = '00000000-0000-4000-8000-000000000012';

  static const List<String> allPermissions = [
    'sell',
    'products.manage',
    'products.view',
    'reports.view',
    'reports.basic',
    'more.access',
    'price.override',
    'discount.unlimited',
    'returns.approve',
    'customers.manage',
    'suppliers.manage',
    'stock.control',
    'shifts.manage',
    'users.manage',
    'settings.manage',
    'backup.manage',
    'sync.manage',
  ];

  static String hashPin(String pin) {
    return sha256.convert(utf8.encode(pin)).toString();
  }

  static Future<void> ensureSeeded(AppDatabase db, {Uuid? uuid}) async {
    final existingRoles = await (db.select(db.roles)..limit(1)).get();
    if (existingRoles.isNotEmpty) return;

    final idGen = uuid ?? const Uuid();
    final now = utcNow();

    await db.transaction(() async {
      final check = await (db.select(db.roles)..limit(1)).get();
      if (check.isNotEmpty) return;

      // 1. Settings
      final defaultSettings = <String, String>{
        SettingKeys.shopName: 'Fresh Mini-Market',
        SettingKeys.shopSubtitle: 'Grocery & Daily Needs',
        SettingKeys.receiptFooter: 'Thank you for shopping with us!',
        SettingKeys.receiptShowQr: 'true',
        SettingKeys.locale: 'en',
        SettingKeys.themeMode: 'light',
        SettingKeys.currencySymbol: r'$',
        SettingKeys.currencyDecimals: '2',
        SettingKeys.scaleBarcodePrefix: '2',
        SettingKeys.scaleBarcodeMode: 'price',
        SettingKeys.scaleItemDigits: '5',
        SettingKeys.scaleValueDigits: '5',
        SettingKeys.roundingUnit: '0',
        SettingKeys.receiptCounter: '0',
        SettingKeys.deviceId: idGen.v4(),
        SettingKeys.printerType: 'none',
        SettingKeys.printerHost: '192.168.1.100',
        SettingKeys.printerPort: '9100',
        SettingKeys.printerDevicePath: '',
        SettingKeys.openCashDrawerOnCash: 'true',
        SettingKeys.cashierMaxDiscountBps: '1000',
        SettingKeys.returnPinThreshold: '2000',
        SettingKeys.autoLockMinutes: '0',
        SettingKeys.lastBackupAtUtc: '',
        SettingKeys.syncServerUrl: '',
        SettingKeys.lastSyncAtUtc: '',
      };

      for (final entry in defaultSettings.entries) {
        await db
            .into(db.settings)
            .insert(
              SettingsCompanion.insert(
                id: idGen.v4(),
                createdAt: now,
                updatedAt: now,
                key: entry.key,
                value: entry.value,
              ),
            );
      }

      // 2. Roles & Permissions
      await db
          .into(db.roles)
          .insert(
            RolesCompanion.insert(
              id: adminRoleId,
              createdAt: now,
              updatedAt: now,
              name: 'admin',
            ),
          );
      await db
          .into(db.roles)
          .insert(
            RolesCompanion.insert(
              id: managerRoleId,
              createdAt: now,
              updatedAt: now,
              name: 'manager',
            ),
          );
      await db
          .into(db.roles)
          .insert(
            RolesCompanion.insert(
              id: cashierRoleId,
              createdAt: now,
              updatedAt: now,
              name: 'cashier',
            ),
          );

      final rolePermissions = <String, List<String>>{
        adminRoleId: allPermissions,
        managerRoleId: const [
          'sell',
          'products.manage',
          'reports.view',
          'price.override',
          'discount.unlimited',
          'returns.approve',
          'customers.manage',
          'suppliers.manage',
          'stock.control',
          'shifts.manage',
        ],
        cashierRoleId: const ['sell', 'products.view', 'reports.basic'],
      };

      for (final entry in rolePermissions.entries) {
        for (final permission in entry.value) {
          await db
              .into(db.rolePermissions)
              .insert(
                RolePermissionsCompanion.insert(
                  id: idGen.v4(),
                  createdAt: now,
                  updatedAt: now,
                  roleId: entry.key,
                  permissionKey: permission,
                ),
              );
        }
      }

      // 3. Demo Users
      await db
          .into(db.users)
          .insert(
            UsersCompanion.insert(
              id: adminUserId,
              createdAt: now,
              updatedAt: now,
              name: 'Owner',
              pinHash: hashPin('1234'),
              roleId: adminRoleId,
            ),
          );
      await db
          .into(db.users)
          .insert(
            UsersCompanion.insert(
              id: cashierUserId,
              createdAt: now,
              updatedAt: now,
              name: 'Cashier 1',
              pinHash: hashPin('0000'),
              roleId: cashierRoleId,
            ),
          );

      // 4. Units
      final pieceUnitId = idGen.v4();
      final kgUnitId = idGen.v4();
      final boxUnitId = idGen.v4();
      final packUnitId = idGen.v4();

      final units = [
        (pieceUnitId, 'Piece', 'pc', false),
        (kgUnitId, 'Kilogram', 'kg', true),
        (boxUnitId, 'Box', 'box', false),
        (packUnitId, 'Pack', 'pack', false),
      ];
      for (final u in units) {
        await db
            .into(db.units)
            .insert(
              UnitsCompanion.insert(
                id: u.$1,
                createdAt: now,
                updatedAt: now,
                name: u.$2,
                normalizedName: normalizeProductName(u.$2),
                shortName: u.$3,
                isWeightBased: Value(u.$4),
              ),
            );
      }

      // 5. Categories
      final beveragesCatId = idGen.v4();
      final produceCatId = idGen.v4();
      final dairyCatId = idGen.v4();
      final bakeryCatId = idGen.v4();

      final categories = [
        (beveragesCatId, 'Beverages'),
        (produceCatId, 'Produce'),
        (dairyCatId, 'Dairy'),
        (bakeryCatId, 'Bakery'),
      ];
      for (final c in categories) {
        await db
            .into(db.categories)
            .insert(
              CategoriesCompanion.insert(
                id: c.$1,
                createdAt: now,
                updatedAt: now,
                name: c.$2,
                normalizedName: normalizeProductName(c.$2),
              ),
            );
      }

      // 6. Demo Supplier & Customer
      final supplierId = idGen.v4();
      await db
          .into(db.suppliers)
          .insert(
            SuppliersCompanion.insert(
              id: supplierId,
              createdAt: now,
              updatedAt: now,
              name: 'Valley Wholesale Co',
              normalizedName: normalizeProductName('Valley Wholesale Co'),
              phone: const Value('07509998877'),
            ),
          );
      await db
          .into(db.customers)
          .insert(
            CustomersCompanion.insert(
              id: idGen.v4(),
              createdAt: now,
              updatedAt: now,
              name: 'Karim Hasan',
              phone: '07501112233',
              creditLimit: const Value(50000),
            ),
          );

      // 7. Demo Grocery Products + Multiple Barcodes + Stock Movements
      final demoProducts = [
        (
          name: 'Cola 330ml',
          categoryId: beveragesCatId,
          unitId: pieceUnitId,
          sellPrice: 150,
          buyPrice: 90,
          stockMilli: 48000,
          barcodes: [
            ('5449000000996', 1000, 'Single'),
            ('5449000000997', 12000, 'Box of 12'),
          ],
        ),
        (
          name: 'Still Water 500ml',
          categoryId: beveragesCatId,
          unitId: pieceUnitId,
          sellPrice: 75,
          buyPrice: 40,
          stockMilli: 60000,
          barcodes: [('5449000011220', 1000, 'Single')],
        ),
        (
          name: 'Fresh Whole Milk 1L',
          categoryId: dairyCatId,
          unitId: pieceUnitId,
          sellPrice: 250,
          buyPrice: 180,
          stockMilli: 24000,
          barcodes: [('4901234567890', 1000, 'Single')],
        ),
        (
          name: 'Red Apples',
          categoryId: produceCatId,
          unitId: kgUnitId,
          sellPrice: 320,
          buyPrice: 210,
          stockMilli: 35000,
          barcodes: [('2000101000004', 1000, 'Scale PLU')],
        ),
        (
          name: 'Bananas',
          categoryId: produceCatId,
          unitId: kgUnitId,
          sellPrice: 240,
          buyPrice: 150,
          stockMilli: 28000,
          barcodes: [('2000102000001', 1000, 'Scale PLU')],
        ),
        (
          name: 'White Bread Loaf',
          categoryId: bakeryCatId,
          unitId: pieceUnitId,
          sellPrice: 175,
          buyPrice: 100,
          stockMilli: 20000,
          barcodes: [('8901002003004', 1000, 'Single')],
        ),
      ];

      for (final item in demoProducts) {
        final productId = idGen.v4();
        await db
            .into(db.products)
            .insert(
              ProductsCompanion.insert(
                id: productId,
                createdAt: now,
                updatedAt: now,
                name: item.name,
                normalizedName: normalizeProductName(item.name),
                categoryId: Value(item.categoryId),
                unitId: Value(item.unitId),
                preferredSupplierId: Value(supplierId),
                sellPrice: item.sellPrice,
                buyPrice: Value(item.buyPrice),
              ),
            );

        for (final bc in item.barcodes) {
          await db
              .into(db.productBarcodes)
              .insert(
                ProductBarcodesCompanion.insert(
                  id: idGen.v4(),
                  createdAt: now,
                  updatedAt: now,
                  productId: productId,
                  barcode: bc.$1,
                  packSizeMilli: Value(bc.$2),
                  label: Value(bc.$3),
                ),
              );
        }

        await db
            .into(db.stockMovements)
            .insert(
              StockMovementsCompanion.insert(
                id: idGen.v4(),
                createdAt: now,
                updatedAt: now,
                productId: productId,
                quantityChangeMilli: item.stockMilli,
                reason: 'adjustment',
                userId: const Value(adminUserId),
                note: const Value('Initial demo seed stock'),
              ),
            );
      }

      // 8. Audit Log entry for initial seed
      await db
          .into(db.auditLogs)
          .insert(
            AuditLogsCompanion.insert(
              id: idGen.v4(),
              createdAt: now,
              updatedAt: now,
              userId: const Value(adminUserId),
              action: 'seed.initialized',
              entityType: 'system',
              entityId: 'phase0',
              details: const Value('Initial demo catalog and settings seeded'),
            ),
          );
    });
  }
}
