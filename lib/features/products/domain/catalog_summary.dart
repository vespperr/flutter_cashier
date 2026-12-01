import 'package:flutter/foundation.dart';

@immutable
class CatalogSummary {
  const CatalogSummary({
    required this.productCount,
    required this.categoryCount,
    required this.totalStockMilli,
  });

  final int productCount;
  final int categoryCount;
  final int totalStockMilli;
}
