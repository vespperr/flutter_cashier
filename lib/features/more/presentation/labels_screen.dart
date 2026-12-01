import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/printing/printer_settings.dart';
import '../../../core/printing/receipt_printer.dart';
import '../../../core/utils/money.dart';
import '../../products/domain/product_models.dart';
import '../../products/presentation/products_providers.dart';

class LabelsScreen extends ConsumerStatefulWidget {
  const LabelsScreen({super.key});

  @override
  ConsumerState<LabelsScreen> createState() => _LabelsScreenState();
}

class _LabelsScreenState extends ConsumerState<LabelsScreen> {
  final _searchCtrl = TextEditingController();
  final Set<String> _selectedIds = <String>{};

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<Uint8List> buildLabelsPdfBytes(List<ProductListItem> items) {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        build: (context) => [
          pw.Wrap(
            spacing: 12,
            runSpacing: 12,
            children: items
                .map((item) {
                  final barcode =
                      item.primaryBarcode ?? item.product.id.substring(0, 8);
                  return pw.Container(
                    width: 155,
                    padding: const pw.EdgeInsets.all(8),
                    decoration: pw.BoxDecoration(border: pw.Border.all()),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          item.product.name,
                          maxLines: 2,
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          Money.format(item.product.sellPrice),
                          style: const pw.TextStyle(fontSize: 16),
                        ),
                        pw.SizedBox(height: 4),
                        pw.BarcodeWidget(
                          barcode: pw.Barcode.code128(),
                          data: barcode,
                          width: 130,
                          height: 36,
                        ),
                      ],
                    ),
                  );
                })
                .toList(growable: false),
          ),
        ],
      ),
    );
    return doc.save();
  }

  Future<void> _exportPdf(List<ProductListItem> all) async {
    final chosen = _selectedIds.isEmpty
        ? all.take(20).toList()
        : all.where((e) => _selectedIds.contains(e.product.id)).toList();
    if (chosen.isEmpty) return;

    final bytes = await buildLabelsPdfBytes(chosen);
    final uri = await FilePicker.saveFile(
      fileName: 'shelf_labels.pdf',
      bytes: bytes,
    );
    if (!mounted || uri == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(context).exportedSuccessMessage(uri.toString()),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final catalogStream = ref
        .watch(productRepositoryProvider)
        .watchCatalog(
          filter: ProductFilter(query: _searchCtrl.text),
          limit: 100,
        );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.labelsTitle)),
      body: StreamBuilder<List<ProductListItem>>(
        stream: catalogStream,
        builder: (context, snap) {
          final items = snap.data ?? const <ProductListItem>[];
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: l10n.scanOrSearchProductsHint,
                          prefixIcon: const Icon(Icons.search),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton.icon(
                      onPressed: items.isEmpty ? null : () => _exportPdf(items),
                      icon: const Icon(Icons.picture_as_pdf_outlined),
                      label: Text(l10n.exportLabelsPdfButton),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final selected = _selectedIds.contains(item.product.id);
                    return CheckboxListTile(
                      value: selected,
                      onChanged: (v) {
                        setState(() {
                          if (v == true) {
                            _selectedIds.add(item.product.id);
                          } else {
                            _selectedIds.remove(item.product.id);
                          }
                        });
                      },
                      title: Text(item.product.name),
                      subtitle: Text(
                        '${Money.format(item.product.sellPrice)} • ${item.primaryBarcode ?? '-'}',
                      ),
                      secondary: OutlinedButton(
                        onPressed: () async {
                          final res = await ref
                              .read(receiptPrinterProvider)
                              .printShelfLabel(
                                productName: item.product.name,
                                priceText: Money.format(item.product.sellPrice),
                                barcode: item.primaryBarcode ?? '',
                                settings: ref.read(printerSettingsProvider),
                              );
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                res.success
                                    ? l10n.printSuccessNotice
                                    : (res.errorMessage ??
                                          l10n.printSuccessNotice),
                              ),
                            ),
                          );
                        },
                        child: Text(l10n.printShelfLabelButton),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
