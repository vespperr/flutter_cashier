import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/utils/normalization.dart';

@immutable
class CustomerStatementEntry {
  const CustomerStatementEntry({
    required this.timestampUtc,
    required this.description,
    required this.amountDelta,
  });

  final DateTime timestampUtc;
  final String description;

  /// Positive increases debt (credit sale), negative reduces debt (payment).
  final int amountDelta;
}

sealed class CustomerSaveResult {
  const CustomerSaveResult();
}

class CustomerSaved extends CustomerSaveResult {
  const CustomerSaved(this.customer);
  final Customer customer;
}

class DuplicateCustomerPhone extends CustomerSaveResult {
  const DuplicateCustomerPhone(this.existing);
  final Customer existing;
}

class CustomersRepository {
  CustomersRepository(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  Stream<List<Customer>> watchCustomers({
    String query = '',
    bool owesOnly = false,
  }) {
    final norm = normalizeProductName(query);
    return (_db.select(_db.customers)
          ..where((t) {
            Expression<bool> expr = t.deletedAt.isNull();
            if (owesOnly) {
              expr = expr & t.balance.isBiggerThanValue(0);
            }
            return expr;
          })
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .watch()
        .map((rows) {
          if (norm.isEmpty) return rows;
          return rows
              .where(
                (c) =>
                    c.name.toLowerCase().contains(norm) ||
                    c.phone.toLowerCase().contains(norm),
              )
              .toList();
        });
  }

  Future<CustomerSaveResult> saveCustomer({
    String? id,
    required String name,
    required String phone,
    int creditLimit = 0,
  }) async {
    final cleanName = cleanProductName(name);
    final cleanPhone = normalizeBarcode(phone) ?? '';
    final existing =
        await (_db.select(_db.customers)
              ..where((t) => t.phone.equals(cleanPhone) & t.deletedAt.isNull())
              ..limit(1))
            .getSingleOrNull();
    if (existing != null && existing.id != id) {
      return DuplicateCustomerPhone(existing);
    }

    final now = utcNow();
    late final String targetId;
    if (id == null) {
      targetId = _uuid.v4();
      await _db
          .into(_db.customers)
          .insert(
            CustomersCompanion.insert(
              id: targetId,
              createdAt: now,
              updatedAt: now,
              name: cleanName,
              phone: cleanPhone,
              creditLimit: Value(creditLimit),
            ),
          );
    } else {
      targetId = id;
      await (_db.update(_db.customers)..where((t) => t.id.equals(id))).write(
        CustomersCompanion(
          name: Value(cleanName),
          phone: Value(cleanPhone),
          creditLimit: Value(creditLimit),
          updatedAt: Value(now),
          isSynced: const Value(false),
        ),
      );
    }

    final saved = await (_db.select(
      _db.customers,
    )..where((t) => t.id.equals(targetId))).getSingle();
    return CustomerSaved(saved);
  }

  Future<void> recordPayment({
    required String customerId,
    required int amount,
    required String method,
    String? note,
    String? userId,
  }) async {
    if (amount <= 0) throw ArgumentError('Payment amount must be positive.');
    final now = utcNow();
    final payId = _uuid.v4();

    await _db.transaction(() async {
      final cust = await (_db.select(
        _db.customers,
      )..where((t) => t.id.equals(customerId))).getSingle();
      final nextBal = cust.balance - amount;
      await (_db.update(
        _db.customers,
      )..where((t) => t.id.equals(customerId))).write(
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
              id: payId,
              createdAt: now,
              updatedAt: now,
              customerId: customerId,
              userId: Value(userId),
              amount: amount,
              method: method,
              note: Value(note),
            ),
          );

      await _db
          .into(_db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              id: _uuid.v4(),
              createdAt: now,
              updatedAt: now,
              entityType: 'customer_payment',
              entityId: payId,
              operation: 'upsert',
              payloadJson: jsonEncode({
                'id': payId,
                'customerId': customerId,
                'amount': amount,
                'method': method,
              }),
            ),
          );
    });
  }

  Future<List<CustomerStatementEntry>> getStatement(String customerId) async {
    final sales =
        await (_db.select(_db.sales)..where(
              (t) => t.customerId.equals(customerId) & t.deletedAt.isNull(),
            ))
            .get();
    final saleIds = sales.map((s) => s.id).toList();
    final saleMap = {for (final s in sales) s.id: s};

    final entries = <CustomerStatementEntry>[];
    if (saleIds.isNotEmpty) {
      final creditPayments =
          await (_db.select(_db.salePayments)..where(
                (t) =>
                    t.saleId.isIn(saleIds) &
                    t.method.equals('credit') &
                    t.deletedAt.isNull(),
              ))
              .get();
      for (final sp in creditPayments) {
        final sale = saleMap[sp.saleId];
        if (sale != null) {
          entries.add(
            CustomerStatementEntry(
              timestampUtc: sale.createdAt,
              description: 'Credit ${sale.receiptNumber}',
              amountDelta: sp.amount,
            ),
          );
        }
      }
    }

    final payments =
        await (_db.select(_db.customerPayments)..where(
              (t) => t.customerId.equals(customerId) & t.deletedAt.isNull(),
            ))
            .get();
    for (final p in payments) {
      entries.add(
        CustomerStatementEntry(
          timestampUtc: p.createdAt,
          description: 'Payment (${p.method})',
          amountDelta: -p.amount,
        ),
      );
    }

    entries.sort((a, b) => a.timestampUtc.compareTo(b.timestampUtc));
    return entries;
  }
}

final customersRepositoryProvider = Provider<CustomersRepository>((ref) {
  return CustomersRepository(ref.watch(appDatabaseProvider));
});
