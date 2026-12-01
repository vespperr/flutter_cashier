import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../features/more/data/settings_repository.dart';
import '../database/app_database.dart';
import '../database/database_provider.dart';
import '../database/seed_data.dart';
import '../utils/normalization.dart';

enum SyncIndicatorLevel { synced, pending, error }

@immutable
class SyncBadgeState {
  const SyncBadgeState({
    required this.level,
    required this.pendingCount,
    this.lastError,
  });

  final SyncIndicatorLevel level;
  final int pendingCount;
  final String? lastError;
}

@immutable
class SyncBatchResult {
  const SyncBatchResult({
    required this.pushedCount,
    required this.pulledProductsCount,
    required this.failedCount,
    this.errorMessage,
  });

  final int pushedCount;
  final int pulledProductsCount;
  final int failedCount;
  final String? errorMessage;
}

abstract interface class SyncTransport {
  /// Pushes a batch of outbox items. Server deduplicates idempotently by `entityId` (UUID).
  Future<Set<String>> pushBatch({
    required Uri baseUri,
    required String deviceId,
    required List<SyncOutboxEntry> batch,
  });

  /// Pulls server-authoritative product & price updates since [sinceUtc].
  Future<List<Map<String, dynamic>>> pullProducts({
    required Uri baseUri,
    DateTime? sinceUtc,
  });
}

class HttpSyncTransport implements SyncTransport {
  HttpSyncTransport({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  @override
  Future<Set<String>> pushBatch({
    required Uri baseUri,
    required String deviceId,
    required List<SyncOutboxEntry> batch,
  }) async {
    final uri = baseUri.resolve('/api/v1/sync/push');
    final resp = await _client
        .post(
          uri,
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'deviceId': deviceId,
            'items': batch
                .map(
                  (item) => {
                    'outboxId': item.id,
                    'entityType': item.entityType,
                    'entityId': item.entityId,
                    'operation': item.operation,
                    'payload': jsonDecode(item.payloadJson),
                    'createdAtUtc': item.createdAt.toIso8601String(),
                  },
                )
                .toList(growable: false),
          }),
        )
        .timeout(const Duration(seconds: 10));

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw StateError('Sync server returned HTTP ${resp.statusCode}');
    }
    final decoded = jsonDecode(resp.body);
    if (decoded is Map<String, dynamic> && decoded['acceptedIds'] is List) {
      return (decoded['acceptedIds'] as List).map((e) => e.toString()).toSet();
    }
    return batch.map((e) => e.id).toSet();
  }

  @override
  Future<List<Map<String, dynamic>>> pullProducts({
    required Uri baseUri,
    DateTime? sinceUtc,
  }) async {
    final uri = baseUri.resolve(
      '/api/v1/sync/products${sinceUtc != null ? '?since=${Uri.encodeComponent(sinceUtc.toIso8601String())}' : ''}',
    );
    final resp = await _client.get(uri).timeout(const Duration(seconds: 10));
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw StateError('Product pull failed with HTTP ${resp.statusCode}');
    }
    final decoded = jsonDecode(resp.body);
    if (decoded is Map<String, dynamic> && decoded['products'] is List) {
      return (decoded['products'] as List)
          .whereType<Map<String, dynamic>>()
          .toList(growable: false);
    }
    return const [];
  }
}

/// Offline-first background sync engine.
///
/// Conflict resolution rules:
/// 1. Append-only ledger events (`sale`, `stock_movement`, `return`, `shift`):
///    Deduplicated idempotently on the server by UUID (`entityId`). Never duplicated on retry.
/// 2. Catalog items & prices (`product`):
///    Server-authoritative when `serverUpdatedAt >= local.updatedAt`.
/// 3. Customer/Supplier credit balances:
///    Server reconciles immutable payment/sale transactions by UUID.
class SyncService {
  SyncService(this._db, this._settings, {SyncTransport? transport})
    : _transport = transport ?? HttpSyncTransport();

  final AppDatabase _db;
  final SettingsRepository _settings;
  final SyncTransport _transport;

  /// Computes deterministic exponential backoff wait before next attempt.
  static Duration computeBackoff(int retryCount) {
    final capped = retryCount.clamp(0, 6);
    return Duration(seconds: 2 << capped);
  }

  Future<SyncBatchResult> syncNow({String? overrideServerUrl}) async {
    final rawUrl =
        (overrideServerUrl ??
                await _settings.getSetting(SettingKeys.syncServerUrl) ??
                '')
            .trim();
    if (rawUrl.isEmpty) {
      return const SyncBatchResult(
        pushedCount: 0,
        pulledProductsCount: 0,
        failedCount: 0,
        errorMessage: 'Sync server URL is not configured.',
      );
    }
    final baseUri = Uri.tryParse(rawUrl);
    if (baseUri == null || !baseUri.hasScheme) {
      return const SyncBatchResult(
        pushedCount: 0,
        pulledProductsCount: 0,
        failedCount: 0,
        errorMessage: 'Invalid sync server URL.',
      );
    }

    final deviceId =
        await _settings.getSetting(SettingKeys.deviceId) ?? 'pos-device';
    final pending =
        await (_db.select(_db.syncOutbox)
              ..where((t) => t.syncedAt.isNull() & t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm.asc(t.createdAt)])
              ..limit(50))
            .get();

    var pushed = 0;
    var failed = 0;
    var pulled = 0;
    String? errorMsg;

