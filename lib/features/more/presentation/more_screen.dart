import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/backup/encrypted_backup_service.dart';
import '../../../core/database/seed_data.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/printing/printer_settings_dialog.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/sync/sync_service.dart';
import '../../../core/theme/theme_provider.dart';
import '../../auth/presentation/session_provider.dart';
import '../data/foundation_summary_repository.dart';

/// Admin-only More hub exposing settings, language/RTL, theme, and POS operations.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = ref.watch(localeProvider);
    final themeMode = ref.watch(themeModeProvider);
    final session = ref.watch(sessionProvider);
    final summaryAsync = ref.watch(foundationSummaryProvider);
    final backupOverdue = ref.watch(isBackupOverdueProvider);
    final syncBadge = ref.watch(syncBadgeProvider).asData?.value;
    final theme = Theme.of(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    final modules = [
      (
        icon: Icons.assignment_return_outlined,
        title: l10n.returnsTitle,
        route: AppRoutes.returns,
        badge: null,
      ),
      (
        icon: Icons.people_outline,
        title: l10n.moduleCustomers,
        route: AppRoutes.customers,
        badge: null,
      ),
      (
        icon: Icons.local_shipping_outlined,
        title: l10n.moduleSuppliers,
        route: AppRoutes.suppliers,
        badge: null,
      ),
      (
        icon: Icons.fact_check_outlined,
        title: l10n.moduleStockControl,
        route: AppRoutes.stock,
        badge: null,
      ),
      (
        icon: Icons.point_of_sale_outlined,
        title: l10n.moduleShifts,
        route: AppRoutes.shifts,
        badge: null,
      ),
      (
        icon: Icons.manage_accounts_outlined,
        title: l10n.moduleUsers,
        route: AppRoutes.users,
        badge: null,
      ),
      (
        icon: Icons.backup_outlined,
        title: l10n.moduleBackup,
        route: AppRoutes.backup,
        badge: backupOverdue ? '!' : null,
      ),
      (
        icon: Icons.sync_outlined,
        title: l10n.moduleSync,
        route: AppRoutes.sync,
        badge: (syncBadge != null && syncBadge.pendingCount > 0)
            ? '${syncBadge.pendingCount}'
            : null,
      ),
      (
        icon: Icons.qr_code_2_outlined,
        title: l10n.labelsTitle,
        route: AppRoutes.labels,
        badge: null,
      ),
      (
        icon: Icons.help_outline,
        title: l10n.userGuideTitle,
        route: AppRoutes.guide,
        badge: null,
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.moreTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (backupOverdue)
            Card(
              color: theme.colorScheme.errorContainer,
              child: ListTile(
                leading: const Icon(Icons.warning_amber_rounded),
                title: Text(l10n.backupReminderBanner),
                onTap: () => context.go(AppRoutes.backup),
              ),
            ),
          Text(l10n.moreSubtitle, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.languageLabel, style: theme.textTheme.titleLarge),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      ChoiceChip(
                        key: const Key('lang_en_chip'),
                        label: Text(l10n.languageEnglish),
                        selected: locale.languageCode == 'en',
                        onSelected: (_) => ref
                            .read(localeProvider.notifier)
                            .setLocale(const Locale('en')),
                      ),
                      ChoiceChip(
                        key: const Key('lang_ckb_chip'),
                        label: Text(l10n.languageKurdish),
                        selected: locale.languageCode == 'ckb',
                        onSelected: (_) => ref
                            .read(localeProvider.notifier)
                            .setLocale(const Locale('ckb')),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${l10n.layoutDirectionLabel}: ${isRtl ? l10n.directionRtl : l10n.directionLtr}',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const Divider(height: 28),
                  Text(l10n.themeLabel, style: theme.textTheme.titleLarge),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      ChoiceChip(
                        key: const Key('theme_light_chip'),
                        label: Text(l10n.themeLight),
                        selected: themeMode == ThemeMode.light,
                        onSelected: (_) => ref
                            .read(themeModeProvider.notifier)
                            .setThemeMode(ThemeMode.light),
                      ),
                      ChoiceChip(
                        key: const Key('theme_dark_chip'),
                        label: Text(l10n.themeDark),
                        selected: themeMode == ThemeMode.dark,
                        onSelected: (_) => ref
                            .read(themeModeProvider.notifier)
                            .setThemeMode(ThemeMode.dark),
                      ),
                    ],
                  ),
                  const Divider(height: 28),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${l10n.activeRoleLabel}: ${session.isAdmin ? l10n.roleAdmin : l10n.roleCashier} (${session.name})',
                        style: theme.textTheme.titleMedium,
                      ),
                      OutlinedButton(
                        key: const Key('switch_role_cashier_btn'),
                        onPressed: () => ref
                            .read(sessionProvider.notifier)
                            .switchToUser(SeedData.cashierUserId),
                        child: Text(l10n.switchToCashier),
                      ),
                      OutlinedButton.icon(
                        onPressed: () =>
                            ref.read(posLockProvider.notifier).lock(),
                        icon: const Icon(Icons.lock_outline),
                        label: Text(l10n.lockScreenButton),
                      ),
                      FilledButton.tonalIcon(
                        key: const Key('open_printer_settings_btn'),
                        onPressed: () =>
                            showPrinterAndPosSettingsDialog(context),
                        icon: const Icon(Icons.print_outlined),
                        label: Text(l10n.printerSettingsTitle),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                for (final m in modules)
                  ListTile(
                    leading: Icon(m.icon),
                    title: Text(m.title),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (m.badge != null) Badge(label: Text(m.badge!)),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                    onTap: () => context.go(m.route),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: summaryAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.errorLoadingData(err.toString())),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: () =>
                          ref.invalidate(foundationSummaryProvider),
                      child: Text(l10n.retry),
                    ),
                  ],
                ),
                data: (summary) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.databaseOverviewTitle,
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 10),
                    _InfoLine(l10n.shopNameLabel, summary.shopName),
                    _InfoLine(
                      l10n.productsCountLabel,
                      '${summary.productCount}',
                    ),
                    _InfoLine(
                      l10n.categoriesCountLabel,
                      '${summary.categoryCount}',
                    ),
                    _InfoLine(
                      l10n.customersCountLabel,
                      '${summary.customerCount}',
                    ),
                    _InfoLine(
                      l10n.suppliersCountLabel,
                      '${summary.supplierCount}',
                    ),
                    _InfoLine(
                      l10n.stockMovementsCountLabel,
                      '${summary.stockMovementCount}',
                    ),
                    _InfoLine(
                      l10n.settingsCountLabel,
                      '${summary.settingsCount}',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyLarge),
          Text(value, style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    );
  }
}
