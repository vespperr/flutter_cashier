import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/seed_data.dart';
import '../../../core/printing/esc_pos_receipt_builder.dart';
import '../../../core/utils/normalization.dart';
import '../domain/cart_models.dart';

@immutable
class PaymentAllocation {
  const PaymentAllocation({required this.method, required this.amount});

  /// `'cash'`, `'card'`, or `'credit'`.
  final String method;
  final int amount;
}

class SalesRepository {
  SalesRepository(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  Future<ReceiptPayload> completeSale({
    required String saleId,
    required CartState cart,
    required List<PaymentAllocation> payments,
    String? userId,
  }) async {
    if (cart.lines.isEmpty) {
      throw ArgumentError('Cannot complete an empty cart.');
    }

    final seenIds = <String>{};
    for (final line in cart.lines) {
      if (line.quantityMilli <= 0) {
        throw ArgumentError('Quantity must be positive.');
      }
      if (!seenIds.add(line.product.id)) {
        throw StateError('Duplicate product line in cart: ${line.product.id}');
      }
    }

    final totalAmount = cart.totalAmount;
    final cleanPayments = payments
        .where((p) => p.amount > 0)
        .toList(growable: false);
    final totalTendered = cleanPayments.fold<int>(0, (s, p) => s + p.amount);

    if (totalAmount > 0 && totalTendered < totalAmount) {
      throw ArgumentError('Payment does not cover total amount.');
    }

    final creditSum = cleanPayments
        .where((p) => p.method == 'credit')
        .fold<int>(0, (s, p) => s + p.amount);
    if (creditSum > 0 && cart.attachedCustomer == null) {
      throw StateError('Customer is required for credit payment.');
    }

    final cashSum = cleanPayments
        .where((p) => p.method == 'cash')
        .fold<int>(0, (s, p) => s + p.amount);
    final nonCashSum = totalTendered - cashSum;
    final remainingAfterNonCash = totalAmount > nonCashSum
        ? totalAmount - nonCashSum
        : 0;
    final changeAmount = cashSum > remainingAfterNonCash
        ? cashSum - remainingAfterNonCash
        : 0;

    final distinctMethods = cleanPayments.map((p) => p.method).toSet();
    final summaryMethod = distinctMethods.isEmpty
        ? 'cash'
        : (distinctMethods.length == 1 ? distinctMethods.first : 'split');

    return _db.transaction(() async {
      final dup =
          await (_db.select(_db.sales)
                ..where((t) => t.id.equals(saleId))
                ..limit(1))
              .getSingleOrNull();
      if (dup != null) {
        throw StateError('Duplicate sale UUID: $saleId');
      }

      if (creditSum > 0 && cart.attachedCustomer != null) {
        final customer =
            await (_db.select(_db.customers)
                  ..where((t) => t.id.equals(cart.attachedCustomer!.id))
                  ..limit(1))
                .getSingle();
        if (customer.creditLimit > 0 &&
            customer.balance + creditSum > customer.creditLimit) {
          throw StateError('Customer credit limit exceeded.');
        }
        await (_db.update(
          _db.customers,
        )..where((t) => t.id.equals(customer.id))).write(
          CustomersCompanion(
            balance: Value(customer.balance + creditSum),
            updatedAt: Value(utcNow()),
            isSynced: const Value(false),
          ),
        );
      }

      final now = utcNow();
      final deviceId = await _getSetting(SettingKeys.deviceId) ?? 'POS';
      final nextSeq = await _nextReceiptSequence(now);
      final devPrefix = deviceId
          .replaceAll('-', '')
          .substring(0, deviceId.replaceAll('-', '').length >= 4 ? 4 : 1)
          .toUpperCase();
      final receiptNumber = '$devPrefix-${nextSeq.toString().padLeft(6, '0')}';

      final openShift =
          await (_db.select(_db.shifts)
                ..where((t) => t.status.equals('open') & t.deletedAt.isNull())
                ..orderBy([(t) => OrderingTerm.desc(t.openedAt)])
                ..limit(1))
              .getSingleOrNull();

      await _db
          .into(_db.sales)
          .insert(
            SalesCompanion.insert(
              id: saleId,
              createdAt: now,
              updatedAt: now,
              receiptNumber: receiptNumber,
              deviceId: deviceId,
              shiftId: Value(openShift?.id),
              userId: Value(userId),
              customerId: Value(cart.attachedCustomer?.id),
              status: const Value('completed'),
              paymentMethod: summaryMethod,
              subtotalAmount: cart.subtotalAmount,
              discountAmount: Value(cart.saleDiscountAmount),
              taxAmount: Value(cart.taxAmount),
              totalAmount: totalAmount,
              paidAmount: Value(totalTendered),
              changeAmount: Value(changeAmount),
              note: Value(cart.note.trim().isEmpty ? null : cart.note.trim()),
              completedAt: Value(now),
            ),
          );

      final insertedItems = <SaleItem>[];
      for (final line in cart.lines) {
        final itemId = _uuid.v4();
        await _db
            .into(_db.saleItems)
            .insert(
              SaleItemsCompanion.insert(
                id: itemId,
                createdAt: now,
                updatedAt: now,
                saleId: saleId,
                productId: line.product.id,
                productName: line.product.name,
                barcode: Value(line.barcode),
                quantityMilli: line.quantityMilli,
                unitPrice: line.unitSellPrice,
                buyPrice: Value(line.product.buyPrice),
                discountAmount: Value(line.lineDiscountAmount),
                taxAmount: Value(line.lineTaxAmount),
                lineTotal: line.lineTotal,
              ),
            );
        final savedItem = await (_db.select(
          _db.saleItems,
        )..where((t) => t.id.equals(itemId))).getSingle();
        insertedItems.add(savedItem);

        // Deduct stock by inserting negative movement.
        await _db
            .into(_db.stockMovements)
            .insert(
              StockMovementsCompanion.insert(
                id: _uuid.v4(),
                createdAt: now,
                updatedAt: now,
                productId: line.product.id,
                quantityChangeMilli: -line.quantityMilli,
                reason: 'sale',
                referenceId: Value(saleId),
                userId: Value(userId),
              ),
            );

        if (line.unitSellPrice != line.originalSellPrice) {
          await _writeAudit(
            userId: userId,
            action: 'sell.price_override',
            entityType: 'sale_item',
            entityId: itemId,
            details:
                'product=${line.product.id}; ${line.originalSellPrice}->${line.unitSellPrice}',
            now: now,
          );
        }
      }

      final insertedPayments = <SalePayment>[];
      final effectivePayments = cleanPayments.isEmpty
          ? [const PaymentAllocation(method: 'cash', amount: 0)]
          : cleanPayments;
      for (final p in effectivePayments) {
        final payId = _uuid.v4();
        await _db
            .into(_db.salePayments)
            .insert(
              SalePaymentsCompanion.insert(
                id: payId,
                createdAt: now,
                updatedAt: now,
                saleId: saleId,
                method: p.method,
                amount: p.amount,
              ),
            );
        insertedPayments.add(
          await (_db.select(
            _db.salePayments,
          )..where((t) => t.id.equals(payId))).getSingle(),
        );
      }

      if (cart.saleDiscountAmount > 0) {
        await _writeAudit(
          userId: userId,
          action: 'sell.discount_applied',
          entityType: 'sale',
          entityId: saleId,
          details: 'discount=${cart.saleDiscountAmount}',
          now: now,
        );
      }

      await _db
          .into(_db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              id: _uuid.v4(),
              createdAt: now,
              updatedAt: now,
              entityType: 'sale',
              entityId: saleId,
              operation: 'upsert',
              payloadJson: jsonEncode({
                'id': saleId,
                'receiptNumber': receiptNumber,
                'totalAmount': totalAmount,
                'completedAt': now.toIso8601String(),
                'itemsCount': insertedItems.length,
              }),
            ),
          );

      final savedSale = await (_db.select(
        _db.sales,
      )..where((t) => t.id.equals(saleId))).getSingle();

      return ReceiptPayload(
        sale: savedSale,
        items: insertedItems,
        payments: insertedPayments,
      );
    });
  }

