import 'dart:convert';
import 'dart:typed_data';

import '../database/app_database.dart';
import '../utils/money.dart';
import 'printer_settings.dart';

class ReceiptPayload {
  const ReceiptPayload({
    required this.sale,
    required this.items,
    required this.payments,
  });

  final Sale sale;
  final List<SaleItem> items;
  final List<SalePayment> payments;
}

/// Builds 80mm (48-column) ESC/POS commands and plain-text previews.
class EscPosReceiptBuilder {
  const EscPosReceiptBuilder({this.lineWidth = 48});

  final int lineWidth;

  static const List<int> cmdInit = [0x1B, 0x40];
  static const List<int> cmdAlignLeft = [0x1B, 0x61, 0x00];
  static const List<int> cmdAlignCenter = [0x1B, 0x61, 0x01];
  static const List<int> cmdBoldOn = [0x1B, 0x45, 0x01];
  static const List<int> cmdBoldOff = [0x1B, 0x45, 0x00];
  static const List<int> cmdSizeNormal = [0x1D, 0x21, 0x00];
  static const List<int> cmdSizeDouble = [0x1D, 0x21, 0x11];
  static const List<int> cmdFeedAndCut = [
    0x1B,
    0x64,
    0x04,
    0x1D,
    0x56,
    0x42,
    0x00,
  ];
  static const List<int> cmdOpenDrawer = [0x1B, 0x70, 0x00, 0x19, 0xFA];

  Uint8List buildSaleReceiptBytes({
    required ReceiptPayload payload,
    required PrinterSettings settings,
    bool openCashDrawer = false,
  }) {
    final sale = payload.sale;
    final buf = BytesBuilder(copy: false);

    void addLine(String text) => buf.add(utf8.encode('$text\n'));

    final divider = '-' * lineWidth;
    final localTime = (sale.completedAt ?? sale.createdAt).toLocal();

    buf.add(cmdInit);
    buf.add(cmdAlignCenter);
    buf.add(cmdBoldOn);
    buf.add(cmdSizeDouble);
    addLine(
      settings.shopName.trim().isEmpty
          ? 'Fresh Mini-Market'
          : settings.shopName.trim(),
    );
    buf.add(cmdSizeNormal);
    buf.add(cmdBoldOff);

    if (settings.shopSubtitle.trim().isNotEmpty) {
      addLine(settings.shopSubtitle.trim());
    }

    buf.add(cmdAlignLeft);
    addLine(divider);
    addLine(_twoCols(_formatDateTime(localTime), sale.receiptNumber));
    addLine(divider);

    for (final item in payload.items) {
      for (final wrapped in _wrapText(item.productName, lineWidth)) {
        addLine(wrapped);
      }
      final qtyStr = Money.formatQuantityMilli(item.quantityMilli);
      final left = '  $qtyStr x ${Money.format(item.unitPrice)}';
      addLine(_twoCols(left, Money.format(item.lineTotal)));
      if (item.discountAmount > 0) {
        addLine(
          _twoCols('    Discount', '-${Money.format(item.discountAmount)}'),
        );
      }
    }

    addLine(divider);
    addLine(_twoCols('Subtotal', Money.format(sale.subtotalAmount)));
    if (sale.discountAmount > 0) {
      addLine(_twoCols('Discount', '-${Money.format(sale.discountAmount)}'));
    }
    if (sale.taxAmount > 0) {
      addLine(_twoCols('Tax', Money.format(sale.taxAmount)));
    }
    buf.add(cmdBoldOn);
    addLine(_twoCols('TOTAL', Money.format(sale.totalAmount)));
    buf.add(cmdBoldOff);

    for (final p in payload.payments) {
      addLine(_twoCols(p.method.toUpperCase(), Money.format(p.amount)));
    }
    if (sale.changeAmount > 0) {
      addLine(_twoCols('Change', Money.format(sale.changeAmount)));
    }

    addLine(divider);
    buf.add(cmdAlignCenter);

    if (settings.showQr) {
      buf.add(_buildQrCommands(sale.receiptNumber));
      addLine('');
    }

    final footer = settings.receiptFooter.trim().isEmpty
        ? 'Thank you!'
        : settings.receiptFooter.trim();
    addLine(footer);
    buf.add(cmdAlignLeft);
    buf.add(cmdFeedAndCut);

    if (openCashDrawer) {
      buf.add(cmdOpenDrawer);
    }
    return buf.toBytes();
  }

  String buildPlainTextPreview({
    required ReceiptPayload payload,
    required PrinterSettings settings,
  }) {
    final sale = payload.sale;
    final divider = '-' * lineWidth;
    final localTime = (sale.completedAt ?? sale.createdAt).toLocal();
    final out = StringBuffer()
      ..writeln(_center(settings.shopName))
      ..writeln(
        ifNotEmpty(settings.shopSubtitle)
            ? _center(settings.shopSubtitle)
            : divider,
      );
    if (ifNotEmpty(settings.shopSubtitle)) out.writeln(divider);
    out
      ..writeln(_twoCols(_formatDateTime(localTime), sale.receiptNumber))
      ..writeln(divider);

    for (final item in payload.items) {
      for (final w in _wrapText(item.productName, lineWidth)) {
        out.writeln(w);
      }
      final qtyStr = Money.formatQuantityMilli(item.quantityMilli);
      out.writeln(
        _twoCols(
          '  $qtyStr x ${Money.format(item.unitPrice)}',
          Money.format(item.lineTotal),
        ),
      );
    }

    out.writeln(divider);
    if (sale.discountAmount > 0) {
      out.writeln(
        _twoCols('Discount', '-${Money.format(sale.discountAmount)}'),
      );
    }
    if (sale.taxAmount > 0) {
      out.writeln(_twoCols('Tax', Money.format(sale.taxAmount)));
    }
    out.writeln(_twoCols('TOTAL', Money.format(sale.totalAmount)));
    for (final p in payload.payments) {
      out.writeln(_twoCols(p.method.toUpperCase(), Money.format(p.amount)));
    }
    if (sale.changeAmount > 0) {
      out.writeln(_twoCols('Change', Money.format(sale.changeAmount)));
    }
    out
      ..writeln(divider)
      ..writeln(_center(settings.receiptFooter));
    return out.toString();
  }

