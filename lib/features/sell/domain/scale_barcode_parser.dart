import 'package:flutter/foundation.dart';

enum ScaleBarcodeMode { price, weight }

@immutable
class ScaleBarcodeConfig {
  const ScaleBarcodeConfig({
    this.prefix = '2',
    this.mode = ScaleBarcodeMode.price,
    this.itemDigits = 5,
    this.valueDigits = 5,
  });

  final String prefix;
  final ScaleBarcodeMode mode;
  final int itemDigits;
  final int valueDigits;
}

@immutable
class ParsedScaleBarcode {
  const ParsedScaleBarcode({
    required this.itemCode,
    required this.embeddedValue,
    required this.mode,
  });

  final String itemCode;

  /// When mode == price: total price in minor units (cents).
  /// When mode == weight: weight in grams (`milli-kg`).
  final int embeddedValue;
  final ScaleBarcodeMode mode;
}

/// Parses configurable EAN-13 scale barcodes starting with [config.prefix].
/// Example (prefix '2', 5 item digits, 5 value digits + 1 check digit):
/// `2000101003204` -> itemCode `2000101`, value `320` ($3.20 or 0.320 kg).
class ScaleBarcodeParser {
  const ScaleBarcodeParser();

  ParsedScaleBarcode? tryParse(String rawBarcode, ScaleBarcodeConfig config) {
    final code = rawBarcode.trim();
    if (code.length != 13 || !RegExp(r'^\d{13}$').hasMatch(code)) {
      return null;
    }
    final prefix = config.prefix.trim();
    if (prefix.isEmpty || !code.startsWith(prefix)) {
      return null;
    }

    final itemEnd = prefix.length + config.itemDigits;
    final valueEnd = itemEnd + config.valueDigits;
    if (valueEnd > 12) return null;

    final itemCode = code.substring(0, itemEnd);
    final valueStr = code.substring(itemEnd, valueEnd);
    final parsedValue = int.tryParse(valueStr);
    if (parsedValue == null || parsedValue <= 0) return null;

    return ParsedScaleBarcode(
      itemCode: itemCode,
      embeddedValue: parsedValue,
      mode: config.mode,
    );
  }
}
