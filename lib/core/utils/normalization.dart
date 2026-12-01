/// Normalization and UTC timestamp utilities.
final RegExp _hiddenCharsRegex = RegExp(
  r'[\x00-\x1F\x7F\u00AD\u200B-\u200F\u202A-\u202E\u2060\uFEFF]',
);

final RegExp _multiSpaceRegex = RegExp(r'\s+');

/// Normalizes a scanned or typed barcode by removing hidden characters and
/// trimming outer whitespace. Returns `null` when the result is empty.
String? normalizeBarcode(String? raw) {
  if (raw == null) return null;
  final cleaned = raw
      .replaceAll('\u00A0', ' ')
      .replaceAll(_hiddenCharsRegex, '')
      .trim();
  return cleaned.isEmpty ? null : cleaned;
}

/// Cleans a product display name by removing hidden characters and collapsing
/// repeated whitespace to single spaces.
String cleanProductName(String raw) {
  return raw
      .replaceAll('\u00A0', ' ')
      .replaceAll(_hiddenCharsRegex, ' ')
      .replaceAll(_multiSpaceRegex, ' ')
      .trim();
}

/// Normalizes a product name for case-insensitive, extra-space-insensitive
/// duplicate checks.
String normalizeProductName(String raw) {
  return cleanProductName(raw).toLowerCase();
}

/// Returns the current timestamp in UTC.
DateTime utcNow() => DateTime.now().toUtc();

/// Heuristic for distinguishing a hardware barcode scan from a name search.
bool looksLikeBarcode(String raw) {
  final normalized = normalizeBarcode(raw);
  if (normalized == null || normalized.contains(' ')) return false;
  if (normalized.length < 3) return false;
  return RegExp(r'\d').hasMatch(normalized) ||
      normalized.contains('-') ||
      normalized.contains('_');
}
