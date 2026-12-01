import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/seed_data.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/utils/money.dart';
import '../../auth/presentation/session_provider.dart';
import '../../auth/presentation/widgets/admin_pin_dialog.dart';
import '../../more/data/settings_repository.dart';
import '../data/returns_repository.dart';

class ReturnsScreen extends ConsumerStatefulWidget {
  const ReturnsScreen({super.key});

  @override
  ConsumerState<ReturnsScreen> createState() => _ReturnsScreenState();
}

class _ReturnsScreenState extends ConsumerState<ReturnsScreen> {
  final _receiptController = TextEditingController();
  final _reasonController = TextEditingController();
  ReturnableSale? _sale;
  final Map<String, TextEditingController> _qtyControllers = {};
  String _refundMethod = 'cash';
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _receiptController.dispose();
    _reasonController.dispose();
    for (final c in _qtyControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _lookupSale() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    final found = await ref
        .read(returnsRepositoryProvider)
        .findSaleByReceiptOrId(_receiptController.text);
    if (!mounted) return;
    for (final c in _qtyControllers.values) {
      c.dispose();
    }
    _qtyControllers.clear();

    if (found != null) {
      for (final line in found.lines) {
        _qtyControllers[line.saleItem.id] = TextEditingController(
          text: Money.formatQuantityMilli(
            line.remainingMilli > 0 ? line.remainingMilli : 0,
          ),
        );
      }
    }

    setState(() {
      _busy = false;
      _sale = found;
      _refundMethod = 'cash';
      if (found == null) _error = l10n.saleNotFoundError;
    });
  }

  Future<void> _submitReturn() async {
    final sale = _sale;
    if (sale == null || _busy) return;
    final l10n = AppLocalizations.of(context);

    final inputs = <ReturnLineInput>[];
    var totalRefund = 0;
    for (final line in sale.lines) {
      final ctrl = _qtyControllers[line.saleItem.id];
      final requestedMilli = Money.parseQuantityToMilli(ctrl?.text ?? '0') ?? 0;
      if (requestedMilli <= 0) continue;
      final clamped = requestedMilli > line.remainingMilli
          ? line.remainingMilli
          : requestedMilli;
      if (clamped <= 0) continue;
      final refundAmt =
          (line.saleItem.lineTotal * clamped +
              (line.saleItem.quantityMilli ~/ 2)) ~/
          line.saleItem.quantityMilli;
      totalRefund += refundAmt;
      inputs.add(
        ReturnLineInput(
          saleItem: line.saleItem,
          quantityMilli: clamped,
          refundAmount: refundAmt,
        ),
      );
    }
    if (inputs.isEmpty) return;

    final session = ref.read(sessionProvider);
    final settings = ref.read(allSettingsProvider).asData?.value ?? const {};
    final threshold =
        int.tryParse(settings[SettingKeys.returnPinThreshold] ?? '') ?? 2000;

    String? approvedBy;
    if (!session.hasPermission('returns.approve') || totalRefund > threshold) {
      if (!session.isAdmin) {
        final approver = await showAdminPinDialog(
          context,
          ref,
          requiredPermission: 'returns.approve',
        );
        if (approver == null || !mounted) return;
        approvedBy = approver.id;
      } else {
        approvedBy = session.id;
      }
    }

    setState(() => _busy = true);
    try {
      await ref
          .read(returnsRepositoryProvider)
          .processReturn(
            originalSale: sale.sale,
            lines: inputs,
            refundMethod: _refundMethod,
            reason: _reasonController.text,
            userId: session.id,
            approvedByUserId: approvedBy,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.returnSavedMessage)));
      setState(() {
        _sale = null;
        _receiptController.clear();
        _reasonController.clear();
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sale = _sale;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.returnsTitle)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('returns_receipt_input'),
                    controller: _receiptController,
                    autofocus: true,
                    onSubmitted: (_) => _lookupSale(),
                    decoration: InputDecoration(
                      labelText: l10n.findReceiptHint,
                      errorText: _error,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  height: 54,
                  child: FilledButton(
                    key: const Key('returns_find_btn'),
                    onPressed: _busy ? null : _lookupSale,
                    child: Text(l10n.findButton),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (sale != null)
              Expanded(
                child: ListView(
                  children: [
                    Card(
                      child: ListTile(
                        title: Text(sale.sale.receiptNumber),
                        subtitle: Text(
                          '${l10n.totalLabel}: ${Money.format(sale.sale.totalAmount)}',
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final line in sale.lines)
                      Card(
                        child: ListTile(
                          title: Text(line.saleItem.productName),
                          subtitle: Text(
                            '${Money.formatQuantityMilli(line.remainingMilli)} max • ${Money.format(line.saleItem.unitPrice)}',
                          ),
                          trailing: SizedBox(
                            width: 110,
                            child: TextField(
                              controller: _qtyControllers[line.saleItem.id],
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[0-9.]'),
                                ),
                              ],
                              enabled: line.remainingMilli > 0,
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      children: [
                        ChoiceChip(
                          label: Text(l10n.refundCash),
                          selected: _refundMethod == 'cash',
                          onSelected: (_) =>
                              setState(() => _refundMethod = 'cash'),
                        ),
                        if (sale.sale.customerId != null)
                          ChoiceChip(
                            label: Text(l10n.refundCredit),
                            selected: _refundMethod == 'credit',
                            onSelected: (_) =>
                                setState(() => _refundMethod = 'credit'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _reasonController,
                      decoration: InputDecoration(labelText: l10n.reasonLabel),
                    ),
                    const SizedBox(height: 14),
                    FilledButton(
                      key: const Key('returns_submit_btn'),
                      onPressed: _busy ? null : _submitReturn,
                      child: Text(l10n.processReturnButton),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
