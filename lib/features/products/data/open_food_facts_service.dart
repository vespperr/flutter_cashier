import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/utils/normalization.dart';

/// Optional online lookup using Open Food Facts. Silently returns `null` offline.
class OpenFoodFactsService {
  OpenFoodFactsService({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  Future<String?> lookupProductName(String rawBarcode) async {
    final barcode = normalizeBarcode(rawBarcode);
    if (barcode == null) return null;

    final uri = Uri.https(
      'world.openfoodfacts.org',
      '/api/v2/product/$barcode.json',
      {'fields': 'product_name,product_name_en'},
    );

    try {
      final response = await _client
          .get(uri, headers: {'User-Agent': 'GroceryPOS/1.0'})
          .timeout(const Duration(seconds: 2));
      if (response.statusCode != 200) return null;

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic> || decoded['status'] != 1) {
        return null;
      }
      final product = decoded['product'];
      if (product is! Map<String, dynamic>) return null;

      final primary = (product['product_name'] as String?)?.trim();
      final fallback = (product['product_name_en'] as String?)?.trim();
      final rawName = (primary != null && primary.isNotEmpty)
          ? primary
          : (fallback != null && fallback.isNotEmpty ? fallback : '');
      if (rawName.isEmpty) return null;

      return cleanProductName(rawName);
    } catch (_) {
      return null;
    }
  }
}