  Uint8List buildTextReceiptBytes({
    required String title,
    required List<String> lines,
    bool openCashDrawer = false,
  }) {
    final buf = BytesBuilder(copy: false);
    buf.add(cmdInit);
    buf.add(cmdAlignCenter);
    buf.add(cmdBoldOn);
    buf.add(cmdSizeDouble);
    buf.add(utf8.encode('$title\n'));
    buf.add(cmdSizeNormal);
    buf.add(cmdBoldOff);
    buf.add(cmdAlignLeft);
    for (final line in lines) {
      buf.add(utf8.encode('$line\n'));
    }
    buf.add(cmdFeedAndCut);
    if (openCashDrawer) buf.add(cmdOpenDrawer);
    return buf.toBytes();
  }

  Uint8List buildShelfLabelBytes({
    required String productName,
    required String priceText,
    required String barcode,
  }) {
    final buf = BytesBuilder(copy: false);
    buf.add(cmdInit);
    buf.add(cmdAlignCenter);
    buf.add(cmdBoldOn);
    buf.add(utf8.encode('$productName\n'));
    buf.add(cmdSizeDouble);
    buf.add(utf8.encode('$priceText\n'));
    buf.add(cmdSizeNormal);
    buf.add(cmdBoldOff);
    if (barcode.trim().isNotEmpty) {
      buf.add(utf8.encode('$barcode\n'));
    }
    buf.add(cmdFeedAndCut);
    return buf.toBytes();
  }

  Uint8List buildTestReceiptBytes(PrinterSettings settings) {
    final now = DateTime.now().toUtc();
    return buildSaleReceiptBytes(
      payload: ReceiptPayload(
        sale: Sale(
          id: 'test-sale',
          createdAt: now,
          updatedAt: now,
          isSynced: false,
          receiptNumber: 'TEST-001',
          deviceId: 'POS',
          status: 'completed',
          paymentMethod: 'cash',
          subtotalAmount: 250,
          discountAmount: 0,
          taxAmount: 0,
          totalAmount: 250,
          paidAmount: 500,
          changeAmount: 250,
          completedAt: now,
        ),
        items: [
          SaleItem(
            id: 'test-item',
            createdAt: now,
            updatedAt: now,
            isSynced: false,
            saleId: 'test-sale',
            productId: 'test-prod',
            productName: '80mm Printer Test Item',
            quantityMilli: 1000,
            unitPrice: 250,
            discountAmount: 0,
            taxAmount: 0,
            lineTotal: 250,
          ),
        ],
        payments: [
          SalePayment(
            id: 'test-pay',
            createdAt: now,
            updatedAt: now,
            isSynced: false,
            saleId: 'test-sale',
            method: 'cash',
            amount: 500,
          ),
        ],
      ),
      settings: settings,
    );
  }

  Uint8List buildOpenDrawerBytes() => Uint8List.fromList(cmdOpenDrawer);

  List<int> _buildQrCommands(String data) {
    final encoded = utf8.encode(data);
    final storeLen = encoded.length + 3;
    final pL = storeLen & 0xFF;
    final pH = (storeLen >> 8) & 0xFF;
    return [
      0x1D, 0x28, 0x6B, 0x04, 0x00, 0x31, 0x41, 0x32, 0x00, // Model 2
      0x1D, 0x28, 0x6B, 0x03, 0x00, 0x31, 0x43, 0x05, // Size 5
      0x1D, 0x28, 0x6B, 0x03, 0x00, 0x31, 0x45, 0x31, // Error M
      0x1D, 0x28, 0x6B, pL, pH, 0x31, 0x50, 0x30, ...encoded, // Store data
      0x1D, 0x28, 0x6B, 0x03, 0x00, 0x31, 0x51, 0x30, // Print QR
    ];
  }

  bool ifNotEmpty(String s) => s.trim().isNotEmpty;

  String _formatDateTime(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm';
  }

  String _center(String text) {
    final t = text.trim();
    if (t.length >= lineWidth) return t;
    final pad = (lineWidth - t.length) ~/ 2;
    return '${' ' * pad}$t';
  }

  String _twoCols(String left, String right) {
    if (left.length + right.length + 1 <= lineWidth) {
      return '$left${' ' * (lineWidth - left.length - right.length)}$right';
    }
    final maxLeft = lineWidth - right.length - 1;
    if (maxLeft <= 0) return '$left $right';
    return '${left.substring(0, maxLeft)} $right';
  }

  List<String> _wrapText(String text, int width) {
    final clean = text.trim();
    if (clean.isEmpty) return [''];
    if (clean.length <= width) return [clean];
    final lines = <String>[];
    var i = 0;
    while (i < clean.length) {
      final end = (i + width < clean.length) ? i + width : clean.length;
      lines.add(clean.substring(i, end));
      i = end;
    }
    return lines;
  }
}
