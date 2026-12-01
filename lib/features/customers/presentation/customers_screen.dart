import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/printing/printer_settings.dart';
import '../../../core/printing/receipt_printer.dart';
import '../../../core/utils/money.dart';
import '../../auth/presentation/session_provider.dart';
import '../data/customers_repository.dart';

class CustomersScreen extends ConsumerStatefulWidget {
  const CustomersScreen({super.key});

  @override
  ConsumerState<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends ConsumerState<CustomersScreen> {
  String _query = '';
  bool _owesOnly = false;

  Future<void> _openEditor({Customer? existing}) async {
    final l10n = AppLocalizations.of(context);
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final limitCtrl = TextEditingController(
      text: existing != null && existing.creditLimit > 0
          ? Money.formatInput(existing.creditLimit)
          : '0.00',
    );
    String? error;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(l10n.addCustomerButton),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    error!,
                    style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                  ),
                ),
              TextField(
                key: const Key('customer_name_field'),
                controller: nameCtrl,
                autofocus: true,
                decoration: InputDecoration(labelText: l10n.nameLabel),
              ),
              const SizedBox(height: 10),
              TextField(
                key: const Key('customer_phone_field'),
                controller: phoneCtrl,
                decoration: InputDecoration(labelText: l10n.phoneLabel),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: limitCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: l10n.creditLimitLabel),
              ),
            ],
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.cancelButton),
            ),
            FilledButton(
              key: const Key('customer_save_btn'),
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty ||
                    phoneCtrl.text.trim().isEmpty) {
                  return;
                }
                final limit = Money.parseToCents(limitCtrl.text) ?? 0;
                final res = await ref
                    .read(customersRepositoryProvider)
                    .saveCustomer(
                      id: existing?.id,
                      name: nameCtrl.text,
                      phone: phoneCtrl.text,
                      creditLimit: limit,
                    );
                if (!ctx.mounted) return;
                if (res is DuplicateCustomerPhone) {
                  setLocal(() => error = l10n.alreadyExistsMessage);
                } else {
                  Navigator.of(ctx).pop();
                }
              },
              child: Text(l10n.saveButton),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    phoneCtrl.dispose();
    limitCtrl.dispose();
  }

  Future<void> _openPayDebt(Customer customer) async {
    final l10n = AppLocalizations.of(context);
    final amtCtrl = TextEditingController(
      text: Money.formatInput(customer.balance),
    );
    var method = 'cash';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text('${l10n.recordPaymentButton}: ${customer.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: Text(l10n.cashMethod),
                    selected: method == 'cash',
                    onSelected: (_) => setLocal(() => method = 'cash'),
                  ),
                  ChoiceChip(
                    label: Text(l10n.cardMethod),
                    selected: method == 'card',
                    onSelected: (_) => setLocal(() => method = 'card'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                key: const Key('debt_payment_amount_field'),
                controller: amtCtrl,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: l10n.amountReceivedLabel,
                ),
              ),
            ],
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.cancelButton),
            ),
            FilledButton(
              key: const Key('debt_payment_save_btn'),
              onPressed: () async {
                final amt = Money.parseToCents(amtCtrl.text);
                if (amt == null || amt <= 0) return;
                await ref
                    .read(customersRepositoryProvider)
                    .recordPayment(
                      customerId: customer.id,
                      amount: amt,
                      method: method,
                      userId: ref.read(sessionProvider).id,
                    );
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: Text(l10n.saveButton),
            ),
          ],
        ),
      ),
    );
    amtCtrl.dispose();
  }

  Future<void> _openStatement(Customer customer) async {
    final l10n = AppLocalizations.of(context);
    final entries = await ref
        .read(customersRepositoryProvider)
        .getStatement(customer.id);
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${customer.name} • ${l10n.statementButton}'),
        content: SizedBox(
          width: 460,
          height: 320,
          child: ListView.separated(
            itemCount: entries.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (_, idx) {
              final e = entries[idx];
              return ListTile(
                title: Text(e.description),
                subtitle: Text(
                  e.timestampUtc.toLocal().toString().substring(0, 16),
                ),
                trailing: Text(Money.format(e.amountDelta)),
              );
            },
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: () async {
              final lines = [
                '${customer.name} (${customer.phone})',
                for (final e in entries)
                  '${e.description}  ${Money.format(e.amountDelta)}',
                '${l10n.balanceLabel}: ${Money.format(customer.balance)}',
              ];
              await ref
                  .read(receiptPrinterProvider)
                  .printTextDocument(
                    title: l10n.statementButton,
                    lines: lines,
                    settings: ref.read(printerSettingsProvider),
                  );
            },
            child: Text(l10n.printStatementButton),
          ),
          OutlinedButton(
            onPressed: () async {
              final buf = StringBuffer('date,description,amount\n');
              for (final e in entries) {
                buf.writeln(
                  '${e.timestampUtc.toIso8601String()},"${e.description}",${Money.formatInput(e.amountDelta)}',
                );
              }
              await FilePicker.saveFile(
                fileName: 'statement_${customer.phone}.csv',
                bytes: Uint8List.fromList(utf8.encode(buf.toString())),
                mimeType: 'text/csv',
              );
            },
            child: Text(l10n.exportStatementButton),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.cancelButton),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final stream = ref
        .watch(customersRepositoryProvider)
        .watchCustomers(query: _query, owesOnly: _owesOnly);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.customersTitle),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: FilledButton.icon(
              key: const Key('customers_add_btn'),
              onPressed: () => _openEditor(),
              icon: const Icon(Icons.add),
              label: Text(l10n.addCustomerButton),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      labelText: l10n.nameLabel,
                      prefixIcon: const Icon(Icons.search),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                FilterChip(
                  label: Text(l10n.owesFilter),
                  selected: _owesOnly,
                  onSelected: (v) => setState(() => _owesOnly = v),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: StreamBuilder<List<Customer>>(
                stream: stream,
                builder: (context, snapshot) {
                  final list = snapshot.data ?? const [];
                  return ListView.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, idx) {
                      final c = list[idx];
                      return Card(
                        child: ListTile(
                          title: Text(c.name),
                          subtitle: Text(
                            '${c.phone}  •  ${l10n.balanceLabel}: ${Money.format(c.balance)}',
                          ),
                          trailing: Wrap(
                            spacing: 8,
                            children: [
                              OutlinedButton(
                                onPressed: () => _openStatement(c),
                                child: Text(l10n.statementButton),
                              ),
                              if (c.balance > 0)
                                FilledButton(
                                  onPressed: () => _openPayDebt(c),
                                  child: Text(l10n.recordPaymentButton),
                                ),
                            ],
                          ),
                          onTap: () => _openEditor(existing: c),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
