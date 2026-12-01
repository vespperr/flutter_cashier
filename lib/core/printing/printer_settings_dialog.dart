import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/more/data/settings_repository.dart';
import '../database/seed_data.dart';
import '../l10n/generated/app_localizations.dart';
import '../utils/money.dart';
import 'printer_settings.dart';
import 'receipt_printer.dart';

Future<void> showPrinterAndPosSettingsDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) => const PrinterSettingsDialog(),
  );
}

class PrinterSettingsDialog extends ConsumerStatefulWidget {
  const PrinterSettingsDialog({super.key});

  @override
  ConsumerState<PrinterSettingsDialog> createState() =>
      _PrinterSettingsDialogState();
}

class _PrinterSettingsDialogState extends ConsumerState<PrinterSettingsDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _shopNameCtrl;
  late final TextEditingController _shopSubtitleCtrl;
  late final TextEditingController _footerCtrl;
  late final TextEditingController _hostCtrl;
  late final TextEditingController _portCtrl;
  late final TextEditingController _devicePathCtrl;
  late final TextEditingController _scalePrefixCtrl;
  late final TextEditingController _scaleItemDigitsCtrl;
  late final TextEditingController _scaleValueDigitsCtrl;
  late final TextEditingController _roundingCtrl;
  late final TextEditingController _cashierDiscountCtrl;
  late final TextEditingController _returnPinLimitCtrl;
  late final TextEditingController _autoLockCtrl;

  late PrinterConnectionType _connectionType;
  late bool _showQr;
  late bool _openDrawer;
  late String _scaleMode;
  bool _saving = false;
  bool _testing = false;

  @override
  void initState() {
    super.initState();
    final printer = ref.read(printerSettingsProvider);
    final settings = ref.read(allSettingsProvider).asData?.value ?? const {};

    _shopNameCtrl = TextEditingController(text: printer.shopName);
    _shopSubtitleCtrl = TextEditingController(text: printer.shopSubtitle);
    _footerCtrl = TextEditingController(text: printer.receiptFooter);
    _hostCtrl = TextEditingController(text: printer.host);
    _portCtrl = TextEditingController(text: printer.port.toString());
    _devicePathCtrl = TextEditingController(text: printer.devicePath);

    _connectionType = printer.connectionType;
    _showQr = printer.showQr;
    _openDrawer = printer.openCashDrawerOnCash;

    _scalePrefixCtrl = TextEditingController(
      text: settings[SettingKeys.scaleBarcodePrefix] ?? '2',
    );
    _scaleMode = settings[SettingKeys.scaleBarcodeMode] ?? 'price';
    _scaleItemDigitsCtrl = TextEditingController(
      text: settings[SettingKeys.scaleItemDigits] ?? '5',
    );
    _scaleValueDigitsCtrl = TextEditingController(
      text: settings[SettingKeys.scaleValueDigits] ?? '5',
    );
    _roundingCtrl = TextEditingController(
      text: settings[SettingKeys.roundingUnit] ?? '0',
    );
    final discountBps =
        int.tryParse(settings[SettingKeys.cashierMaxDiscountBps] ?? '') ?? 1000;
    _cashierDiscountCtrl = TextEditingController(
      text: Money.formatBps(discountBps),
    );
    _returnPinLimitCtrl = TextEditingController(
      text: settings[SettingKeys.returnPinThreshold] ?? '2000',
    );
    _autoLockCtrl = TextEditingController(
      text: settings[SettingKeys.autoLockMinutes] ?? '0',
    );
  }

  @override
  void dispose() {
    _shopNameCtrl.dispose();
    _shopSubtitleCtrl.dispose();
    _footerCtrl.dispose();
    _hostCtrl.dispose();
    _portCtrl.dispose();
    _devicePathCtrl.dispose();
    _scalePrefixCtrl.dispose();
    _scaleItemDigitsCtrl.dispose();
    _scaleValueDigitsCtrl.dispose();
    _roundingCtrl.dispose();
    _cashierDiscountCtrl.dispose();
    _returnPinLimitCtrl.dispose();
    _autoLockCtrl.dispose();
    super.dispose();
  }

  PrinterSettings _draftPrinterSettings() {
    return PrinterSettings(
      shopName: _shopNameCtrl.text.trim().isEmpty
          ? 'Fresh Mini-Market'
          : _shopNameCtrl.text.trim(),
      shopSubtitle: _shopSubtitleCtrl.text.trim(),
      receiptFooter: _footerCtrl.text.trim(),
      showQr: _showQr,
      connectionType: _connectionType,
      host: _hostCtrl.text.trim(),
      port: int.tryParse(_portCtrl.text.trim()) ?? 9100,
      devicePath: _devicePathCtrl.text.trim(),
      openCashDrawerOnCash: _openDrawer,
    );
  }

  Future<void> _save() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      final repo = ref.read(settingsRepositoryProvider);
      await savePrinterSettings(repo, _draftPrinterSettings());

      await repo.setSetting(
        SettingKeys.scaleBarcodePrefix,
        _scalePrefixCtrl.text.trim().isEmpty
            ? '2'
            : _scalePrefixCtrl.text.trim(),
      );
      await repo.setSetting(SettingKeys.scaleBarcodeMode, _scaleMode);
      await repo.setSetting(
        SettingKeys.scaleItemDigits,
        (int.tryParse(_scaleItemDigitsCtrl.text.trim()) ?? 5)
            .clamp(3, 8)
            .toString(),
      );
      await repo.setSetting(
        SettingKeys.scaleValueDigits,
        (int.tryParse(_scaleValueDigitsCtrl.text.trim()) ?? 5)
            .clamp(3, 8)
            .toString(),
      );
      await repo.setSetting(
        SettingKeys.roundingUnit,
        (int.tryParse(_roundingCtrl.text.trim()) ?? 0)
            .clamp(0, 1000)
            .toString(),
      );
      final bps = Money.parsePercentToBps(_cashierDiscountCtrl.text) ?? 1000;
      await repo.setSetting(
        SettingKeys.cashierMaxDiscountBps,
        bps.clamp(0, 10000).toString(),
      );
      await repo.setSetting(
        SettingKeys.returnPinThreshold,
        (int.tryParse(_returnPinLimitCtrl.text.trim()) ?? 2000)
            .clamp(0, 10000000)
            .toString(),
      );
      await repo.setSetting(
        SettingKeys.autoLockMinutes,
        (int.tryParse(_autoLockCtrl.text.trim()) ?? 0).clamp(0, 480).toString(),
      );

      if (mounted) {
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _testPrint() async {
    if (_testing) return;
    setState(() => _testing = true);
    final l10n = AppLocalizations.of(context);
    try {
      final result = await ref
          .read(receiptPrinterProvider)
          .printTestPage(_draftPrinterSettings());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.success
                ? l10n.printSuccessNotice
                : (result.errorMessage ?? l10n.printSuccessNotice),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _openDrawerNow() async {
    if (_testing) return;
    setState(() => _testing = true);
    final l10n = AppLocalizations.of(context);
    try {
      final result = await ref
          .read(receiptPrinterProvider)
          .openCashDrawer(_draftPrinterSettings());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.success
                ? l10n.printSuccessNotice
                : (result.errorMessage ?? l10n.printSuccessNotice),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return AlertDialog(
      title: Text(l10n.printerSettingsTitle),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _shopNameCtrl,
                  decoration: InputDecoration(labelText: l10n.appTitle),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _shopSubtitleCtrl,
                  decoration: InputDecoration(labelText: l10n.noteLabel),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _footerCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.receiptFooterLabel,
                  ),
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _showQr,
                  onChanged: (v) => setState(() => _showQr = v),
                  title: Text(l10n.receiptShowQrLabel),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _openDrawer,
                  onChanged: (v) => setState(() => _openDrawer = v),
                  title: Text(l10n.openDrawerOnCashLabel),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<PrinterConnectionType>(
                  initialValue: _connectionType,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: l10n.printerConnectionLabel,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: PrinterConnectionType.none,
                      child: Text(
                        l10n.printerNone,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    DropdownMenuItem(
                      value: PrinterConnectionType.network,
                      child: Text(
                        l10n.printerNetwork,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    DropdownMenuItem(
                      value: PrinterConnectionType.devicePath,
                      child: Text(
                        l10n.printerDevicePath,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _connectionType = v);
                  },
                ),
                if (_connectionType == PrinterConnectionType.network) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextFormField(
                          controller: _hostCtrl,
                          decoration: InputDecoration(
                            labelText: l10n.printerIpLabel,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _portCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: l10n.printerPortLabel,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (_connectionType == PrinterConnectionType.devicePath) ...[
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _devicePathCtrl,
                    decoration: InputDecoration(
                      labelText: l10n.printerPathLabel,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _testing ? null : _testPrint,
                      icon: const Icon(Icons.print_outlined),
                      label: Text(l10n.testPrintButton),
                    ),
                    OutlinedButton.icon(
                      onPressed: _testing ? null : _openDrawerNow,
                      icon: const Icon(Icons.point_of_sale_outlined),
                      label: Text(l10n.openDrawerButton),
                    ),
                  ],
                ),
                const Divider(height: 28),
                Text(
                  l10n.scaleSettingsTitle,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _scalePrefixCtrl,
                        decoration: InputDecoration(
                          labelText: l10n.scalePrefixLabel,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        initialValue: _scaleMode,
                        isExpanded: true,
                        items: [
                          DropdownMenuItem(
                            value: 'price',
                            child: Text(
                              l10n.scaleModePrice,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'weight',
                            child: Text(
                              l10n.scaleModeWeight,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _scaleMode = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _roundingCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: l10n.roundingRuleLabel,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _cashierDiscountCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: l10n.cashierDiscountLimitLabel,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _returnPinLimitCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: l10n.returnPinLimitLabel,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _autoLockCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: l10n.autoLockMinutesLabel,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancelButton),
        ),
        FilledButton(
          key: const Key('save_printer_settings_button'),
          onPressed: _saving ? null : _save,
          child: Text(l10n.saveButton),
        ),
      ],
    );
  }
}
