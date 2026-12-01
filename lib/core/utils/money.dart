/// Integer-only money parsing and formatting (stored in smallest currency unit).
class Money {
  Money._();

  static const String defaultSymbol = r'$';
  static final RegExp _validInputRegex = RegExp(
    r'^(?:\d+(?:\.\d{0,2})?|\.\d{1,2})$',
  );

  /// Parses a user-entered money string (e.g. "12.50", "12", ".5") into
  /// smallest currency units (cents) without using floating-point arithmetic.
  /// Returns `null` if invalid or negative.
  static int? parseToCents(String raw) {
    final cleaned = raw.trim().replaceAll(defaultSymbol, '').trim();
    if (cleaned.isEmpty || !_validInputRegex.hasMatch(cleaned)) {
      return null;
    }

    final parts = cleaned.split('.');
    final wholeText = parts[0];
    final fracText = parts.length > 1 ? parts[1].padRight(2, '0') : '00';

    final whole = wholeText.isEmpty ? 0 : int.tryParse(wholeText);
    final frac = int.tryParse(fracText);
    if (whole == null || frac == null) return null;

    return (whole * 100) + frac;
  }

  /// Formats an integer cent amount for display (e.g. `1250` -> `"$12.50"`).
  static String format(int cents, {String symbol = defaultSymbol}) {
    final sign = cents < 0 ? '-' : '';
    final abs = cents.abs();
    final whole = abs ~/ 100;
    final frac = (abs % 100).toString().padLeft(2, '0');
    return '$sign$symbol$whole.$frac';
  }

  /// Formats an integer cent amount for pre-filling editable text fields.
  static String formatInput(int cents) {
    final abs = cents.abs();
    final whole = abs ~/ 100;
    final frac = (abs % 100).toString().padLeft(2, '0');
    return '$whole.$frac';
  }

  /// Computes line total in minor currency units from [unitPrice] and
  /// [quantityMilli] (`1000` = 1 unit/kg) using half-up integer rounding.
  static int computeLineTotal(int unitPrice, int quantityMilli) {
    final raw = unitPrice * quantityMilli;
    if (raw >= 0) {
      return (raw + 500) ~/ 1000;
    }
    return -((raw.abs() + 500) ~/ 1000);
  }

  /// Parses a decimal quantity string (e.g. `"1"`, `"1.250"`, `"0.5"`) into
  /// milli-units (`1000` = 1.000) without floating-point arithmetic.
  static int? parseQuantityToMilli(String raw, {bool allowNegative = false}) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final negative = trimmed.startsWith('-');
    if (negative && !allowNegative) return null;
    final unsigned = negative ? trimmed.substring(1) : trimmed;
    if (!RegExp(r'^(?:\d+(?:\.\d{0,3})?|\.\d{1,3})$').hasMatch(unsigned)) {
      return null;
    }

    final parts = unsigned.split('.');
    final wholeText = parts[0];
    final fracText = parts.length > 1 ? parts[1].padRight(3, '0') : '000';
    final whole = wholeText.isEmpty ? 0 : int.tryParse(wholeText);
    final frac = int.tryParse(fracText);
    if (whole == null || frac == null) return null;

    final result = (whole * 1000) + frac;
    return negative ? -result : result;
  }

  /// Formats milli-units (`1000` -> `"1"`, `1250` -> `"1.25"`).
  static String formatQuantityMilli(int milli) {
    final sign = milli < 0 ? '-' : '';
    final abs = milli.abs();
    final whole = abs ~/ 1000;
    final rem = abs % 1000;
    if (rem == 0) return '$sign$whole';
    var frac = rem.toString().padLeft(3, '0');
    while (frac.endsWith('0')) {
      frac = frac.substring(0, frac.length - 1);
    }
    return '$sign$whole.$frac';
  }

  /// Parses a percentage string (e.g. `"5"`, `"7.5"`, `"15.25"`) into integer
  /// basis points (`500`, `750`, `1525`). Returns `null` if invalid or > 100%.
  static int? parsePercentToBps(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (!RegExp(r'^(?:\d+(?:\.\d{0,2})?|\.\d{1,2})$').hasMatch(trimmed)) {
      return null;
    }
    final parts = trimmed.split('.');
    final whole = parts[0].isEmpty ? 0 : int.tryParse(parts[0]);
    final frac = int.tryParse(
      parts.length > 1 ? parts[1].padRight(2, '0') : '00',
    );
    if (whole == null || frac == null) return null;
    final bps = (whole * 100) + frac;
    if (bps < 0 || bps > 10000) return null;
    return bps;
  }

  /// Formats integer basis points (`750` -> `"7.5"`, `500` -> `"5"`).
  static String formatBps(int bps) {
    final whole = bps ~/ 100;
    final rem = bps % 100;
    if (rem == 0) return '$whole';
    var frac = rem.toString().padLeft(2, '0');
    if (frac.endsWith('0')) frac = frac.substring(0, 1);
    return '$whole.$frac';
  }

  /// Applies a signed percentage in basis points to [priceCents] using half-up
  /// integer math, clamping at 0 minimum.
  static int applyPercentDelta(int priceCents, int deltaBps) {
    final numerator = priceCents * (10000 + deltaBps);
    if (numerator <= 0) return 0;
    return (numerator + 5000) ~/ 10000;
  }
}
