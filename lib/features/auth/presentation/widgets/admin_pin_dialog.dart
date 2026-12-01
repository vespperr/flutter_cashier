import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../domain/session_user.dart';
import '../session_provider.dart';

/// Prompts for an Admin/approver PIN and returns the verified [SessionUser] or `null`.
Future<SessionUser?> showAdminPinDialog(
  BuildContext context,
  WidgetRef ref, {
  String requiredPermission = 'price.override',
  String? subtitle,
}) {
  return showDialog<SessionUser>(
    context: context,
    builder: (_) => _AdminPinDialog(
      requiredPermission: requiredPermission,
      subtitle: subtitle,
    ),
  );
}

class _AdminPinDialog extends ConsumerStatefulWidget {
  const _AdminPinDialog({required this.requiredPermission, this.subtitle});

  final String requiredPermission;
  final String? subtitle;

  @override
  ConsumerState<_AdminPinDialog> createState() => _AdminPinDialogState();
}

class _AdminPinDialogState extends ConsumerState<_AdminPinDialog> {
  final _pinController = TextEditingController();
  String? _error;
  bool _checking = false;

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_checking) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _checking = true;
      _error = null;
    });

    final approved = await ref
        .read(authRepositoryProvider)
        .verifyApproverPin(
          pin: _pinController.text,
          requiredPermission: widget.requiredPermission,
        );
    if (!mounted) return;
    if (approved != null) {
      Navigator.of(context).pop(approved);
      return;
    }
    setState(() {
      _checking = false;
      _error = l10n.invalidPinError;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.adminPinRequiredTitle),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.subtitle != null) ...[
              Text(widget.subtitle!),
              const SizedBox(height: 10),
            ],
            TextField(
              key: const Key('admin_pin_input'),
              controller: _pinController,
              autofocus: true,
              obscureText: true,
              keyboardType: TextInputType.number,
              onSubmitted: (_) => _verify(),
              decoration: InputDecoration(
                labelText: l10n.enterAdminPinLabel,
                errorText: _error,
              ),
            ),
          ],
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: _checking ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancelButton),
        ),
        FilledButton(
          key: const Key('admin_pin_confirm_btn'),
          onPressed: _checking ? null : _verify,
          child: Text(l10n.loginButton),
        ),
      ],
    );
  }
}
