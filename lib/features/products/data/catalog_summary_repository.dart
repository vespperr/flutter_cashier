import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../domain/catalog_summary.dart';

class CatalogSummaryRepository {
  CatalogSummaryRepository(this._db);

  final AppDatabase _db;

  /// Computes live product, category, and stock movement totals.
  /// Stock is always derived as the sum of non-deleted `stock_movements`.
  Future<CatalogSummary> loadSummary() async {
    final prodCountExp = countAll();
    final prodRow =
        await (_db.selectOnly(_db.products)
              ..addColumns([prodCountExp])
              ..where(_db.products.deletedAt.isNull()))
            .getSingle();

    final catCountExp = countAll();
    final catRow =
        await (_db.selectOnly(_db.categories)
              ..addColumns([catCountExp])
              ..where(_db.categories.deletedAt.isNull()))
            .getSingle();

    final stockSumExp = _db.stockMovements.quantityChangeMilli.sum();
    final stockRow =
        await (_db.selectOnly(_db.stockMovements)
              ..addColumns([stockSumExp])
              ..where(_db.stockMovements.deletedAt.isNull()))
            .getSingle();

    return CatalogSummary(
      productCount: prodRow.read(prodCountExp) ?? 0,
      categoryCount: catRow.read(catCountExp) ?? 0,
      totalStockMilli: stockRow.read(stockSumExp) ?? 0,
    );
  }
}

final catalogSummaryProvider = FutureProvider<CatalogSummary>((ref) async {
  await ref.watch(databaseSeedProvider.future);
  return CatalogSummaryRepository(ref.watch(appDatabaseProvider)).loadSummary();
});
