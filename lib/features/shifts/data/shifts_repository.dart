import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/normalization.dart';

@immutable
class ShiftSummary {
  const ShiftSummary({
    required this.shift,
    required this.cashSales,
    required this.cardSales,
    required this.creditSales,
    required this.cashRefunds,
    required this.cashIn,
    required this.cashOut,
    required this.salesCount,
    required this.movements,
  });

  final Shift shift;
  final int cashSales;
  final int cardSales;
  final int creditSales;
  final int cashRefunds;
  final int cashIn;
  final int cashOut;
  final int salesCount;
  final List<CashMovement> movements;

  int get expectedCash =>
      shift.startingCash + cashSales - cashRefunds + cashIn - cashOut;

  int get totalSales => cashSales + cardSales + creditSales;

  List<String> buildZReportLines() {
    return [
      'Opened: ${shift.openedAt.toLocal().toString().substring(0, 16)}',
      if (shift.closedAt != null)
        'Closed: ${shift.closedAt!.toLocal().toString().substring(0, 16)}',
      'Sales count: $salesCount',
      'Opening cash: ${Money.format(shift.startingCash)}',
      'Cash sales:   ${Money.format(cashSales)}',
      'Card sales:   ${Money.format(cardSales)}',
      'Credit sales: ${Money.format(creditSales)}',
      'Cash refunds: -${Money.format(cashRefunds)}',
      'Cash in:      +${Money.format(cashIn)}',
      'Cash out:     -${Money.format(cashOut)}',
      'Expected cash:${Money.format(expectedCash)}',
      if (shift.countedCash != null) ...[
        'Counted cash: ${Money.format(shift.countedCash!)}',
        'Variance:     ${Money.format(shift.countedCash! - expectedCash)}',
      ],
    ];
  }
}

class ShiftsRepository {
  ShiftsRepository(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  Future<Shift?> getOpenShift() {
    return (_db.select(_db.shifts)
          ..where((t) => t.status.equals('open') & t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.desc(t.openedAt)])
          ..limit(1))
        .getSingleOrNull();
  }

