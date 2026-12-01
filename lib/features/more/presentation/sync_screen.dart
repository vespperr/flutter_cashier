import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/seed_data.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/sync/sync_service.dart';
import '../data/settings_repository.dart';

class SyncScreen extends ConsumerStatefulWidget {
  const SyncScreen({super.key});

  @override
  ConsumerState<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends ConsumerState<SyncScreen> {
  final _urlCtrl = TextEditingController();
  bool _initialized = false;
  bool _syncing = false;

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _syncNow() async {
    if (_syncing) return;
    setState(() => _syncing = true);
    try {
      await ref
          .read(settingsRepositoryProvider)
          .setSetting(SettingKeys.syncServerUrl, _urlCtrl.text.trim());
      final result = await ref
          .read(syncServiceProvider)
          .syncNow(overrideServerUrl: _urlCtrl.text.trim());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.errorMessage ??
                'Pushed ${result.pushedCount}, Pulled ${result.pulledProductsCount}',
          ),
        ),
      );
      setState(() {});
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final badgeAsync = ref.watch(syncBadgeProvider);
    final settings = ref.watch(allSettingsProvider).asData?.value ?? const {};
    if (!_initialized && settings.isNotEmpty) {
      _urlCtrl.text = settings[SettingKeys.syncServerUrl] ?? '';
      _initialized = true;
    }

    final badge = badgeAsync.asData?.value;
    final statusColor = switch (badge?.level) {
      SyncIndicatorLevel.synced => Colors.green,
      SyncIndicatorLevel.pending => Colors.amber.shade700,
      SyncIndicatorLevel.error => Colors.red,
      null => Colors.grey,
    };
    final statusText = switch (badge?.level) {
      SyncIndicatorLevel.synced => l10n.syncStatusSynced,
      SyncIndicatorLevel.pending => l10n.syncStatusPending(badge!.pendingCount),
      SyncIndicatorLevel.error => l10n.syncStatusError,
      null => l10n.syncStatusSynced,
    };

    return Scaffold(
      appBar: AppBar(title: Text(l10n.syncTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: CircleAvatar(backgroundColor: statusColor, radius: 8),
              title: Text(statusText),
              subtitle: badge?.lastError != null
                  ? Text(badge!.lastError!)
                  : null,
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _urlCtrl,
                    decoration: InputDecoration(
                      labelText: l10n.syncServerUrlLabel,
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _syncing ? null : _syncNow,
                    icon: const Icon(Icons.sync),
                    label: Text(l10n.syncNowButton),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          FutureBuilder<Map<String, Object?>>(
            future: ref.read(syncServiceProvider).buildOwnerDashboardSnapshot(),
            builder: (context, snap) {
              if (!snap.hasData) return const SizedBox.shrink();
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SelectableText(
                    const JsonEncoder.withIndent('  ').convert(snap.data),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
