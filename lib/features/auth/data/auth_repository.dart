import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/seed_data.dart';
import '../../../core/utils/normalization.dart';
import '../domain/session_user.dart';

class UserWithRole {
  const UserWithRole({required this.user, required this.role});

  final User user;
  final Role role;
}

class AuthRepository {
  AuthRepository(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  Future<SessionUser?> loadUserSession(String userId) async {
    final user =
        await (_db.select(_db.users)
              ..where(
                (t) =>
                    t.id.equals(userId) &
                    t.deletedAt.isNull() &
                    t.isActive.equals(true),
              )
              ..limit(1))
            .getSingleOrNull();
    if (user == null) return null;
    return _hydrateUser(user);
  }

  Future<SessionUser?> authenticateByPin(String pin) async {
    final clean = pin.trim();
    if (clean.length < 4) return null;
    final hash = SeedData.hashPin(clean);
    final users =
        await (_db.select(_db.users)
              ..where(
                (t) =>
                    t.pinHash.equals(hash) &
                    t.deletedAt.isNull() &
                    t.isActive.equals(true),
              )
              ..limit(1))
            .get();
    if (users.isEmpty) return null;
    return _hydrateUser(users.first);
  }

  Future<SessionUser?> verifyApproverPin({
    required String pin,
    required String requiredPermission,
  }) async {
    final session = await authenticateByPin(pin);
    if (session == null) return null;
    if (session.isAdmin || session.hasPermission(requiredPermission)) {
      return session;
    }
    return null;
  }

  Future<void> recordLoginAudit(SessionUser user) async {
    final now = utcNow();
    await _db
        .into(_db.auditLogs)
        .insert(
          AuditLogsCompanion.insert(
            id: _uuid.v4(),
            createdAt: now,
            updatedAt: now,
            userId: Value(user.id),
            action: 'login',
            entityType: 'user',
            entityId: user.id,
            details: Value(jsonEncode({'role': user.roleName})),
          ),
        );
  }

  Future<List<UserWithRole>> listUsers() async {
    final users =
        await (_db.select(_db.users)
              ..where((t) => t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm.asc(t.name)]))
            .get();
    final roles = await (_db.select(
      _db.roles,
    )..where((t) => t.deletedAt.isNull())).get();
    final roleMap = {for (final r in roles) r.id: r};

    return users
        .where((u) => roleMap.containsKey(u.roleId))
        .map((u) => UserWithRole(user: u, role: roleMap[u.roleId]!))
        .toList(growable: false);
  }

  Future<List<Role>> listRoles() {
    return (_db.select(_db.roles)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .get();
  }

  Future<Set<String>> getRolePermissions(String roleId) async {
    final rows = await (_db.select(
      _db.rolePermissions,
    )..where((t) => t.roleId.equals(roleId) & t.deletedAt.isNull())).get();
    return rows.map((r) => r.permissionKey).toSet();
  }

  Future<void> toggleRolePermission({
    required String roleId,
    required String permissionKey,
    required bool enabled,
    String? actorUserId,
  }) async {
    final now = utcNow();
    await _db.transaction(() async {
      final existing =
          await (_db.select(_db.rolePermissions)
                ..where(
                  (t) =>
                      t.roleId.equals(roleId) &
                      t.permissionKey.equals(permissionKey),
                )
                ..limit(1))
              .getSingleOrNull();

      if (enabled) {
        if (existing == null) {
          await _db
              .into(_db.rolePermissions)
              .insert(
                RolePermissionsCompanion.insert(
                  id: _uuid.v4(),
                  createdAt: now,
                  updatedAt: now,
                  roleId: roleId,
                  permissionKey: permissionKey,
                ),
              );
        } else {
          await (_db.update(
            _db.rolePermissions,
          )..where((t) => t.id.equals(existing.id))).write(
            RolePermissionsCompanion(
              deletedAt: const Value(null),
              updatedAt: Value(now),
            ),
          );
        }
      } else if (existing != null) {
        await (_db.update(
          _db.rolePermissions,
        )..where((t) => t.id.equals(existing.id))).write(
          RolePermissionsCompanion(
            deletedAt: Value(now),
            updatedAt: Value(now),
          ),
        );
      }

      await _db
          .into(_db.auditLogs)
          .insert(
            AuditLogsCompanion.insert(
              id: _uuid.v4(),
              createdAt: now,
              updatedAt: now,
              userId: Value(actorUserId),
              action: 'role_permission_update',
              entityType: 'role',
              entityId: roleId,
              details: Value(
                jsonEncode({'permission': permissionKey, 'enabled': enabled}),
              ),
            ),
          );
    });
  }

  Future<String> saveUser({
    String? id,
    required String name,
    required String roleId,
    String? pin,
    bool isActive = true,
    String? actorUserId,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('User name is required.');
    }
    final now = utcNow();

    if (id == null) {
      final cleanPin = (pin ?? '').trim();
      if (cleanPin.length < 4) {
        throw ArgumentError('PIN must be at least 4 characters.');
      }
      final newId = _uuid.v4();
      await _db
          .into(_db.users)
          .insert(
            UsersCompanion.insert(
              id: newId,
              createdAt: now,
              updatedAt: now,
              name: trimmedName,
              pinHash: SeedData.hashPin(cleanPin),
              roleId: roleId,
              isActive: Value(isActive),
            ),
          );
      return newId;
    }

    final existing =
        await (_db.select(_db.users)
              ..where((t) => t.id.equals(id))
              ..limit(1))
            .getSingle();
    final newPinHash = (pin != null && pin.trim().isNotEmpty)
        ? SeedData.hashPin(pin.trim())
        : existing.pinHash;

    await (_db.update(_db.users)..where((t) => t.id.equals(id))).write(
      UsersCompanion(
        name: Value(trimmedName),
        roleId: Value(roleId),
        pinHash: Value(newPinHash),
        isActive: Value(isActive),
        updatedAt: Value(now),
      ),
    );
    await _db
        .into(_db.auditLogs)
        .insert(
          AuditLogsCompanion.insert(
            id: _uuid.v4(),
            createdAt: now,
            updatedAt: now,
            userId: Value(actorUserId),
            action: 'user_update',
            entityType: 'user',
            entityId: id,
          ),
        );
    return id;
  }

  Future<SessionUser?> _hydrateUser(User user) async {
    final role =
        await (_db.select(_db.roles)
              ..where((t) => t.id.equals(user.roleId) & t.deletedAt.isNull())
              ..limit(1))
            .getSingleOrNull();
    if (role == null) return null;

    final perms = await (_db.select(
      _db.rolePermissions,
    )..where((t) => t.roleId.equals(role.id) & t.deletedAt.isNull())).get();

    return SessionUser(
      id: user.id,
      name: user.name,
      roleName: role.name,
      permissions: perms.map((p) => p.permissionKey).toSet(),
    );
  }
}