  Stream<Shift?> watchOpenShift() {
    return (_db.select(_db.shifts)
          ..where((t) => t.status.equals('open') & t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.desc(t.openedAt)])
          ..limit(1))
        .watchSingleOrNull();
  }

  Stream<List<Shift>> watchRecentClosedShifts({int limit = 20}) {
    return (_db.select(_db.shifts)
          ..where((t) => t.status.equals('closed') & t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.desc(t.closedAt)])
          ..limit(limit))
        .watch();
  }

  Future<Shift> openShift({
    required int startingCash,
    required String userId,
  }) async {
    if (startingCash < 0) {
      throw ArgumentError('Opening cash cannot be negative.');
    }
    return _db.transaction(() async {
      final existing = await getOpenShift();
      if (existing != null) {
        throw StateError('A shift is already open.');
      }
      final now = utcNow();
      final shiftId = _uuid.v4();
      await _db
          .into(_db.shifts)
          .insert(
            ShiftsCompanion.insert(
              id: shiftId,
              createdAt: now,
              updatedAt: now,
              userId: Value(userId),
              openedAt: now,
              startingCash: startingCash,
            ),
          );
      await _db
          .into(_db.auditLogs)
          .insert(
            AuditLogsCompanion.insert(
              id: _uuid.v4(),
              createdAt: now,
              updatedAt: now,
              userId: Value(userId),
              action: 'shift_open',
              entityType: 'shift',
              entityId: shiftId,
              details: Value(jsonEncode({'startingCash': startingCash})),
            ),
          );
      await _db
          .into(_db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              id: _uuid.v4(),
              createdAt: now,
              updatedAt: now,
              entityType: 'shift',
              entityId: shiftId,
              operation: 'open',
              payloadJson: jsonEncode({
                'id': shiftId,
                'userId': userId,
                'startingCash': startingCash,
                'openedAt': now.toIso8601String(),
              }),
            ),
          );
      return (_db.select(_db.shifts)
            ..where((t) => t.id.equals(shiftId))
            ..limit(1))
          .getSingle();
    });
  }

  Future<void> recordCashMovement({
    required String shiftId,
    required int amount,
    required String type,
    required String reason,
    String? userId,
  }) async {
    if (amount <= 0) {
      throw ArgumentError('Cash movement amount must be positive.');
    }
    if (type != 'in' && type != 'out') {
      throw ArgumentError('Cash movement type must be in or out.');
    }
    final cleanReason = reason.trim().isEmpty
        ? (type == 'in' ? 'Cash In' : 'Cash Out')
        : reason.trim();
    final delta = type == 'in' ? amount : -amount;
    final now = utcNow();
    final id = _uuid.v4();
    await _db.transaction(() async {
      await _db
          .into(_db.cashMovements)
          .insert(
            CashMovementsCompanion.insert(
              id: id,
              createdAt: now,
              updatedAt: now,
              shiftId: shiftId,
              userId: Value(userId),
              amountDelta: delta,
              reason: cleanReason,
            ),
          );
      await _db
          .into(_db.auditLogs)
          .insert(
            AuditLogsCompanion.insert(
              id: _uuid.v4(),
              createdAt: now,
              updatedAt: now,
              userId: Value(userId),
              action: 'cash_$type',
              entityType: 'shift',
              entityId: shiftId,
              details: Value(
                jsonEncode({'amountDelta': delta, 'reason': cleanReason}),
              ),
            ),
          );
    });
  }

  Future<ShiftSummary> buildShiftSummary(Shift shift) async {
    final endTime = shift.closedAt ?? utcNow();
    final salesRows = await _db
        .customSelect(
          'SELECT sp.method AS method, '
          'COALESCE(SUM(CASE WHEN sp.method = \'cash\' THEN sp.amount - s.change_amount ELSE sp.amount END), 0) AS net_amount '
          'FROM sale_payments sp '
          'INNER JOIN sales s ON s.id = sp.sale_id '
          'WHERE s.deleted_at IS NULL AND sp.deleted_at IS NULL '
          'AND (s.shift_id = ? OR (s.shift_id IS NULL AND s.created_at >= ? AND s.created_at <= ?)) '
          'GROUP BY sp.method',
          variables: [
            Variable<String>(shift.id),
            Variable<int>(shift.openedAt.millisecondsSinceEpoch),
            Variable<int>(endTime.millisecondsSinceEpoch),
          ],
        )
        .get();

    var cashSales = 0;
    var cardSales = 0;
    var creditSales = 0;
    for (final row in salesRows) {
      final method = row.read<String>('method');
      final net = row.read<int>('net_amount');
      if (method == 'cash') {
        cashSales += net;
      } else if (method == 'card') {
        cardSales += net;
      } else if (method == 'credit') {
        creditSales += net;
      }
    }

    final countRow = await _db
        .customSelect(
          'SELECT COUNT(*) AS cnt FROM sales '
          'WHERE deleted_at IS NULL AND (shift_id = ? OR (shift_id IS NULL AND created_at >= ? AND created_at <= ?))',
          variables: [
            Variable<String>(shift.id),
            Variable<int>(shift.openedAt.millisecondsSinceEpoch),
            Variable<int>(endTime.millisecondsSinceEpoch),
          ],
        )
        .getSingle();

    final refundRow = await _db
        .customSelect(
          "SELECT COALESCE(SUM(total_refund), 0) AS total FROM sale_returns "
          "WHERE deleted_at IS NULL AND refund_method = 'cash' "
          'AND created_at >= ? AND created_at <= ?',
          variables: [
            Variable<int>(shift.openedAt.millisecondsSinceEpoch),
            Variable<int>(endTime.millisecondsSinceEpoch),
          ],
        )
        .getSingle();

    final movements =
        await (_db.select(_db.cashMovements)
              ..where((t) => t.shiftId.equals(shift.id) & t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
            .get();

    var cashIn = 0;
    var cashOut = 0;
    for (final m in movements) {
      if (m.amountDelta >= 0) {
        cashIn += m.amountDelta;
      } else {
        cashOut += m.amountDelta.abs();
      }
    }

    return ShiftSummary(
      shift: shift,
      cashSales: cashSales,
      cardSales: cardSales,
      creditSales: creditSales,
      cashRefunds: refundRow.read<int>('total'),
      cashIn: cashIn,
      cashOut: cashOut,
      salesCount: countRow.read<int>('cnt'),
      movements: movements,
    );
  }

  Future<ShiftSummary> closeShift({
    required String shiftId,
    required int countedCash,
    required String userId,
  }) async {
    return _db.transaction(() async {
      final shift =
          await (_db.select(_db.shifts)
                ..where((t) => t.id.equals(shiftId) & t.status.equals('open'))
                ..limit(1))
              .getSingle();

      final summary = await buildShiftSummary(shift);
      final expectedCash = summary.expectedCash;
      final difference = countedCash - expectedCash;
      final now = utcNow();

      await (_db.update(_db.shifts)..where((t) => t.id.equals(shiftId))).write(
        ShiftsCompanion(
          closedAt: Value(now),
          expectedCash: Value(expectedCash),
          countedCash: Value(countedCash),
          difference: Value(difference),
          status: const Value('closed'),
          updatedAt: Value(now),
          isSynced: const Value(false),
        ),
      );

      await _db
          .into(_db.auditLogs)
          .insert(
            AuditLogsCompanion.insert(
              id: _uuid.v4(),
              createdAt: now,
              updatedAt: now,
              userId: Value(userId),
              action: 'shift_close',
              entityType: 'shift',
              entityId: shiftId,
              details: Value(
                jsonEncode({
                  'expectedCash': expectedCash,
                  'countedCash': countedCash,
                  'variance': difference,
                }),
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
              entityType: 'shift',
              entityId: shiftId,
              operation: 'close',
              payloadJson: jsonEncode({
                'id': shiftId,
                'expectedCash': expectedCash,
                'countedCash': countedCash,
                'difference': difference,
                'closedAt': now.toIso8601String(),
              }),
            ),
          );

      final updated =
          await (_db.select(_db.shifts)
                ..where((t) => t.id.equals(shiftId))
                ..limit(1))
              .getSingle();
      return buildShiftSummary(updated);
    });
  }
}

final shiftsRepositoryProvider = Provider<ShiftsRepository>((ref) {
  return ShiftsRepository(ref.watch(appDatabaseProvider));
});

final openShiftProvider = StreamProvider<Shift?>((ref) {
  return ref.watch(shiftsRepositoryProvider).watchOpenShift();
});

final recentClosedShiftsProvider = StreamProvider<List<Shift>>((ref) {
  return ref.watch(shiftsRepositoryProvider).watchRecentClosedShifts();
});
