import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/pin_login_screen.dart';
import '../../features/auth/presentation/session_provider.dart';
import '../../features/auth/presentation/users_roles_screen.dart';
import '../../features/customers/presentation/customers_screen.dart';
import '../../features/more/presentation/backup_screen.dart';
import '../../features/more/presentation/labels_screen.dart';
import '../../features/more/presentation/more_screen.dart';
import '../../features/more/presentation/sync_screen.dart';
import '../../features/more/presentation/user_guide_screen.dart';
import '../../features/products/presentation/products_screen.dart';
import '../../features/reports/presentation/reports_screen.dart';
import '../../features/returns/presentation/returns_screen.dart';
import '../../features/sell/presentation/sell_screen.dart';
import '../../features/shifts/presentation/shifts_screen.dart';
import '../../features/stock/presentation/stock_control_screen.dart';
import '../../features/suppliers/presentation/suppliers_screen.dart';
import 'pos_shell.dart';

abstract final class AppRoutes {
  static const String login = '/login';
  static const String sell = '/sell';
  static const String products = '/products';
  static const String reports = '/reports';
  static const String more = '/more';
  static const String returns = '/more/returns';
  static const String customers = '/more/customers';
  static const String suppliers = '/more/suppliers';
  static const String stock = '/more/stock';
  static const String shifts = '/more/shifts';
  static const String users = '/more/users';
  static const String backup = '/more/backup';
  static const String sync = '/more/sync';
  static const String labels = '/more/labels';
  static const String guide = '/more/guide';
}

class _RouterRefreshNotifier extends ChangeNotifier {
  void trigger() => notifyListeners();
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();
  ref.listen(sessionProvider, (_, _) => refreshNotifier.trigger());
  ref.listen(posLockProvider, (_, _) => refreshNotifier.trigger());
  ref.onDispose(refreshNotifier.dispose);

  final router = GoRouter(
    initialLocation: AppRoutes.sell,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final isLocked = ref.read(posLockProvider);
      final loc = state.matchedLocation;

      if (isLocked && loc != AppRoutes.login) {
        return AppRoutes.login;
      }
      if (!isLocked && loc == AppRoutes.login) {
        return AppRoutes.sell;
      }

      final session = ref.read(sessionProvider);
      final canAccessMore =
          session.isAdmin || session.hasPermission('more.access');
      if (loc.startsWith(AppRoutes.more) && !canAccessMore) {
        return AppRoutes.sell;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const PinLoginScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return PosShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.sell,
                builder: (context, state) => const SellScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.products,
                builder: (context, state) => const ProductsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.reports,
                builder: (context, state) => const ReportsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.more,
                builder: (context, state) => const MoreScreen(),
                routes: [
                  GoRoute(
                    path: 'returns',
                    builder: (context, state) => const ReturnsScreen(),
                  ),
                  GoRoute(
                    path: 'customers',
                    builder: (context, state) => const CustomersScreen(),
                  ),
                  GoRoute(
                    path: 'suppliers',
                    builder: (context, state) => const SuppliersScreen(),
                  ),
                  GoRoute(
                    path: 'stock',
                    builder: (context, state) => const StockControlScreen(),
                  ),
                  GoRoute(
                    path: 'shifts',
                    builder: (context, state) => const ShiftsScreen(),
                  ),
                  GoRoute(
                    path: 'users',
                    builder: (context, state) => const UsersRolesScreen(),
                  ),
                  GoRoute(
                    path: 'backup',
                    builder: (context, state) => const BackupScreen(),
                  ),
                  GoRoute(
                    path: 'sync',
                    builder: (context, state) => const SyncScreen(),
                  ),
                  GoRoute(
                    path: 'labels',
                    builder: (context, state) => const LabelsScreen(),
                  ),
                  GoRoute(
                    path: 'guide',
                    builder: (context, state) => const UserGuideScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});