  Future<void> logVoidCart({required CartState cart, String? userId}) async {
    if (cart.isEmpty) return;
    final now = utcNow();
    await _writeAudit(
      userId: userId,
      action: 'sell.cart_voided',
      entityType: 'cart',
      entityId: _uuid.v4(),
      details: 'lines=${cart.lines.length}; total=${cart.totalAmount}',
      now: now,
    );
  }

  Future<String?> _getSetting(String key) async {
    final row =
        await (_db.select(_db.settings)
              ..where((t) => t.key.equals(key) & t.deletedAt.isNull())
              ..limit(1))
            .getSingleOrNull();
    return row?.value;
  }

  Future<int> _nextReceiptSequence(DateTime now) async {
    final row =
        await (_db.select(_db.settings)
              ..where((t) => t.key.equals(SettingKeys.receiptCounter))
              ..limit(1))
            .getSingleOrNull();
    final next = (int.tryParse(row?.value ?? '0') ?? 0) + 1;
    if (row == null) {
      await _db
          .into(_db.settings)
          .insert(
            SettingsCompanion.insert(
              id: _uuid.v4(),
              createdAt: now,
              updatedAt: now,
              key: SettingKeys.receiptCounter,
              value: '$next',
            ),
          );
    } else {
      await (_db.update(_db.settings)..where((t) => t.id.equals(row.id))).write(
        SettingsCompanion(
          value: Value('$next'),
          updatedAt: Value(now),
          isSynced: const Value(false),
        ),
      );
    }
    return next;
  }

  Future<void> _writeAudit({
    required String? userId,
    required String action,
    required String entityType,
    required String entityId,
    required String details,
    required DateTime now,
  }) {
    return _db
        .into(_db.auditLogs)
        .insert(
          AuditLogsCompanion.insert(
            id: _uuid.v4(),
            createdAt: now,
            updatedAt: now,
            userId: Value(userId),
            action: action,
            entityType: entityType,
            entityId: entityId,
            details: Value(details),
          ),
        );
  }
}
