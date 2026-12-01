import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/session_provider.dart';
import '../l10n/generated/app_localizations.dart';
import '../sync/sync_service.dart';

/// Main responsive POS shell.
/// Cashiers see only 3 tabs (SELL, PRODUCTS, REPORTS).
/// Admins additionally see the single More menu.
class PosShell extends ConsumerWidget {
  const PosShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _goToBranch(int index, bool canAccessMore) {
    if (index == 3 && !canAccessMore) return;
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(sessionProvider);
    final canAccessMore =
        session.isAdmin || session.hasPermission('more.access');
    final syncBadge = ref.watch(syncBadgeProvider).asData?.value;
    final theme = Theme.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= 720;

    final visibleSelectedIndex =
        (!canAccessMore && navigationShell.currentIndex > 2)
        ? 0
        : navigationShell.currentIndex;

    final syncColor = switch (syncBadge?.level) {
      SyncIndicatorLevel.synced => Colors.green,
      SyncIndicatorLevel.pending => Colors.amber.shade700,
      SyncIndicatorLevel.error => Colors.red,
      null => Colors.grey,
    };

    final railDestinations = <NavigationRailDestination>[
      NavigationRailDestination(
        icon: const Icon(Icons.point_of_sale_outlined, size: 28),
        selectedIcon: const Icon(Icons.point_of_sale, size: 28),
        label: Text(l10n.navSell),
      ),
      NavigationRailDestination(
        icon: const Icon(Icons.inventory_2_outlined, size: 28),
        selectedIcon: const Icon(Icons.inventory_2, size: 28),
        label: Text(l10n.navProducts),
      ),
      NavigationRailDestination(
        icon: const Icon(Icons.bar_chart_outlined, size: 28),
        selectedIcon: const Icon(Icons.bar_chart, size: 28),
        label: Text(l10n.navReports),
      ),
      if (canAccessMore)
        NavigationRailDestination(
          icon: const Icon(Icons.menu_outlined, size: 28),
          selectedIcon: const Icon(Icons.menu, size: 28),
          label: Text(l10n.navMore),
        ),
    ];

    final barDestinations = <NavigationDestination>[
      NavigationDestination(
        icon: const Icon(Icons.point_of_sale_outlined, size: 28),
        selectedIcon: const Icon(Icons.point_of_sale, size: 28),
        label: l10n.navSell,
      ),
      NavigationDestination(
        icon: const Icon(Icons.inventory_2_outlined, size: 28),
        selectedIcon: const Icon(Icons.inventory_2, size: 28),
        label: l10n.navProducts,
      ),
      NavigationDestination(
        icon: const Icon(Icons.bar_chart_outlined, size: 28),
        selectedIcon: const Icon(Icons.bar_chart, size: 28),
        label: l10n.navReports,
      ),
      if (canAccessMore)
        NavigationDestination(
          icon: const Icon(Icons.menu_outlined, size: 28),
          selectedIcon: const Icon(Icons.menu, size: 28),
          label: l10n.navMore,
        ),
    ];

    final body = isWide
        ? Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: visibleSelectedIndex,
                  onDestinationSelected: (i) => _goToBranch(i, canAccessMore),
                  labelType: NavigationRailLabelType.all,
                  minWidth: 96,
                  backgroundColor: theme.colorScheme.surface,
                  destinations: railDestinations,
                  trailing: Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircleAvatar(radius: 6, backgroundColor: syncColor),
                            const SizedBox(height: 8),
                            IconButton(
                              key: const Key('lock_pos_button'),
                              tooltip: l10n.lockScreenButton,
                              onPressed: () =>
                                  ref.read(posLockProvider.notifier).lock(),
                              icon: const Icon(Icons.lock_outline),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const VerticalDivider(width: 1, thickness: 1),
                Expanded(child: navigationShell),
              ],
            ),
          )
        : Scaffold(
            body: navigationShell,
            bottomNavigationBar: NavigationBar(
              selectedIndex: visibleSelectedIndex,
              onDestinationSelected: (i) => _goToBranch(i, canAccessMore),
              height: 76,
              destinations: barDestinations,
            ),
          );

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.digit1, alt: true): () =>
            _goToBranch(0, canAccessMore),
        const SingleActivator(LogicalKeyboardKey.digit2, alt: true): () =>
            _goToBranch(1, canAccessMore),
        const SingleActivator(LogicalKeyboardKey.digit3, alt: true): () =>
            _goToBranch(2, canAccessMore),
      },
      child: body,
    );
  }
}
