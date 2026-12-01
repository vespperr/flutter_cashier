import 'package:flutter/foundation.dart';

@immutable
class FoundationSummary {
  const FoundationSummary({
    required this.shopName,
    required this.productCount,
    required this.categoryCount,
    required this.customerCount,
    required this.supplierCount,
    required this.stockMovementCount,
    required this.settingsCount,
  });

  final String shopName;
  final int productCount;
  final int categoryCount;
  final int customerCount;
  final int supplierCount;
  final int stockMovementCount;
  final int settingsCount;
}
