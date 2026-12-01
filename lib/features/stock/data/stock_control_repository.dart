import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/utils/normalization.dart';
import '../../auth/presentation/session_provider.dart';
import '../../products/domain/product_models.dart';
import '../../products/presentation/products_providers.dart';

@immutable
class ExpiringProductItem {
  const ExpiringProductItem({
    required this.product,
    required this.stockMilli,
    required this.daysRemaining,
  });

  final Product product;
  final int stockMilli;
  final int daysRemaining;
}

class StockControlRepository {
  StockControlRepository(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  String? _trimOrNull(String? value) {
    final cleaned = (value ?? '').trim();
    return cleaned.isEmpty ? null : cleaned;
  }

  Future<void> recordMovement({
    required String productId,
    required int quantityChangeMilli,
    required String reason,
    String? note,
    String? userId,
  }) async {
    if (quantityChangeMilli == 0) {
      throw ArgumentError('Stock movement change cannot be zero.');
    }
    if (reason != 'adjustment' && reason != 'waste' && reason != 'count') {
      throw ArgumentError('Invalid manual stock movement reason: $reason');
    }
    final now = utcNow();
    final movementId = _uuid.v4();

    await _db.transaction(() async {
      await _db
          .into(_db.stockMovements)
          .insert(
            StockMovementsCompanion.insert(
              id: movementId,
              createdAt: now,
              updatedAt: now,
              productId: productId,
              quantityChangeMilli: quantityChangeMilli,
              reason: reason,
              note: Value(_trimOrNull(note)),
              userId: Value(userId),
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
              action: 'stock_$reason',
              entityType: 'product',
              entityId: productId,
              details: Value(
                jsonEncode({
                  'quantityChangeMilli': quantityChangeMilli,
                  'note': note,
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
              entityType: 'stock_movement',
              entityId: movementId,
              operation: 'create',
              payloadJson: jsonEncode({
                'id': movementId,
                'productId': productId,
                'quantityChangeMilli': quantityChangeMilli,
                'reason': reason,
                'createdAt': now.toIso8601String(),
              }),
            ),
          );
    });
  }

  Future<int> applyStockCount({
    required Map<String, int> countedMilliByProductId,
    String? userId,
    String? note,
  }) async {
    if (countedMilliByProductId.isEmpty) return 0;
    final now = utcNow();
    var updatedCount = 0;

    await _db.transaction(() async {
      for (final entry in countedMilliByProductId.entries) {
        final stockRow = await _db
            .customSelect(
              'SELECT COALESCE(SUM(quantity_change_milli), 0) AS total '
              'FROM stock_movements WHERE product_id = ? AND deleted_at IS NULL',
              variables: [Variable<String>(entry.key)],
            )
            .getSingle();
        final currentStockMilli = stockRow.read<int>('total');
        final variance = entry.value - currentStockMilli;
        if (variance == 0) continue;

        final movementId = _uuid.v4();
        await _db
            .into(_db.stockMovements)
            .insert(
              StockMovementsCompanion.insert(
                id: movementId,
                createdAt: now,
                updatedAt: now,
                productId: entry.key,
                quantityChangeMilli: variance,
                reason: 'count',
                note: Value(_trimOrNull(note) ?? 'Stock count'),
                userId: Value(userId),
              ),
            );

        await _db
            .into(_db.syncOutbox)
            .insert(
              SyncOutboxCompanion.insert(
                id: _uuid.v4(),
                createdAt: now,
                updatedAt: now,
                entityType: 'stock_movement',
                entityId: movementId,
                operation: 'create',
                payloadJson: jsonEncode({
                  'id': movementId,
                  'productId': entry.key,
                  'quantityChangeMilli': variance,
                  'reason': 'count',
                  'createdAt': now.toIso8601String(),
                }),
              ),
            );
        updatedCount++;
      }

      if (updatedCount > 0) {
        await _db
            .into(_db.auditLogs)
            .insert(
              AuditLogsCompanion.insert(
                id: _uuid.v4(),
                createdAt: now,
                updatedAt: now,
                userId: Value(userId),
                action: 'stock_count_apply',
                entityType: 'stock',
                entityId: 'stock_count',
                details: Value(jsonEncode({'adjustedProducts': updatedCount})),
              ),
            );
      }
    });

    return updatedCount;
  }

  Future<List<ExpiringProductItem>> getExpiringProducts({
    required int days,
  }) async {
    final now = utcNow();
    final cutoff = now.add(Duration(days: days));

    final allWithExpiry =
        await (_db.select(_db.products)
              ..where(
                (t) =>
                    t.deletedAt.isNull() &
                    t.isActive.equals(true) &
                    t.expiryDate.isNotNull(),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.expiryDate)]))
            .get();

    final products = allWithExpiry
        .where(
          (p) =>
              p.expiryDate != null &&
              (p.expiryDate!.isBefore(cutoff) ||
                  p.expiryDate!.isAtSameMomentAs(cutoff)),
        )
        .toList(growable: false);

    if (products.isEmpty) return const [];

    final stockRows = await _db
        .customSelect(
          'SELECT product_id, COALESCE(SUM(quantity_change_milli), 0) AS total '
          'FROM stock_movements WHERE deleted_at IS NULL GROUP BY product_id',
        )
        .get();
    final stockMap = <String, int>{
      for (final row in stockRows)
        row.read<String>('product_id'): row.read<int>('total'),
    };

    return products
        .map((p) {
          final expiry = p.expiryDate!;
          final daysRem = expiry.difference(now).inDays;
          return ExpiringProductItem(
            product: p,
            stockMilli: stockMap[p.id] ?? 0,
            daysRemaining: daysRem,
          );
        })
        .toList(growable: false);
  }
}

final stockControlRepositoryProvider = Provider<StockControlRepository>((ref) {
  return StockControlRepository(ref.watch(appDatabaseProvider));
});

final stockCatalogProvider = StreamProvider<List<ProductListItem>>((ref) {
  return ref
      .watch(productRepositoryProvider)
      .watchCatalog(
        filter: const ProductFilter(activeFilter: true),
        limit: 300,
      );
});

final expiringProductsProvider =
    FutureProvider.family<List<ExpiringProductItem>, int>((ref, days) {
      return ref
          .watch(stockControlRepositoryProvider)
          .getExpiringProducts(days: days);
    });

Future<void> quickWriteOffWaste(
  WidgetRef ref, {
  required String productId,
  required int currentStockMilli,
  String? note,
}) async {
  if (currentStockMilli <= 0) return;
  final userId = ref.read(sessionProvider).id;
  await ref
      .read(stockControlRepositoryProvider)
      .recordMovement(
        productId: productId,
        quantityChangeMilli: -currentStockMilli,
        reason: 'waste',
        note: note ?? 'Expired stock write-off',
        userId: userId,
      );
}
