import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'esc_pos_receipt_builder.dart';
import 'printer_settings.dart';

class PrintResult {
  const PrintResult._({required this.success, this.errorMessage});

  const PrintResult.ok() : this._(success: true);
  const PrintResult.failed(String message)
    : this._(success: false, errorMessage: message);

  final bool success;
  final String? errorMessage;
}

abstract interface class EscPosTransport {
  Future<void> sendBytes(Uint8List bytes, PrinterSettings settings);
}

class SocketAndFileEscPosTransport implements EscPosTransport {
  const SocketAndFileEscPosTransport();

  @override
  Future<void> sendBytes(Uint8List bytes, PrinterSettings settings) async {
    switch (settings.connectionType) {
      case PrinterConnectionType.none:
        return;
      case PrinterConnectionType.network:
        final host = settings.host.trim();
        if (host.isEmpty) throw StateError('Printer IP address is empty.');
        final socket = await Socket.connect(
          host,
          settings.port,
          timeout: const Duration(seconds: 3),
        );
        try {
          socket.add(bytes);
          await socket.flush().timeout(const Duration(seconds: 3));
        } finally {
          await socket.close();
        }
      case PrinterConnectionType.devicePath:
        final path = settings.devicePath.trim();
        if (path.isEmpty) throw StateError('Printer device path is empty.');
        await File(path).writeAsBytes(bytes, flush: true);
    }
  }
}

class ReceiptPrinter {
  ReceiptPrinter({EscPosReceiptBuilder? builder, EscPosTransport? transport})
    : _builder = builder ?? const EscPosReceiptBuilder(),
      _transport = transport ?? const SocketAndFileEscPosTransport();

  final EscPosReceiptBuilder _builder;
  final EscPosTransport _transport;

  Future<PrintResult> printSaleReceipt(
    ReceiptPayload payload,
    PrinterSettings settings,
  ) async {
    final hasCash = payload.payments.any((p) => p.method == 'cash');
    final openDrawer = settings.openCashDrawerOnCash && hasCash;
    final bytes = _builder.buildSaleReceiptBytes(
      payload: payload,
      settings: settings,
      openCashDrawer: openDrawer,
    );
    return _deliver(bytes, settings);
  }

  Future<PrintResult> printTestPage(PrinterSettings settings) {
    return _deliver(_builder.buildTestReceiptBytes(settings), settings);
  }

  Future<PrintResult> openCashDrawer(PrinterSettings settings) {
    return _deliver(_builder.buildOpenDrawerBytes(), settings);
  }

  Future<PrintResult> printTextDocument({
    required String title,
    required List<String> lines,
    required PrinterSettings settings,
  }) {
    final bytes = _builder.buildTextReceiptBytes(title: title, lines: lines);
    return _deliver(bytes, settings);
  }

  Future<PrintResult> printShelfLabel({
    required String productName,
    required String priceText,
    required String barcode,
    required PrinterSettings settings,
  }) {
    final bytes = _builder.buildShelfLabelBytes(
      productName: productName,
      priceText: priceText,
      barcode: barcode,
    );
    return _deliver(bytes, settings);
  }

  Future<PrintResult> _deliver(
    Uint8List bytes,
    PrinterSettings settings,
  ) async {
    try {
      await _transport.sendBytes(bytes, settings);
      return const PrintResult.ok();
    } catch (error) {
      return PrintResult.failed(error.toString());
    }
  }
}

final escPosTransportProvider = Provider<EscPosTransport>((ref) {
  return const SocketAndFileEscPosTransport();
});

final receiptPrinterProvider = Provider<ReceiptPrinter>((ref) {
  return ReceiptPrinter(transport: ref.watch(escPosTransportProvider));
});

class LastReceiptNotifier extends Notifier<ReceiptPayload?> {
  @override
  ReceiptPayload? build() => null;

  void setLast(ReceiptPayload payload) => state = payload;
}

final lastReceiptProvider =
    NotifierProvider<LastReceiptNotifier, ReceiptPayload?>(
      LastReceiptNotifier.new,
    );
