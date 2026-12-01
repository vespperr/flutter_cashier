import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/database/seed_data.dart';
import '../domain/foundation_summary.dart';

class FoundationSummaryRepository {
  FoundationSummaryRepository(this._db);

  final AppDatabase _db;

  Future<FoundationSummary> loadSummary() async {
    final productsCount = await _countActive(_db.products);
    final categoriesCount = await _countActive(_db.categories);
    final customersCount = await _countActive(_db.customers);
    final suppliersCount = await _countActive(_db.suppliers);
    final movementsCount = await _countActive(_db.stockMovements);
    final settingsCount = await _countActive(_db.settings);

    final shopRow =
        await (_db.select(_db.settings)
              ..where(
                (t) =>
                    t.key.equals(SettingKeys.shopName) & t.deletedAt.isNull(),
              )
              ..limit(1))
            .getSingleOrNull();

    return FoundationSummary(
      shopName: shopRow?.value ?? '',
      productCount: productsCount,
      categoryCount: categoriesCount,
      customerCount: customersCount,
      supplierCount: suppliersCount,
      stockMovementCount: movementsCount,
      settingsCount: settingsCount,
    );
  }

  Future<int> _countActive<T extends Table, D>(TableInfo<T, D> table) async {
    final countExp = countAll();
    final query = _db.selectOnly(table)..addColumns([countExp]);
    // All SyncableTable tables include `deleted_at`.
    query.where(
      CustomExpression<bool>('${table.actualTableName}.deleted_at IS NULL'),
    );
    final row = await query.getSingle();
    return row.read(countExp) ?? 0;
  }
}

final foundationSummaryRepositoryProvider =
    Provider<FoundationSummaryRepository>((ref) {
      return FoundationSummaryRepository(ref.watch(appDatabaseProvider));
    });

final foundationSummaryProvider = FutureProvider<FoundationSummary>((
  ref,
) async {
  await ref.watch(databaseSeedProvider.future);
  return ref.watch(foundationSummaryRepositoryProvider).loadSummary();
});
