import 'package:flutter/foundation.dart';

enum ReportRange { today, week, month }

@immutable
class NamedMetric {
  const NamedMetric({
    required this.label,
    required this.amount,
    this.count = 0,
  });

  final String label;
  final int amount;
  final int count;
}

@immutable
class ProductReportRow {
  const ProductReportRow({
    required this.productId,
    required this.productName,
    required this.quantityMilli,
    required this.revenue,
    required this.profit,
  });

  final String productId;
  final String productName;
  final int quantityMilli;
  final int revenue;
  final int profit;
}

@immutable
class ReportsDashboard {
  const ReportsDashboard({
    required this.range,
    required this.fromUtc,
    required this.toUtc,
    required this.totalSales,
    required this.estimatedProfit,
    required this.salesCount,
    required this.avgBasket,
    required this.stockValueCost,
    required this.stockValueRetail,
    required this.customerDebtTotal,
    required this.supplierDebtTotal,
    required this.lowStockCount,
    required this.expiringCount,
    required this.byPaymentMethod,
    required this.byCategory,
    required this.byCashier,
    required this.topProducts,
    required this.slowProducts,
  });

  final ReportRange range;
  final DateTime fromUtc;
  final DateTime toUtc;
  final int totalSales;
  final int estimatedProfit;
  final int salesCount;
  final int avgBasket;
  final int stockValueCost;
  final int stockValueRetail;
  final int customerDebtTotal;
  final int supplierDebtTotal;
  final int lowStockCount;
  final int expiringCount;
  final List<NamedMetric> byPaymentMethod;
  final List<NamedMetric> byCategory;
  final List<NamedMetric> byCashier;
  final List<ProductReportRow> topProducts;
  final List<ProductReportRow> slowProducts;
}
