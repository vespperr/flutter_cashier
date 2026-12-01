import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/normalization.dart';
import '../domain/product_models.dart';
import 'product_repository.dart';

/// Handles CSV (UTF-8 BOM) and Excel (.xlsx) product export and import with
/// strict duplicate barcode and duplicate name protection.
class ProductImportExportService {
  ProductImportExportService(this._repo);

  final ProductRepository _repo;

  static const List<String> headers = [
    'name',
    'barcode',
    'pack_size',
    'category',
    'unit',
    'sell_price',
    'buy_price',
    'tax_percent',
    'min_stock',
    'stock',
    'batch',
    'expiry_utc',
    'active',
  ];

  Uint8List exportCsvBytes(List<ProductListItem> items) {
    final buf = StringBuffer();
    buf.writeln(headers.map(_csvEscape).join(','));
    for (final row in _toExportRows(items)) {
      buf.writeln(row.map(_csvEscape).join(','));
    }
    // Prepend UTF-8 BOM so Microsoft Excel opens Unicode/Kurdish cleanly.
    return Uint8List.fromList([
      0xEF,
      0xBB,
      0xBF,
      ...utf8.encode(buf.toString()),
    ]);
  }

  Uint8List exportExcelBytes(List<ProductListItem> items) {
    final excel = Excel.createExcel();
    final sheetName = excel.getDefaultSheet() ?? 'Products';
    final sheet = excel[sheetName];

    sheet.appendRow(headers.map((h) => TextCellValue(h)).toList());
    for (final row in _toExportRows(items)) {
      sheet.appendRow(row.map((cell) => TextCellValue(cell)).toList());
    }

    final encoded = excel.encode();
    return Uint8List.fromList(encoded ?? const <int>[]);
  }

  List<List<String>> _toExportRows(List<ProductListItem> items) {
    final rows = <List<String>>[];
    for (final item in items) {
      final primaryBc = item.barcodes.firstOrNull;
      final extraBarcodes = item.barcodes
          .skip(1)
          .map(
            (b) => '${b.barcode}:${Money.formatQuantityMilli(b.packSizeMilli)}',
          );
      final barcodeCell = primaryBc == null
          ? ''
          : (extraBarcodes.isEmpty
                ? primaryBc.barcode
                : '${primaryBc.barcode};${extraBarcodes.join(';')}');

      rows.add([
        item.product.name,
        barcodeCell,
        Money.formatQuantityMilli(primaryBc?.packSizeMilli ?? 1000),
        item.category?.name ?? '',
        item.unit?.name ?? '',
        Money.formatInput(item.product.sellPrice),
        item.product.buyPrice != null
            ? Money.formatInput(item.product.buyPrice!)
            : '',
        Money.formatBps(item.product.taxRateBps),
        Money.formatQuantityMilli(item.product.minStockMilli),
        Money.formatQuantityMilli(item.stockMilli),
        item.product.batchNumber ?? '',
        item.product.expiryDate?.toIso8601String() ?? '',
        item.product.isActive ? '1' : '0',
      ]);
    }
    return rows;
  }

