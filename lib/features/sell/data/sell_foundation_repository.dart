import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/database/seed_data.dart';
import '../domain/sell_overview.dart';

class SellFoundationRepository {
  SellFoundationRepository(this._db);

  final AppDatabase _db;

  Future<SellOverview> loadOverview() async {
    final setting =
        await (_db.select(_db.settings)
              ..where(
                (t) =>
                    t.key.equals(SettingKeys.shopName) & t.deletedAt.isNull(),
              )
              ..limit(1))
            .getSingleOrNull();
    return SellOverview(shopName: setting?.value ?? '');
  }
}

final sellOverviewProvider = FutureProvider<SellOverview>((ref) async {
  await ref.watch(databaseSeedProvider.future);
  return SellFoundationRepository(
    ref.watch(appDatabaseProvider),
  ).loadOverview();
});
