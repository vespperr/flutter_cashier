import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/utils/normalization.dart';
import '../../products/domain/product_models.dart';

@immutable
class PurchaseLineInput {
  const PurchaseLineInput({
    required this.product,
    required this.quantityMilli,
    required this.unitCost,
  });

  final Product product;
  final int quantityMilli;
  final int unitCost;

  int get lineTotal => (unitCost * quantityMilli + 500) ~/ 1000;
}

sealed class SupplierSaveResult {
  const SupplierSaveResult();
}

class SupplierSaved extends SupplierSaveResult {
  const SupplierSaved(this.supplier);
  final Supplier supplier;
}

class DuplicateSupplier extends SupplierSaveResult {
  const DuplicateSupplier(this.existing);
  final Supplier existing;
}

class SuppliersRepository {
  SuppliersRepository(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  Stream<List<Supplier>> watchSuppliers() {
    return (_db.select(_db.suppliers)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .watch();
  }

  Future<SupplierSaveResult> saveSupplier({
    String? id,
    required String name,
    String? phone,
  }) async {
    final cleanName = cleanProductName(name);
    final normName = normalizeProductName(name);
    final cleanPhone = normalizeBarcode(phone);

    final byName =
        await (_db.select(_db.suppliers)
              ..where(
                (t) => t.normalizedName.equals(normName) & t.deletedAt.isNull(),
              )
              ..limit(1))
            .getSingleOrNull();
    if (byName != null && byName.id != id) {
      return DuplicateSupplier(byName);
    }

    if (cleanPhone != null) {
      final byPhone =
          await (_db.select(_db.suppliers)
                ..where(
                  (t) => t.phone.equals(cleanPhone) & t.deletedAt.isNull(),
                )
                ..limit(1))
              .getSingleOrNull();
      if (byPhone != null && byPhone.id != id) {
        return DuplicateSupplier(byPhone);
      }
    }

    final now = utcNow();
    late final String targetId;
    if (id == null) {
      targetId = _uuid.v4();
      await _db
          .into(_db.suppliers)
          .insert(
            SuppliersCompanion.insert(
              id: targetId,
              createdAt: now,
              updatedAt: now,
              name: cleanName,
              normalizedName: normName,
              phone: Value(cleanPhone),
            ),
          );
    } else {
      targetId = id;
      await (_db.update(_db.suppliers)..where((t) => t.id.equals(id))).write(
        SuppliersCompanion(
          name: Value(cleanName),
          normalizedName: Value(normName),
          phone: Value(cleanPhone),
          updatedAt: Value(now),
          isSynced: const Value(false),
        ),
      );
    }

    final saved = await (_db.select(
      _db.suppliers,
    )..where((t) => t.id.equals(targetId))).getSingle();
    return SupplierSaved(saved);
  }

  Future<Purchase> createPurchase({
    required String supplierId,
    required List<PurchaseLineInput> lines,
    required int paidAmount,
    String? note,
    String? userId,
  }) async {
    if (lines.isEmpty) {
      throw ArgumentError('Purchase must include at least one item.');
    }

    final totalAmount = lines.fold<int>(0, (s, l) => s + l.lineTotal);
    final clampedPaid = paidAmount < 0
        ? 0
        : (paidAmount > totalAmount ? totalAmount : paidAmount);
    final unpaid = totalAmount - clampedPaid;
    final status = unpaid == 0
        ? 'paid'
        : (clampedPaid == 0 ? 'credit' : 'partial');

    final now = utcNow();
    final purchaseId = _uuid.v4();

    await _db.transaction(() async {
      await _db
          .into(_db.purchases)
          .insert(
            PurchasesCompanion.insert(
              id: purchaseId,
              createdAt: now,
              updatedAt: now,
              supplierId: supplierId,
              userId: Value(userId),
              totalAmount: totalAmount,
              paidAmount: Value(clampedPaid),
              paymentStatus: status,
              note: Value(note),
            ),
          );

      for (final line in lines) {
        await _db
            .into(_db.purchaseItems)
            .insert(
              PurchaseItemsCompanion.insert(
                id: _uuid.v4(),
                createdAt: now,
                updatedAt: now,
                purchaseId: purchaseId,
                productId: line.product.id,
                productName: line.product.name,
                quantityMilli: line.quantityMilli,
                unitCost: line.unitCost,
                lineTotal: line.lineTotal,
              ),
            );

        // Increase stock via positive movement & update buy price.
        await _db
            .into(_db.stockMovements)
            .insert(
              StockMovementsCompanion.insert(
                id: _uuid.v4(),
                createdAt: now,
                updatedAt: now,
                productId: line.product.id,
                quantityChangeMilli: line.quantityMilli,
                reason: 'purchase',
                referenceId: Value(purchaseId),
                userId: Value(userId),
              ),
            );

        await (_db.update(
          _db.products,
        )..where((t) => t.id.equals(line.product.id))).write(
          ProductsCompanion(
            buyPrice: Value(line.unitCost),
            preferredSupplierId: Value(supplierId),
            updatedAt: Value(now),
            isSynced: const Value(false),
          ),
        );
      }

      if (unpaid > 0) {
        final supplier = await (_db.select(
          _db.suppliers,
        )..where((t) => t.id.equals(supplierId))).getSingle();
        await (_db.update(
          _db.suppliers,
        )..where((t) => t.id.equals(supplierId))).write(
          SuppliersCompanion(
            balance: Value(supplier.balance + unpaid),
            updatedAt: Value(now),
            isSynced: const Value(false),
          ),
        );
      }

      await _db
          .into(_db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              id: _uuid.v4(),
              createdAt: now,
              updatedAt: now,
              entityType: 'purchase',
              entityId: purchaseId,
              operation: 'upsert',
              payloadJson: jsonEncode({
                'id': purchaseId,
                'supplierId': supplierId,
                'totalAmount': totalAmount,
              }),
            ),
          );
    });

    return (_db.select(
      _db.purchases,
    )..where((t) => t.id.equals(purchaseId))).getSingle();
  }

  Future<void> recordSupplierPayment({
    required String supplierId,
    required int amount,
    required String method,
    String? userId,
  }) async {
    if (amount <= 0) return;
    final now = utcNow();
    await _db.transaction(() async {
      final s = await (_db.select(
        _db.suppliers,
      )..where((t) => t.id.equals(supplierId))).getSingle();
      final next = s.balance - amount;
      await (_db.update(
        _db.suppliers,
      )..where((t) => t.id.equals(supplierId))).write(
        SuppliersCompanion(
          balance: Value(next < 0 ? 0 : next),
          updatedAt: Value(now),
          isSynced: const Value(false),
        ),
      );
      await _db
          .into(_db.supplierPayments)
          .insert(
            SupplierPaymentsCompanion.insert(
              id: _uuid.v4(),
              createdAt: now,
              updatedAt: now,
              supplierId: supplierId,
              userId: Value(userId),
              amount: amount,
              method: method,
            ),
          );
    });
  }

  Future<Map<String, List<ProductListItem>>> getLowStockGroupedBySupplier(
    List<ProductListItem> allProducts,
  ) async {
    final suppliers = await (_db.select(
      _db.suppliers,
    )..where((t) => t.deletedAt.isNull())).get();
    final supplierNames = {for (final s in suppliers) s.id: s.name};

    final grouped = <String, List<ProductListItem>>{};
    for (final item in allProducts) {
      if (!item.isLowStock) continue;
      final sName = item.product.preferredSupplierId != null
          ? (supplierNames[item.product.preferredSupplierId!] ?? 'Unassigned')
          : 'Unassigned';
      grouped.putIfAbsent(sName, () => []).add(item);
    }
    return grouped;
  }
}

final suppliersRepositoryProvider = Provider<SuppliersRepository>((ref) {
  return SuppliersRepository(ref.watch(appDatabaseProvider));
});
