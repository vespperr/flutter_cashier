import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/seed_data.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../data/auth_repository.dart';
import 'session_provider.dart';

class UsersRolesScreen extends ConsumerStatefulWidget {
  const UsersRolesScreen({super.key});

  @override
  ConsumerState<UsersRolesScreen> createState() => _UsersRolesScreenState();
}

class _UsersRolesScreenState extends ConsumerState<UsersRolesScreen> {
  Future<void> _openUserDialog({UserWithRole? existing}) async {
    final l10n = AppLocalizations.of(context);
    final roles = await ref.read(authRepositoryProvider).listRoles();
    if (!mounted || roles.isEmpty) return;

    final nameCtrl = TextEditingController(text: existing?.user.name ?? '');
    final pinCtrl = TextEditingController();
    var selectedRoleId = existing?.user.roleId ?? roles.last.id;
    var active = existing?.user.isActive ?? true;

    try {
      final saved = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setState) => AlertDialog(
            title: Text(
              existing == null ? l10n.addUserButton : existing.user.name,
            ),
            content: SizedBox(
              width: 380,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: InputDecoration(labelText: l10n.nameLabel),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: pinCtrl,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: l10n.pinLabel),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: selectedRoleId,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l10n.roleLabel),
                    items: [
                      for (final r in roles)
                        DropdownMenuItem(
                          value: r.id,
                          child: Text(r.name, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => selectedRoleId = v);
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: active,
                    onChanged: (v) => setState(() => active = v),
                    title: Text(l10n.activeLabel),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(l10n.cancelButton),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: Text(l10n.saveButton),
              ),
            ],
          ),
        ),
      );
      if (saved != true) return;
      await ref
          .read(authRepositoryProvider)
          .saveUser(
            id: existing?.user.id,
            name: nameCtrl.text,
            roleId: selectedRoleId,
            pin: pinCtrl.text,
            isActive: active,
            actorUserId: ref.read(sessionProvider).id,
          );
      if (mounted) setState(() {});
    } finally {
      nameCtrl.dispose();
      pinCtrl.dispose();
    }
  }

  Future<void> _editRolePermissions(Role role) async {
    final l10n = AppLocalizations.of(context);
    final repo = ref.read(authRepositoryProvider);
    final enabled = await repo.getRolePermissions(role.id);
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('${role.name} - ${l10n.permissionsLabel}'),
          content: SizedBox(
            width: 420,
            height: 360,
            child: ListView(
              children: [
                for (final key in SeedData.allPermissions)
                  CheckboxListTile(
                    value: enabled.contains(key),
                    title: Text(key),
                    onChanged: role.id == SeedData.adminRoleId
                        ? null
                        : (checked) async {
                            final next = checked ?? false;
                            await repo.toggleRolePermission(
                              roleId: role.id,
                              permissionKey: key,
                              enabled: next,
                              actorUserId: ref.read(sessionProvider).id,
                            );
                            setState(() {
                              if (next) {
                                enabled.add(key);
                              } else {
                                enabled.remove(key);
                              }
                            });
                          },
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.saveButton),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final repo = ref.watch(authRepositoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.usersAndRolesTitle),
        actions: [
          FilledButton.icon(
            onPressed: () => _openUserDialog(),
            icon: const Icon(Icons.person_add_outlined),
            label: Text(l10n.addUserButton),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: FutureBuilder<(List<UserWithRole>, List<Role>)>(
        future: Future.wait([
          repo.listUsers(),
          repo.listRoles(),
        ]).then((r) => (r[0] as List<UserWithRole>, r[1] as List<Role>)),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final (users, roles) = snap.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final u in users)
                Card(
                  child: ListTile(
                    title: Text(u.user.name),
                    subtitle: Text(
                      '${u.role.name} • ${u.user.isActive ? l10n.activeLabel : l10n.inactiveBadge}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                          onPressed: () => ref
                              .read(sessionProvider.notifier)
                              .switchToUser(u.user.id),
                          child: Text(l10n.switchUserButton),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _openUserDialog(existing: u),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              Text(
                l10n.permissionsLabel,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              for (final r in roles)
                Card(
                  child: ListTile(
                    title: Text(r.name),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _editRolePermissions(r),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
