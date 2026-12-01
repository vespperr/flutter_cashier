import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/utils/normalization.dart';

@immutable
class ReturnableSaleLine {
  const ReturnableSaleLine({
    required this.saleItem,
    required this.alreadyReturnedMilli,
  });

  final SaleItem saleItem;
  final int alreadyReturnedMilli;

  int get remainingMilli => saleItem.quantityMilli - alreadyReturnedMilli;
}

@immutable
class ReturnableSale {
  const ReturnableSale({required this.sale, required this.lines});

  final Sale sale;
  final List<ReturnableSaleLine> lines;
}

@immutable
class ReturnLineInput {
  const ReturnLineInput({
    required this.saleItem,
    required this.quantityMilli,
    required this.refundAmount,
  });

  final SaleItem saleItem;
  final int quantityMilli;
  final int refundAmount;
}

class ReturnsRepository {
  ReturnsRepository(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  Future<ReturnableSale?> findSaleByReceiptOrId(String rawQuery) async {
    final q = rawQuery.trim();
    if (q.isEmpty) return null;

    final sale =
        await (_db.select(_db.sales)
              ..where(
                (t) =>
                    (t.receiptNumber.equals(q) | t.id.equals(q)) &
                    t.deletedAt.isNull(),
              )
              ..limit(1))
            .getSingleOrNull();
    if (sale == null) return null;

    final items = await (_db.select(
      _db.saleItems,
    )..where((t) => t.saleId.equals(sale.id) & t.deletedAt.isNull())).get();

    final prevReturns =
        await (_db.select(_db.saleReturns)..where(
              (t) => t.originalSaleId.equals(sale.id) & t.deletedAt.isNull(),
            ))
            .get();
    final returnIds = prevReturns.map((r) => r.id).toList();

    final returnedByItem = <String, int>{};
    if (returnIds.isNotEmpty) {
      final retItems = await (_db.select(
        _db.saleReturnItems,
      )..where((t) => t.returnId.isIn(returnIds) & t.deletedAt.isNull())).get();
      for (final ri in retItems) {
        returnedByItem[ri.saleItemId] =
            (returnedByItem[ri.saleItemId] ?? 0) + ri.quantityMilli;
      }
    }

    return ReturnableSale(
      sale: sale,
      lines: [
        for (final item in items)
          ReturnableSaleLine(
            saleItem: item,
            alreadyReturnedMilli: returnedByItem[item.id] ?? 0,
          ),
      ],
    );
  }

  Future<SaleReturn> processReturn({
    required Sale originalSale,
    required List<ReturnLineInput> lines,
    required String refundMethod,
    String? reason,
    String? userId,
    String? approvedByUserId,
  }) async {
    final activeLines = lines
        .where((l) => l.quantityMilli > 0)
        .toList(growable: false);
    if (activeLines.isEmpty) {
      throw ArgumentError('Select at least one item to return.');
    }

    final totalRefund = activeLines.fold<int>(
      0,
      (sum, l) => sum + l.refundAmount,
    );
    final now = utcNow();
    final returnId = _uuid.v4();

    await _db.transaction(() async {
      await _db
          .into(_db.saleReturns)
          .insert(
            SaleReturnsCompanion.insert(
              id: returnId,
              createdAt: now,
              updatedAt: now,
              originalSaleId: originalSale.id,
              userId: Value(userId),
              approvedByUserId: Value(approvedByUserId),
              refundMethod: refundMethod,
              totalRefund: totalRefund,
              reason: Value(
                reason?.trim().isEmpty == true ? null : reason?.trim(),
              ),
            ),
          );

      for (final line in activeLines) {
        await _db
            .into(_db.saleReturnItems)
            .insert(
              SaleReturnItemsCompanion.insert(
                id: _uuid.v4(),
                createdAt: now,
                updatedAt: now,
                returnId: returnId,
                saleItemId: line.saleItem.id,
                productId: line.saleItem.productId,
                quantityMilli: line.quantityMilli,
                refundAmount: line.refundAmount,
              ),
            );

        await _db
            .into(_db.stockMovements)
            .insert(
              StockMovementsCompanion.insert(
                id: _uuid.v4(),
                createdAt: now,
                updatedAt: now,
                productId: line.saleItem.productId,
                quantityChangeMilli: line.quantityMilli,
                reason: 'return',
                referenceId: Value(returnId),
                userId: Value(userId),
                note: Value(reason),
              ),
            );
      }

      if (refundMethod == 'credit' && originalSale.customerId != null) {
        final cust =
            await (_db.select(_db.customers)
                  ..where((t) => t.id.equals(originalSale.customerId!))
                  ..limit(1))
                .getSingleOrNull();
        if (cust != null) {
          final nextBal = cust.balance - totalRefund;
          await (_db.update(
            _db.customers,
          )..where((t) => t.id.equals(cust.id))).write(
            CustomersCompanion(
              balance: Value(nextBal < 0 ? 0 : nextBal),
              updatedAt: Value(now),
              isSynced: const Value(false),
            ),
          );
          await _db
              .into(_db.customerPayments)
              .insert(
                CustomerPaymentsCompanion.insert(
                  id: _uuid.v4(),
                  createdAt: now,
                  updatedAt: now,
                  customerId: cust.id,
                  saleId: Value(originalSale.id),
                  userId: Value(userId),
                  amount: totalRefund,
                  method: 'credit_refund',
                  note: Value(reason),
                ),
              );
        }
      }

      await _db
          .into(_db.auditLogs)
          .insert(
            AuditLogsCompanion.insert(
              id: _uuid.v4(),
              createdAt: now,
              updatedAt: now,
              userId: Value(userId),
              action: 'sale.returned',
              entityType: 'sale',
              entityId: originalSale.id,
              details: Value(
                'returnId=$returnId; refund=$totalRefund; method=$refundMethod; approvedBy=$approvedByUserId',
              ),
            ),
          );

      await _db
          .into(_db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              id: _uuid.v4(),
              createdAt: now,
              updatedAt: now,
              entityType: 'sale_return',
              entityId: returnId,
              operation: 'upsert',
              payloadJson: jsonEncode({
                'id': returnId,
                'originalSaleId': originalSale.id,
                'totalRefund': totalRefund,
                'refundMethod': refundMethod,
              }),
            ),
          );
    });

    return (_db.select(
      _db.saleReturns,
    )..where((t) => t.id.equals(returnId))).getSingle();
  }
}

final returnsRepositoryProvider = Provider<ReturnsRepository>((ref) {
  return ReturnsRepository(ref.watch(appDatabaseProvider));
});
