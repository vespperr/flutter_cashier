import 'package:drift/drift.dart';

import 'converters.dart';

/// Required audit, soft-delete, and sync columns on every database table.
mixin SyncableTable on Table {
  TextColumn get id => text()();
  IntColumn get createdAt => integer().map(const UtcDateTimeConverter())();
  IntColumn get updatedAt => integer().map(const UtcDateTimeConverter())();
  IntColumn get deletedAt =>
      integer().map(const UtcDateTimeConverter()).nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('SettingEntry')
class Settings extends Table with SyncableTable {
  TextColumn get key => text().unique()();
  TextColumn get value => text()();
}

@DataClassName('Role')
class Roles extends Table with SyncableTable {
  TextColumn get name => text().unique()();
}

@DataClassName('RolePermission')
class RolePermissions extends Table with SyncableTable {
  TextColumn get roleId =>
      text().references(Roles, #id, onDelete: KeyAction.cascade)();
  TextColumn get permissionKey => text()();
}

@DataClassName('User')
class Users extends Table with SyncableTable {
  TextColumn get name => text()();
  TextColumn get pinHash => text()();
  TextColumn get roleId => text().references(Roles, #id)();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
}

@DataClassName('Category')
class Categories extends Table with SyncableTable {
  TextColumn get name => text()();
  TextColumn get normalizedName => text()();
}

@DataClassName('Unit')
class Units extends Table with SyncableTable {
  TextColumn get name => text()();
  TextColumn get normalizedName => text().unique()();
  TextColumn get shortName => text()();
  BoolColumn get isWeightBased =>
      boolean().withDefault(const Constant(false))();
}

@DataClassName('Supplier')
class Suppliers extends Table with SyncableTable {
  TextColumn get name => text()();
  TextColumn get normalizedName => text().unique()();
  TextColumn get phone => text().nullable().unique()();
  IntColumn get balance => integer().withDefault(const Constant(0))();
}

@DataClassName('Product')
class Products extends Table with SyncableTable {
  TextColumn get name => text()();
  TextColumn get normalizedName => text()();
  TextColumn get categoryId => text().nullable().references(
    Categories,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get unitId =>
      text().nullable().references(Units, #id, onDelete: KeyAction.setNull)();
  TextColumn get preferredSupplierId => text().nullable().references(
    Suppliers,
    #id,
    onDelete: KeyAction.setNull,
  )();
  IntColumn get sellPrice => integer()();
  IntColumn get buyPrice => integer().nullable()();
  IntColumn get taxRateBps => integer().withDefault(const Constant(0))();
  IntColumn get minStockMilli => integer().withDefault(const Constant(5000))();
  TextColumn get batchNumber => text().nullable()();
  IntColumn get expiryDate =>
      integer().map(const UtcDateTimeConverter()).nullable()();
  TextColumn get imagePath => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
}

@DataClassName('ProductBarcode')
class ProductBarcodes extends Table with SyncableTable {
  TextColumn get productId =>
      text().references(Products, #id, onDelete: KeyAction.cascade)();
  TextColumn get barcode => text()();
  IntColumn get packSizeMilli => integer().withDefault(const Constant(1000))();
  TextColumn get label => text().nullable()();
}

@DataClassName('Customer')
class Customers extends Table with SyncableTable {
  TextColumn get name => text()();
  TextColumn get phone => text().unique()();
  IntColumn get creditLimit => integer().withDefault(const Constant(0))();
  IntColumn get balance => integer().withDefault(const Constant(0))();
}

@DataClassName('Shift')
class Shifts extends Table with SyncableTable {
  TextColumn get userId =>
      text().nullable().references(Users, #id, onDelete: KeyAction.setNull)();
  IntColumn get openedAt => integer().map(const UtcDateTimeConverter())();
  IntColumn get closedAt =>
      integer().map(const UtcDateTimeConverter()).nullable()();
  IntColumn get startingCash => integer()();
  IntColumn get expectedCash => integer().nullable()();
  IntColumn get countedCash => integer().nullable()();
  IntColumn get difference => integer().nullable()();
  TextColumn get status => text().withDefault(const Constant('open'))();
}

@DataClassName('CashMovement')
class CashMovements extends Table with SyncableTable {
  TextColumn get shiftId =>
      text().references(Shifts, #id, onDelete: KeyAction.cascade)();
  TextColumn get userId =>
      text().nullable().references(Users, #id, onDelete: KeyAction.setNull)();
  IntColumn get amountDelta => integer()();
  TextColumn get reason => text()();
}

@DataClassName('Sale')
class Sales extends Table with SyncableTable {
  TextColumn get receiptNumber => text().unique()();
  TextColumn get deviceId => text()();
  TextColumn get shiftId =>
      text().nullable().references(Shifts, #id, onDelete: KeyAction.setNull)();
  TextColumn get userId =>
      text().nullable().references(Users, #id, onDelete: KeyAction.setNull)();
  TextColumn get customerId => text().nullable().references(
    Customers,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get status => text().withDefault(const Constant('completed'))();
  TextColumn get paymentMethod => text()();
  IntColumn get subtotalAmount => integer()();
  IntColumn get discountAmount => integer().withDefault(const Constant(0))();
  IntColumn get taxAmount => integer().withDefault(const Constant(0))();
  IntColumn get totalAmount => integer()();
  IntColumn get paidAmount => integer().withDefault(const Constant(0))();
  IntColumn get changeAmount => integer().withDefault(const Constant(0))();
  TextColumn get note => text().nullable()();
  IntColumn get completedAt =>
      integer().map(const UtcDateTimeConverter()).nullable()();
}

@DataClassName('SaleItem')
class SaleItems extends Table with SyncableTable {
  TextColumn get saleId =>
      text().references(Sales, #id, onDelete: KeyAction.cascade)();
  TextColumn get productId =>
      text().references(Products, #id, onDelete: KeyAction.restrict)();
  TextColumn get productName => text()();
  TextColumn get barcode => text().nullable()();
  IntColumn get quantityMilli => integer()();
  IntColumn get unitPrice => integer()();
  IntColumn get buyPrice => integer().nullable()();
  IntColumn get discountAmount => integer().withDefault(const Constant(0))();
  IntColumn get taxAmount => integer().withDefault(const Constant(0))();
  IntColumn get lineTotal => integer()();
}

@DataClassName('SalePayment')
class SalePayments extends Table with SyncableTable {
  TextColumn get saleId =>
      text().references(Sales, #id, onDelete: KeyAction.cascade)();
  TextColumn get method => text()();
  IntColumn get amount => integer()();
}

@DataClassName('SaleReturn')
class SaleReturns extends Table with SyncableTable {
  TextColumn get originalSaleId =>
      text().references(Sales, #id, onDelete: KeyAction.restrict)();
  TextColumn get userId =>
      text().nullable().references(Users, #id, onDelete: KeyAction.setNull)();
  TextColumn get approvedByUserId =>
      text().nullable().references(Users, #id, onDelete: KeyAction.setNull)();
  TextColumn get refundMethod => text()();
  IntColumn get totalRefund => integer()();
  TextColumn get reason => text().nullable()();
}

@DataClassName('SaleReturnItem')
class SaleReturnItems extends Table with SyncableTable {
  TextColumn get returnId =>
      text().references(SaleReturns, #id, onDelete: KeyAction.cascade)();
  TextColumn get saleItemId =>
      text().references(SaleItems, #id, onDelete: KeyAction.restrict)();
  TextColumn get productId =>
      text().references(Products, #id, onDelete: KeyAction.restrict)();
  IntColumn get quantityMilli => integer()();
  IntColumn get refundAmount => integer()();
}

@DataClassName('CustomerPayment')
class CustomerPayments extends Table with SyncableTable {
  TextColumn get customerId =>
      text().references(Customers, #id, onDelete: KeyAction.restrict)();
  TextColumn get saleId =>
      text().nullable().references(Sales, #id, onDelete: KeyAction.setNull)();
  TextColumn get userId =>
      text().nullable().references(Users, #id, onDelete: KeyAction.setNull)();
  IntColumn get amount => integer()();
  TextColumn get method => text()();
  TextColumn get note => text().nullable()();
}

@DataClassName('Purchase')
class Purchases extends Table with SyncableTable {
  TextColumn get supplierId =>
      text().references(Suppliers, #id, onDelete: KeyAction.restrict)();
  TextColumn get userId =>
      text().nullable().references(Users, #id, onDelete: KeyAction.setNull)();
  IntColumn get totalAmount => integer()();
  IntColumn get paidAmount => integer().withDefault(const Constant(0))();
  TextColumn get paymentStatus => text()();
  TextColumn get note => text().nullable()();
}

@DataClassName('PurchaseItem')
class PurchaseItems extends Table with SyncableTable {
  TextColumn get purchaseId =>
      text().references(Purchases, #id, onDelete: KeyAction.cascade)();
  TextColumn get productId =>
      text().references(Products, #id, onDelete: KeyAction.restrict)();
  TextColumn get productName => text()();
  IntColumn get quantityMilli => integer()();
  IntColumn get unitCost => integer()();
  IntColumn get lineTotal => integer()();
}

@DataClassName('SupplierPayment')
class SupplierPayments extends Table with SyncableTable {
  TextColumn get supplierId =>
      text().references(Suppliers, #id, onDelete: KeyAction.restrict)();
  TextColumn get purchaseId => text().nullable().references(
    Purchases,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get userId =>
      text().nullable().references(Users, #id, onDelete: KeyAction.setNull)();
  IntColumn get amount => integer()();
  TextColumn get method => text()();
  TextColumn get note => text().nullable()();
}

@DataClassName('StockMovement')
class StockMovements extends Table with SyncableTable {
  TextColumn get productId =>
      text().references(Products, #id, onDelete: KeyAction.restrict)();
  IntColumn get quantityChangeMilli => integer()();
  TextColumn get reason => text()();
  TextColumn get referenceId => text().nullable()();
  TextColumn get userId =>
      text().nullable().references(Users, #id, onDelete: KeyAction.setNull)();
  TextColumn get note => text().nullable()();
}

@DataClassName('AuditLog')
class AuditLogs extends Table with SyncableTable {
  TextColumn get userId =>
      text().nullable().references(Users, #id, onDelete: KeyAction.setNull)();
  TextColumn get action => text()();
  TextColumn get entityType => text()();
  TextColumn get entityId => text()();
  TextColumn get details => text().nullable()();
}

@DataClassName('SyncOutboxEntry')
class SyncOutbox extends Table with SyncableTable {
  TextColumn get entityType => text()();
  TextColumn get entityId => text()();
  TextColumn get operation => text()();
  TextColumn get payloadJson => text()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();
  IntColumn get nextRetryAt =>
      integer().map(const UtcDateTimeConverter()).nullable()();
  IntColumn get syncedAt =>
      integer().map(const UtcDateTimeConverter()).nullable()();
}
