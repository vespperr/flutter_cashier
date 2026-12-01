import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';
import 'seed_data.dart';

/// Provides the single local SQLite Drift database instance.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// Ensures baseline settings, roles, and demo grocery data are seeded once.
final databaseSeedProvider = FutureProvider<void>((ref) async {
  final db = ref.watch(appDatabaseProvider);
  await SeedData.ensureSeeded(db);
});
