import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/printing/printer_settings.dart';
import '../../../core/printing/receipt_printer.dart';
import '../../../core/utils/money.dart';
import '../../auth/presentation/session_provider.dart';
import '../data/shifts_repository.dart';

class ShiftsScreen extends ConsumerStatefulWidget {
  const ShiftsScreen({super.key});

  @override
  ConsumerState<ShiftsScreen> createState() => _ShiftsScreenState();
}

class _ShiftsScreenState extends ConsumerState<ShiftsScreen> {
  final _openingCashCtrl = TextEditingController(text: '0.00');
  final _countedCashCtrl = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _openingCashCtrl.dispose();
    _countedCashCtrl.dispose();
    super.dispose();
  }

  Future<void> _openShift() async {
    final l10n = AppLocalizations.of(context);
    final amount = Money.parseToCents(_openingCashCtrl.text);
    if (amount == null || _busy) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.invalidQuantityError)));
      return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(shiftsRepositoryProvider)
          .openShift(
            startingCash: amount,
            userId: ref.read(sessionProvider).id,
          );
      _countedCashCtrl.clear();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addCashMovement(String shiftId, String type) async {
    final l10n = AppLocalizations.of(context);
    final amountCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();
    try {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(type == 'in' ? l10n.cashInButton : l10n.cashOutButton),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: amountCtrl,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: l10n.amountReceivedLabel,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: reasonCtrl,
                decoration: InputDecoration(labelText: l10n.reasonLabel),
              ),
            ],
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
      );
      if (ok != true) return;
      final amount = Money.parseToCents(amountCtrl.text);
      if (amount == null || amount <= 0) return;

      await ref
          .read(shiftsRepositoryProvider)
          .recordCashMovement(
            shiftId: shiftId,
            amount: amount,
            type: type,
            reason: reasonCtrl.text,
            userId: ref.read(sessionProvider).id,
          );
      if (mounted) setState(() {});
    } finally {
      amountCtrl.dispose();
      reasonCtrl.dispose();
    }
  }

  Future<void> _closeShift(
    ShiftSummary summary, {
    required bool printReport,
  }) async {
    final l10n = AppLocalizations.of(context);
    final counted = _countedCashCtrl.text.trim().isEmpty
        ? summary.expectedCash
        : Money.parseToCents(_countedCashCtrl.text);
    if (counted == null || _busy) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.invalidQuantityError)));
      return;
    }
    setState(() => _busy = true);
    try {
      final closed = await ref
          .read(shiftsRepositoryProvider)
          .closeShift(
            shiftId: summary.shift.id,
            countedCash: counted,
            userId: ref.read(sessionProvider).id,
          );
      if (printReport) {
        await ref
            .read(receiptPrinterProvider)
            .printTextDocument(
              title: 'Z-REPORT',
              lines: closed.buildZReportLines(),
              settings: ref.read(printerSettingsProvider),
            );
      }
      _countedCashCtrl.clear();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final openAsync = ref.watch(openShiftProvider);
    final closedAsync = ref.watch(recentClosedShiftsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.shiftsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          openAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text(e.toString()),
            data: (shift) {
              if (shift == null) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.shiftClosedStatus,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          key: const Key('opening_cash_field'),
                          controller: _openingCashCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: l10n.startingCashLabel,
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          key: const Key('open_shift_button'),
                          onPressed: _busy ? null : _openShift,
                          child: Text(l10n.openShiftButton),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return FutureBuilder<ShiftSummary>(
                future: ref
                    .read(shiftsRepositoryProvider)
                    .buildShiftSummary(shift),
                builder: (context, snap) {
                  final summary = snap.data;
                  if (summary == null) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final counted = Money.parseToCents(_countedCashCtrl.text);
                  final diff = counted == null
                      ? null
                      : counted - summary.expectedCash;

                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            l10n.shiftOpenStatus,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${l10n.startingCashLabel}: ${Money.format(shift.startingCash)}',
                          ),
                          Text(
                            '${l10n.cashMethod}: ${Money.format(summary.cashSales)}',
                          ),
                          Text(
                            '${l10n.cardMethod}: ${Money.format(summary.cardSales)}',
                          ),
                          Text(
                            '${l10n.creditMethod}: ${Money.format(summary.creditSales)}',
                          ),
                          Text(
                            '${l10n.expectedCashLabel}: ${Money.format(summary.expectedCash)}',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () =>
                                    _addCashMovement(shift.id, 'in'),
                                icon: const Icon(Icons.add_circle_outline),
                                label: Text(l10n.cashInButton),
                              ),
                              OutlinedButton.icon(
                                onPressed: () =>
                                    _addCashMovement(shift.id, 'out'),
                                icon: const Icon(Icons.remove_circle_outline),
                                label: Text(l10n.cashOutButton),
                              ),
                            ],
                          ),
                          const Divider(height: 24),
                          TextField(
                            key: const Key('counted_cash_field'),
                            controller: _countedCashCtrl,
                            onChanged: (_) => setState(() {}),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: l10n.countedCashLabel,
                            ),
                          ),
                          if (diff != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              '${l10n.differenceLabel}: ${Money.format(diff)}',
                            ),
                          ],
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              FilledButton(
                                key: const Key('close_shift_button'),
                                onPressed: _busy
                                    ? null
                                    : () => _closeShift(
                                        summary,
                                        printReport: false,
                                      ),
                                child: Text(l10n.closeShiftButton),
                              ),
                              OutlinedButton.icon(
                                onPressed: _busy
                                    ? null
                                    : () => _closeShift(
                                        summary,
                                        printReport: true,
                                      ),
                                icon: const Icon(Icons.print_outlined),
                                label: Text(l10n.printZReportButton),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
          const SizedBox(height: 16),
          ...((closedAsync.asData?.value ?? const []).map((s) {
            return Card(
              child: ListTile(
                title: Text(
                  '${s.openedAt.toLocal().toString().substring(0, 16)} • '
                  '${l10n.expectedCashLabel}: ${Money.format(s.expectedCash ?? s.startingCash)}',
                ),
                subtitle: Text(
                  '${l10n.countedCashLabel}: ${Money.format(s.countedCash ?? 0)}',
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.print_outlined),
                  tooltip: l10n.printZReportButton,
                  onPressed: () async {
                    final summary = await ref
                        .read(shiftsRepositoryProvider)
                        .buildShiftSummary(s);
                    await ref
                        .read(receiptPrinterProvider)
                        .printTextDocument(
                          title: 'Z-REPORT',
                          lines: summary.buildZReportLines(),
                          settings: ref.read(printerSettingsProvider),
                        );
                  },
                ),
              ),
            );
          })),
        ],
      ),
    );
  }
}
