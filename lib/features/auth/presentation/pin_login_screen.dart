import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/routing/app_router.dart';
import 'session_provider.dart';

class PinLoginScreen extends ConsumerStatefulWidget {
  const PinLoginScreen({super.key});

  @override
  ConsumerState<PinLoginScreen> createState() => _PinLoginScreenState();
}

class _PinLoginScreenState extends ConsumerState<PinLoginScreen> {
  final _pinCtrl = TextEditingController();
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _pinCtrl.dispose();
    super.dispose();
  }

  void _appendDigit(String digit) {
    if (_pinCtrl.text.length >= 8) return;
    setState(() {
      _error = null;
      _pinCtrl.text = '${_pinCtrl.text}$digit';
    });
  }

  void _backspace() {
    if (_pinCtrl.text.isEmpty) return;
    setState(() {
      _error = null;
      _pinCtrl.text = _pinCtrl.text.substring(0, _pinCtrl.text.length - 1);
    });
  }

  Future<void> _submit() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final l10n = AppLocalizations.of(context);
    try {
      final user = await ref
          .read(sessionProvider.notifier)
          .loginWithPin(_pinCtrl.text);
      if (!mounted) return;
      if (user == null) {
        setState(() => _error = l10n.invalidPinError);
        return;
      }
      _pinCtrl.clear();
      context.go(AppRoutes.sell);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.lock_outline,
                    size: 40,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.pinLoginTitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    key: const Key('pin_login_field'),
                    controller: _pinCtrl,
                    obscureText: true,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      labelText: l10n.enterPinPrompt,
                      errorText: _error,
                    ),
                  ),
                  const SizedBox(height: 14),
                  GridView.count(
                    shrinkWrap: true,
                    crossAxisCount: 3,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 1.9,
                    children: [
                      for (var i = 1; i <= 9; i++)
                        OutlinedButton(
                          onPressed: () => _appendDigit('$i'),
                          child: Text(
                            '$i',
                            style: const TextStyle(fontSize: 18),
                          ),
                        ),
                      OutlinedButton(
                        onPressed: _backspace,
                        child: const Icon(Icons.backspace_outlined),
                      ),
                      OutlinedButton(
                        onPressed: () => _appendDigit('0'),
                        child: const Text('0', style: TextStyle(fontSize: 18)),
                      ),
                      FilledButton(
                        key: const Key('pin_unlock_button'),
                        onPressed: _loading ? null : _submit,
                        child: Text(l10n.loginButton),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
