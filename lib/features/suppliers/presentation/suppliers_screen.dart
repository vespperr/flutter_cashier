import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/printing/printer_settings.dart';
import '../../../core/printing/receipt_printer.dart';
import '../../../core/utils/money.dart';
import '../../auth/presentation/session_provider.dart';
import '../../products/presentation/products_providers.dart';
import '../data/suppliers_repository.dart';

class SuppliersScreen extends ConsumerWidget {
  const SuppliersScreen({super.key});

  Future<void> _openSupplierDialog(
    BuildContext context,
    WidgetRef ref, {
    Supplier? existing,
  }) async {
    final l10n = AppLocalizations.of(context);
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    String? error;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(l10n.addSupplierButton),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (error != null)
                Text(
                  error!,
                  style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                ),
              TextField(
                controller: nameCtrl,
                autofocus: true,
                decoration: InputDecoration(labelText: l10n.nameLabel),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneCtrl,
                decoration: InputDecoration(labelText: l10n.phoneLabel),
              ),
            ],
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.cancelButton),
            ),
            FilledButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                final res = await ref
                    .read(suppliersRepositoryProvider)
                    .saveSupplier(
                      id: existing?.id,
                      name: nameCtrl.text,
                      phone: phoneCtrl.text,
                    );
                if (!ctx.mounted) return;
                if (res is DuplicateSupplier) {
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
  }

  Future<void> _openPurchaseDialog(
    BuildContext context,
    WidgetRef ref,
    Supplier supplier,
  ) async {
    final l10n = AppLocalizations.of(context);
    final products = await ref
        .read(productRepositoryProvider)
        .getAllActiveProductsForExport();
    if (!context.mounted || products.isEmpty) return;

    var selected = products.first.product;
    final qtyCtrl = TextEditingController(text: '10');
    final costCtrl = TextEditingController(
      text: Money.formatInput(selected.buyPrice ?? selected.sellPrice),
    );
    final paidCtrl = TextEditingController(text: '0.00');
    final lines = <PurchaseLineInput>[];

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text('${l10n.newPurchaseButton} • ${supplier.name}'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: selected.id,
                    isExpanded: true,
                    items: [
                      for (final item in products)
                        DropdownMenuItem(
                          value: item.product.id,
                          child: Text(
                            item.product.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (id) {
                      final found = products
                          .where((p) => p.product.id == id)
                          .firstOrNull;
                      if (found != null) {
                        setLocal(() {
                          selected = found.product;
                          costCtrl.text = Money.formatInput(
                            selected.buyPrice ?? selected.sellPrice,
                          );
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: qtyCtrl,
                          decoration: InputDecoration(
                            labelText: l10n.stockLabel,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: costCtrl,
                          decoration: InputDecoration(
                            labelText: l10n.unitCostLabel,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () {
                          final q = Money.parseQuantityToMilli(qtyCtrl.text);
                          final c = Money.parseToCents(costCtrl.text);
                          if (q == null || q <= 0 || c == null) return;
                          setLocal(() {
                            lines.add(
                              PurchaseLineInput(
                                product: selected,
                                quantityMilli: q,
                                unitCost: c,
                              ),
                            );
                          });
                        },
                        child: Text(l10n.addCategoryButton),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (final l in lines)
                    ListTile(
                      dense: true,
                      title: Text(l.product.name),
                      trailing: Text(Money.format(l.lineTotal)),
                    ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: paidCtrl,
                    decoration: InputDecoration(labelText: l10n.payNowLabel),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.cancelButton),
            ),
            FilledButton(
              onPressed: lines.isEmpty
                  ? null
                  : () async {
                      final paid = Money.parseToCents(paidCtrl.text) ?? 0;
                      await ref
                          .read(suppliersRepositoryProvider)
                          .createPurchase(
                            supplierId: supplier.id,
                            lines: lines,
                            paidAmount: paid,
                            userId: ref.read(sessionProvider).id,
                          );
                      if (ctx.mounted) {
                        Navigator.of(ctx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.purchaseSavedMessage)),
                        );
                      }
                    },
              child: Text(l10n.completePurchaseButton),
            ),
          ],
        ),
      ),
    );
    qtyCtrl.dispose();
    costCtrl.dispose();
    paidCtrl.dispose();
  }

  Future<void> _openReorderList(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final all = await ref
        .read(productRepositoryProvider)
        .getAllActiveProductsForExport();
    final grouped = await ref
        .read(suppliersRepositoryProvider)
        .getLowStockGroupedBySupplier(all);
    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.reorderListButton),
        content: SizedBox(
          width: 440,
          height: 320,
          child: ListView(
            children: [
              for (final entry in grouped.entries) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    entry.key,
                    style: Theme.of(ctx).textTheme.titleMedium,
                  ),
                ),
                for (final item in entry.value)
                  ListTile(
                    dense: true,
                    title: Text(item.product.name),
                    trailing: Text(
                      '${Money.formatQuantityMilli(item.stockMilli)} / ${Money.formatQuantityMilli(item.product.minStockMilli)}',
                    ),
                  ),
              ],
            ],
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: () async {
              final lines = <String>[
                for (final entry in grouped.entries) ...[
                  '=== ${entry.key} ===',
                  for (final item in entry.value)
                    '${item.product.name}: ${Money.formatQuantityMilli(item.stockMilli)}',
                ],
              ];
              await ref
                  .read(receiptPrinterProvider)
                  .printTextDocument(
                    title: l10n.reorderListButton,
                    lines: lines,
                    settings: ref.read(printerSettingsProvider),
                  );
            },
            child: Text(l10n.printStatementButton),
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
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final stream = ref.watch(suppliersRepositoryProvider).watchSuppliers();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.suppliersTitle),
        actions: [
          OutlinedButton(
            onPressed: () => _openReorderList(context, ref),
            child: Text(l10n.reorderListButton),
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: () => _openSupplierDialog(context, ref),
              icon: const Icon(Icons.add),
              label: Text(l10n.addSupplierButton),
            ),
          ),
        ],
      ),
      body: StreamBuilder<List<Supplier>>(
        stream: stream,
        builder: (context, snapshot) {
          final list = snapshot.data ?? const [];
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (_, idx) {
              final s = list[idx];
              return Card(
                child: ListTile(
                  title: Text(s.name),
                  subtitle: Text(
                    '${s.phone ?? '-'} • ${l10n.balanceLabel}: ${Money.format(s.balance)}',
                  ),
                  trailing: Wrap(
                    spacing: 8,
                    children: [
                      FilledButton(
                        onPressed: () => _openPurchaseDialog(context, ref, s),
                        child: Text(l10n.newPurchaseButton),
                      ),
                      if (s.balance > 0)
                        OutlinedButton(
                          onPressed: () => ref
                              .read(suppliersRepositoryProvider)
                              .recordSupplierPayment(
                                supplierId: s.id,
                                amount: s.balance,
                                method: 'cash',
                                userId: ref.read(sessionProvider).id,
                              ),
                          child: Text(l10n.recordPaymentButton),
                        ),
                    ],
                  ),
                  onTap: () => _openSupplierDialog(context, ref, existing: s),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
