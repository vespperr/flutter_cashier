import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/utils/normalization.dart';

class SettingsRepository {
  SettingsRepository(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  Stream<Map<String, String>> watchAllSettings() {
    final query = _db.select(_db.settings)..where((t) => t.deletedAt.isNull());
    return query.watch().map((rows) {
      return {for (final row in rows) row.key: row.value};
    });
  }

  Future<String?> getSetting(String key) async {
    final row =
        await (_db.select(_db.settings)
              ..where((t) => t.key.equals(key) & t.deletedAt.isNull())
              ..limit(1))
            .getSingleOrNull();
    return row?.value;
  }

  Future<void> setSetting(String key, String value) async {
    final now = utcNow();
    final existing =
        await (_db.select(_db.settings)
              ..where((t) => t.key.equals(key))
              ..limit(1))
            .getSingleOrNull();

    if (existing == null) {
      await _db
          .into(_db.settings)
          .insert(
            SettingsCompanion.insert(
              id: _uuid.v4(),
              createdAt: now,
              updatedAt: now,
              key: key,
              value: value,
            ),
          );
      return;
    }

    await (_db.update(
      _db.settings,
    )..where((t) => t.id.equals(existing.id))).write(
      SettingsCompanion(
        value: Value(value),
        updatedAt: Value(now),
        deletedAt: const Value(null),
        isSynced: const Value(false),
      ),
    );
  }
}

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(ref.watch(appDatabaseProvider));
});

final allSettingsProvider = StreamProvider<Map<String, String>>((ref) {
  return ref.watch(settingsRepositoryProvider).watchAllSettings();
});