    if (pending.isNotEmpty) {
      try {
        final accepted = await _transport.pushBatch(
          baseUri: baseUri,
          deviceId: deviceId,
          batch: pending,
        );
        final now = utcNow();
        await _db.transaction(() async {
          for (final item in pending) {
            if (!accepted.contains(item.id)) continue;
            await (_db.update(
              _db.syncOutbox,
            )..where((t) => t.id.equals(item.id))).write(
              SyncOutboxCompanion(
                syncedAt: Value(now),
                lastError: const Value(null),
                updatedAt: Value(now),
                isSynced: const Value(true),
              ),
            );
            if (item.entityType == 'sale') {
              await (_db.update(_db.sales)
                    ..where((t) => t.id.equals(item.entityId)))
                  .write(const SalesCompanion(isSynced: Value(true)));
            }
            pushed++;
          }
        });
      } catch (e) {
        failed = pending.length;
        errorMsg = e.toString();
        final now = utcNow();
        await _db.transaction(() async {
          for (final item in pending) {
            await (_db.update(
              _db.syncOutbox,
            )..where((t) => t.id.equals(item.id))).write(
              SyncOutboxCompanion(
                attempts: Value(item.attempts + 1),
                nextRetryAt: Value(now.add(computeBackoff(item.attempts))),
                lastError: Value(errorMsg),
                updatedAt: Value(now),
              ),
            );
          }
        });
      }
    }

    if (errorMsg == null) {
      try {
        final lastSyncRaw = await _settings.getSetting(
          SettingKeys.lastSyncAtUtc,
        );
        final lastSync = lastSyncRaw == null
            ? null
            : DateTime.tryParse(lastSyncRaw);
        final updates = await _transport.pullProducts(
          baseUri: baseUri,
          sinceUtc: lastSync,
        );
        final now = utcNow();
        await _db.transaction(() async {
          for (final row in updates) {
            final id = row['id']?.toString();
            final name = row['name']?.toString();
            final sellPrice = row['sellPrice'] as int?;
            final serverUpdated =
                DateTime.tryParse(row['updatedAtUtc']?.toString() ?? '') ?? now;
            if (id == null || name == null || sellPrice == null) continue;
            final existing =
                await (_db.select(_db.products)
                      ..where((t) => t.id.equals(id))
                      ..limit(1))
                    .getSingleOrNull();
            if (existing != null &&
                !serverUpdated.isBefore(existing.updatedAt)) {
              await (_db.update(
                _db.products,
              )..where((t) => t.id.equals(id))).write(
                ProductsCompanion(
                  name: Value(name.trim()),
                  normalizedName: Value(normalizeProductName(name)),
                  sellPrice: Value(sellPrice),
                  buyPrice: row['buyPrice'] is int
                      ? Value(row['buyPrice'] as int)
                      : const Value.absent(),
                  updatedAt: Value(serverUpdated),
                  isSynced: const Value(true),
                ),
              );
              pulled++;
            }
          }
        });
        await _settings.setSetting(
          SettingKeys.lastSyncAtUtc,
          now.toIso8601String(),
        );
      } catch (e) {
        errorMsg = e.toString();
      }
    }

    return SyncBatchResult(
      pushedCount: pushed,
      pulledProductsCount: pulled,
      failedCount: failed,
      errorMessage: errorMsg,
    );
  }

  /// Generates read-only summary payload for Owner Web/Mobile Dashboard.
  Future<Map<String, Object?>> buildOwnerDashboardSnapshot() async {
    final nowLocal = DateTime.now();
    final startUtc = DateTime(
      nowLocal.year,
      nowLocal.month,
      nowLocal.day,
    ).toUtc();
    final fromSec = startUtc.millisecondsSinceEpoch;

    final salesRow = await _db
        .customSelect(
          'SELECT COUNT(*) AS cnt, COALESCE(SUM(total_amount), 0) AS total '
          'FROM sales WHERE deleted_at IS NULL AND created_at >= ?',
          variables: [Variable<int>(fromSec)],
        )
        .getSingle();

    final pendingRow = await _db
        .customSelect(
          'SELECT COUNT(*) AS cnt FROM sync_outbox '
          'WHERE synced_at IS NULL AND deleted_at IS NULL',
        )
        .getSingle();

    final debtRow = await _db
        .customSelect(
          'SELECT COALESCE(SUM(CASE WHEN balance > 0 THEN balance ELSE 0 END), 0) AS debt '
          'FROM customers WHERE deleted_at IS NULL',
        )
        .getSingle();

    return {
      'generatedAtUtc': utcNow().toIso8601String(),
      'todaySalesCount': salesRow.read<int>('cnt'),
      'todaySalesTotal': salesRow.read<int>('total'),
      'customerDebtTotal': debtRow.read<int>('debt'),
      'pendingSyncCount': pendingRow.read<int>('cnt'),
    };
  }
}

final syncServiceProvider = Provider<SyncService>((ref) {
  return SyncService(
    ref.watch(appDatabaseProvider),
    ref.watch(settingsRepositoryProvider),
  );
});

final syncBadgeProvider = StreamProvider<SyncBadgeState>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.syncOutbox)
    ..where((t) => t.syncedAt.isNull() & t.deletedAt.isNull());
  return query.watch().map((rows) {
    if (rows.isEmpty) {
      return const SyncBadgeState(
        level: SyncIndicatorLevel.synced,
        pendingCount: 0,
      );
    }
    final errored = rows.where((r) => (r.lastError ?? '').isNotEmpty).toList();
    if (errored.isNotEmpty) {
      return SyncBadgeState(
        level: SyncIndicatorLevel.error,
        pendingCount: rows.length,
        lastError: errored.first.lastError,
      );
    }
    return SyncBadgeState(
      level: SyncIndicatorLevel.pending,
      pendingCount: rows.length,
    );
  });
});