  Future<ProductImportReport> importFromBytes({
    required Uint8List bytes,
    required String fileName,
    String? userId,
  }) async {
    final lower = fileName.toLowerCase();
    final List<List<String>> tableRows;
    if (lower.endsWith('.xlsx') || lower.endsWith('.xls')) {
      tableRows = _parseExcel(bytes);
    } else {
      tableRows = _parseCsv(utf8.decode(bytes, allowMalformed: true));
    }

    if (tableRows.isEmpty) {
      return const ProductImportReport(
        importedCount: 0,
        skippedDuplicateCount: 0,
        skippedInvalidCount: 0,
        skippedReasons: [],
      );
    }

    final headerMap = <String, int>{};
    final firstRow = tableRows.first;
    final hasHeader = firstRow.any(
      (cell) => normalizeProductName(cell) == 'name',
    );
    final dataStart = hasHeader ? 1 : 0;
    if (hasHeader) {
      for (var i = 0; i < firstRow.length; i++) {
        headerMap[normalizeProductName(firstRow[i])] = i;
      }
    }

    final categories = await _repo.getCategories();
    final categoryByNorm = <String, Category>{
      for (final c in categories) c.normalizedName: c,
    };
    final units = await _repo.getUnits();
    final unitByNorm = <String, Unit>{
      for (final u in units) u.normalizedName: u,
      for (final u in units) u.shortName.toLowerCase(): u,
    };

    var imported = 0;
    var skippedDup = 0;
    var skippedInvalid = 0;
    final reasons = <String>[];

    String cellAt(List<String> row, String key, int fallbackIdx) {
      final idx = headerMap[key] ?? fallbackIdx;
      if (idx < 0 || idx >= row.length) return '';
      return row[idx].trim();
    }

    for (var r = dataStart; r < tableRows.length; r++) {
      final row = tableRows[r];
      if (row.every((c) => c.trim().isEmpty)) continue;

      final rowNumber = r + 1;
      final rawName = cellAt(row, 'name', 0);
      final cleanName = cleanProductName(rawName);
      final sellRaw = cellAt(row, 'sell_price', 5);
      final sellPrice = Money.parseToCents(sellRaw);

      if (cleanName.isEmpty || sellPrice == null) {
        skippedInvalid++;
        reasons.add('Row $rowNumber: missing name or invalid sell_price');
        continue;
      }

      final rawBarcodeCell = cellAt(row, 'barcode', 1);
      final rawPackCell = cellAt(row, 'pack_size', 2);
      final defaultPackMilli = Money.parseQuantityToMilli(rawPackCell) ?? 1000;
      final drafts = _parseBarcodeCell(rawBarcodeCell, defaultPackMilli);

      // Skip if any barcode already exists in DB.
      String? duplicateBc;
      for (final draft in drafts) {
        final existing = await _repo.findByBarcode(draft.barcode);
        if (existing != null) {
          duplicateBc = draft.barcode;
          break;
        }
      }
      if (duplicateBc != null) {
        skippedDup++;
        reasons.add('Row $rowNumber ($cleanName): barcode $duplicateBc exists');
        continue;
      }

      final buyRaw = cellAt(row, 'buy_price', 6);
      final buyPrice = buyRaw.isEmpty ? null : Money.parseToCents(buyRaw);
      final taxRaw = cellAt(row, 'tax_percent', 7);
      final taxBps = taxRaw.isEmpty
          ? 0
          : (Money.parsePercentToBps(taxRaw) ?? 0);
      final minStockRaw = cellAt(row, 'min_stock', 8);
      final minStockMilli = Money.parseQuantityToMilli(minStockRaw) ?? 5000;
      final stockRaw = cellAt(row, 'stock', 9);
      final stockMilli =
          Money.parseQuantityToMilli(stockRaw, allowNegative: true) ?? 0;

      final catRaw = cleanProductName(cellAt(row, 'category', 3));
      String? categoryId;
      if (catRaw.isNotEmpty) {
        final normCat = normalizeProductName(catRaw);
        final existingCat = categoryByNorm[normCat];
        if (existingCat != null) {
          categoryId = existingCat.id;
        } else {
          final createdCat = await _repo.createCategory(catRaw);
          if (createdCat is CategorySaved) {
            categoryByNorm[normCat] = createdCat.category;
            categoryId = createdCat.category.id;
          } else if (createdCat is DuplicateCategoryName) {
            categoryId = createdCat.existing.id;
          }
        }
      }

      final unitRaw = normalizeProductName(cellAt(row, 'unit', 4));
      final unitId = unitRaw.isNotEmpty
          ? unitByNorm[unitRaw]?.id
          : unitByNorm['piece']?.id;

      final batch = cellAt(row, 'batch', 10);
      final expiryRaw = cellAt(row, 'expiry_utc', 11);
      final expiryDate = expiryRaw.isEmpty
          ? null
          : DateTime.tryParse(expiryRaw);
      final activeRaw = cellAt(row, 'active', 12).toLowerCase();
      final isActive = activeRaw != '0' && activeRaw != 'false';

      final res = await _repo.saveProduct(
        name: cleanName,
        categoryId: categoryId,
        unitId: unitId,
        sellPrice: sellPrice,
        buyPrice: buyPrice,
        taxRateBps: taxBps,
        minStockMilli: minStockMilli,
        targetStockMilli: stockMilli,
        batchNumber: batch.isEmpty ? null : batch,
        expiryDate: expiryDate,
        isActive: isActive,
        barcodes: drafts,
        userId: userId,
      );

      switch (res) {
        case ProductSaved():
          imported++;
        case DuplicateProductBarcode(:final barcode):
          skippedDup++;
          reasons.add('Row $rowNumber ($cleanName): barcode $barcode exists');
        case DuplicateProductName():
          skippedDup++;
          reasons.add('Row $rowNumber ($cleanName): name already exists');
        case ProductValidationError(:final message):
          skippedInvalid++;
          reasons.add('Row $rowNumber ($cleanName): $message');
      }
    }

    return ProductImportReport(
      importedCount: imported,
      skippedDuplicateCount: skippedDup,
      skippedInvalidCount: skippedInvalid,
      skippedReasons: reasons,
    );
  }

