import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../domain/reports_overview.dart';

class ReportsFoundationRepository {
  ReportsFoundationRepository(this._db);

  final AppDatabase _db;

  Future<ReportsOverview> loadOverview() async {
    final countExp = countAll();
    final row =
        await (_db.selectOnly(_db.auditLogs)
              ..addColumns([countExp])
              ..where(_db.auditLogs.deletedAt.isNull()))
            .getSingle();
    return ReportsOverview(auditLogCount: row.read(countExp) ?? 0);
  }
}

final reportsOverviewProvider = FutureProvider<ReportsOverview>((ref) async {
  await ref.watch(databaseSeedProvider.future);
  return ReportsFoundationRepository(
    ref.watch(appDatabaseProvider),
  ).loadOverview();
});
