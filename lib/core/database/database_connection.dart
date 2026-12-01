import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Opens the persistent local SQLite database file for Windows and Android.
QueryExecutor openAppDatabase() {
  return LazyDatabase(() async {
    final dir = await getApplicationSupportDirectory();
    final dbFile = File(p.join(dir.path, 'grocery_pos.sqlite'));
    return NativeDatabase.createInBackground(
      dbFile,
      setup: (database) {
        database.execute('PRAGMA journal_mode = WAL;');
      },
    );
  });
}