  List<ProductBarcodeDraft> _parseBarcodeCell(
    String rawCell,
    int defaultPackMilli,
  ) {
    if (rawCell.trim().isEmpty) return const [];
    final parts = rawCell.split(';');
    final drafts = <ProductBarcodeDraft>[];
    for (var i = 0; i < parts.length; i++) {
      final token = parts[i].trim();
      if (token.isEmpty) continue;
      final sub = token.split(':');
      final code = normalizeBarcode(sub[0]);
      if (code == null) continue;
      final pack = sub.length > 1
          ? (Money.parseQuantityToMilli(sub[1]) ?? defaultPackMilli)
          : (i == 0 ? defaultPackMilli : 1000);
      drafts.add(ProductBarcodeDraft(barcode: code, packSizeMilli: pack));
    }
    return drafts;
  }

  List<List<String>> _parseExcel(Uint8List bytes) {
    final excel = Excel.decodeBytes(bytes);
    if (excel.tables.isEmpty) return const [];
    final sheet = excel.tables.values.first;
    final rows = <List<String>>[];
    for (final row in sheet.rows) {
      rows.add([for (final cell in row) cell?.value?.toString() ?? '']);
    }
    return rows;
  }

  List<List<String>> _parseCsv(String input) {
    var text = input;
    if (text.startsWith('\uFEFF')) {
      text = text.substring(1);
    }

    final rows = <List<String>>[];
    var currentRow = <String>[];
    var currentField = StringBuffer();
    var inQuotes = false;

    for (var i = 0; i < text.length; i++) {
      final ch = text[i];
      if (inQuotes) {
        if (ch == '"') {
          if (i + 1 < text.length && text[i + 1] == '"') {
            currentField.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          currentField.write(ch);
        }
      } else {
        if (ch == '"') {
          inQuotes = true;
        } else if (ch == ',') {
          currentRow.add(currentField.toString());
          currentField = StringBuffer();
        } else if (ch == '\r') {
          continue;
        } else if (ch == '\n') {
          currentRow.add(currentField.toString());
          rows.add(currentRow);
          currentRow = <String>[];
          currentField = StringBuffer();
        } else {
          currentField.write(ch);
        }
      }
    }

    if (currentField.isNotEmpty || currentRow.isNotEmpty) {
      currentRow.add(currentField.toString());
      rows.add(currentRow);
    }
    return rows;
  }

  String _csvEscape(String value) {
    if (value.contains(',') || value.contains('"') || value.contains('\n')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }
}
