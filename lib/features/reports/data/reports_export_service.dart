import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/utils/money.dart';
import '../domain/report_models.dart';

class ReportsExportService {
  const ReportsExportService();

  Future<Uint8List> buildPdfBytes(ReportsDashboard data) async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text(
              'Sales & Inventory Report (${data.range.name.toUpperCase()})',
            ),
          ),
          pw.Text(
            'Period: ${data.fromUtc.toLocal()} - ${data.toUtc.toLocal()}',
          ),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            headers: const ['Metric', 'Value'],
            data: [
              ['Total Sales', Money.format(data.totalSales)],
              ['Estimated Profit', Money.format(data.estimatedProfit)],
              ['Sales Count', '${data.salesCount}'],
              ['Average Basket', Money.format(data.avgBasket)],
              ['Stock Value (Cost)', Money.format(data.stockValueCost)],
              ['Stock Value (Retail)', Money.format(data.stockValueRetail)],
              ['Customer Debt', Money.format(data.customerDebtTotal)],
              ['Supplier Debt', Money.format(data.supplierDebtTotal)],
              ['Low Stock Items', '${data.lowStockCount}'],
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Top Products',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: const ['Product', 'Qty', 'Revenue', 'Profit'],
            data: data.topProducts
                .map(
                  (p) => [
                    p.productName,
                    Money.formatQuantityMilli(p.quantityMilli),
                    Money.format(p.revenue),
                    Money.format(p.profit),
                  ],
                )
                .toList(growable: false),
          ),
        ],
      ),
    );
    return doc.save();
  }

  Uint8List buildExcelBytes(ReportsDashboard data) {
    final excel = Excel.createExcel();
    final sheet = excel['Summary'];
    sheet.appendRow([TextCellValue('Metric'), TextCellValue('Value')]);
    sheet.appendRow([
      TextCellValue('Total Sales'),
      TextCellValue(Money.format(data.totalSales)),
    ]);
    sheet.appendRow([
      TextCellValue('Estimated Profit'),
      TextCellValue(Money.format(data.estimatedProfit)),
    ]);
    sheet.appendRow([
      TextCellValue('Sales Count'),
      IntCellValue(data.salesCount),
    ]);
    sheet.appendRow([
      TextCellValue('Avg Basket'),
      TextCellValue(Money.format(data.avgBasket)),
    ]);
    sheet.appendRow([
      TextCellValue('Stock Value Cost'),
      TextCellValue(Money.format(data.stockValueCost)),
    ]);
    sheet.appendRow([
      TextCellValue('Stock Value Retail'),
      TextCellValue(Money.format(data.stockValueRetail)),
    ]);
    sheet.appendRow([
      TextCellValue('Customer Debt'),
      TextCellValue(Money.format(data.customerDebtTotal)),
    ]);
    sheet.appendRow([
      TextCellValue('Supplier Debt'),
      TextCellValue(Money.format(data.supplierDebtTotal)),
    ]);

    final topSheet = excel['TopProducts'];
    topSheet.appendRow([
      TextCellValue('Product'),
      TextCellValue('Quantity'),
      TextCellValue('Revenue'),
      TextCellValue('Profit'),
    ]);
    for (final p in data.topProducts) {
      topSheet.appendRow([
        TextCellValue(p.productName),
        TextCellValue(Money.formatQuantityMilli(p.quantityMilli)),
        TextCellValue(Money.format(p.revenue)),
        TextCellValue(Money.format(p.profit)),
      ]);
    }

    final encoded = excel.encode();
    return Uint8List.fromList(encoded ?? const []);
  }

  Future<String?> savePdf(ReportsDashboard data) async {
    final bytes = await buildPdfBytes(data);
    final uri = await FilePicker.saveFile(
      fileName: 'pos_report_${data.range.name}.pdf',
      bytes: bytes,
    );
    return uri?.toString();
  }

  Future<String?> saveExcel(ReportsDashboard data) async {
    final bytes = buildExcelBytes(data);
    final uri = await FilePicker.saveFile(
      fileName: 'pos_report_${data.range.name}.xlsx',
      bytes: bytes,
    );
    return uri?.toString();
  }
}
