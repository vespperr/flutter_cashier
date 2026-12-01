import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/backup/encrypted_backup_service.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/database/seed_data.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../more/data/settings_repository.dart';

class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  final _passphraseCtrl = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _passphraseCtrl.dispose();
    super.dispose();
  }

  Future<void> _createBackup() async {
    final l10n = AppLocalizations.of(context);
    final pass = _passphraseCtrl.text;
    if (pass.trim().length < 4 || _busy) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.invalidPinError)));
      return;
    }
    setState(() => _busy = true);
    try {
      final path = await ref
          .read(encryptedBackupServiceProvider)
          .exportLiveDatabaseEncrypted(
            db: ref.read(appDatabaseProvider),
            settings: ref.read(settingsRepositoryProvider),
            passphrase: pass,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${l10n.backupCreatedNotice}: $path')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreBackup() async {
    final l10n = AppLocalizations.of(context);
    final pass = _passphraseCtrl.text;
    if (pass.trim().length < 4 || _busy) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.invalidPinError)));
      return;
    }
    setState(() => _busy = true);
    try {
      final file = await FilePicker.pickFile(type: FileType.any);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final docsDir = await getApplicationSupportDirectory();
      final dbPath = p.join(docsDir.path, 'market_pos.sqlite');
      await ref
          .read(encryptedBackupServiceProvider)
          .restoreEncryptedBytesToFile(
            encryptedBytes: bytes,
            passphrase: pass,
            targetDbPath: dbPath,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.backupRestoredNotice)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final overdue = ref.watch(isBackupOverdueProvider);
    final settings = ref.watch(allSettingsProvider).asData?.value ?? const {};
    final lastBackup = settings[SettingKeys.lastBackupAtUtc];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.backupRestoreTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (overdue)
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded),
                    const SizedBox(width: 10),
                    Expanded(child: Text(l10n.backupReminderBanner)),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (lastBackup != null) ...[
                    Text(lastBackup),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    key: const Key('backup_passphrase_field'),
                    controller: _passphraseCtrl,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: l10n.backupPasswordLabel,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _busy ? null : _createBackup,
                    icon: const Icon(Icons.backup_outlined),
                    label: Text(l10n.createBackupButton),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _restoreBackup,
                    icon: const Icon(Icons.restore_outlined),
                    label: Text(l10n.restoreBackupButton),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
