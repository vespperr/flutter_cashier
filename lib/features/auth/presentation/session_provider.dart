import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/database/seed_data.dart';
import '../data/auth_repository.dart';
import '../domain/session_user.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(appDatabaseProvider));
});

/// Tracks whether the POS lock screen is currently shown.
class PosLockNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void lock() => state = true;
  void unlock() => state = false;
}

final posLockProvider = NotifierProvider<PosLockNotifier, bool>(
  PosLockNotifier.new,
);

/// Holds the active session user, supporting quick user switch & PIN login.
class SessionNotifier extends Notifier<SessionUser> {
  static const SessionUser _fallbackAdmin = SessionUser(
    id: SeedData.adminUserId,
    name: 'Owner',
    roleName: 'admin',
    permissions: {
      'sell',
      'products.manage',
      'reports.view',
      'more.access',
      'price.override',
      'discount.unlimited',
      'returns.approve',
      'customers.manage',
      'suppliers.manage',
      'stock.control',
      'shifts.manage',
      'users.manage',
      'settings.manage',
      'backup.manage',
      'sync.manage',
    },
  );

  @override
  SessionUser build() {
    ref.listen<AsyncValue<void>>(databaseSeedProvider, (_, next) {
      if (next.hasValue) {
        switchToUser(state.id);
      }
    });
    return _fallbackAdmin;
  }

  Future<void> switchToUser(String userId) async {
    final loaded = await ref
        .read(authRepositoryProvider)
        .loadUserSession(userId);
    if (loaded != null) {
      state = loaded;
    }
  }

  Future<SessionUser?> loginWithPin(String pin) async {
    final repo = ref.read(authRepositoryProvider);
    final loaded = await repo.authenticateByPin(pin);
    if (loaded == null) return null;
    state = loaded;
    await repo.recordLoginAudit(loaded);
    ref.read(posLockProvider.notifier).unlock();
    return loaded;
  }
}

final sessionProvider = NotifierProvider<SessionNotifier, SessionUser>(
  SessionNotifier.new,
);
