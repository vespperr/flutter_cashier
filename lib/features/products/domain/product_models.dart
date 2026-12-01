import 'package:flutter/foundation.dart';

import '../../../core/database/app_database.dart' as db;

@immutable
class ProductBarcodeDraft {
  const ProductBarcodeDraft({
    this.id,
    required this.barcode,
    this.packSizeMilli = 1000,
    this.label,
  });

  final String? id;
  final String barcode;
  final int packSizeMilli;
  final String? label;

  ProductBarcodeDraft copyWith({
    String? id,
    String? barcode,
    int? packSizeMilli,
    String? label,
  }) {
    return ProductBarcodeDraft(
      id: id ?? this.id,
      barcode: barcode ?? this.barcode,
      packSizeMilli: packSizeMilli ?? this.packSizeMilli,
      label: label ?? this.label,
    );
  }
}

@immutable
class ProductListItem {
  const ProductListItem({
    required this.product,
    this.category,
    this.unit,
    this.barcodes = const [],
    required this.stockMilli,
  });

  final db.Product product;
  final db.Category? category;
  final db.Unit? unit;
  final List<db.ProductBarcode> barcodes;
  final int stockMilli;

  bool get isLowStock => stockMilli <= product.minStockMilli;
  bool get hasBarcode => barcodes.isNotEmpty;
  String? get primaryBarcode =>
      barcodes.isNotEmpty ? barcodes.first.barcode : null;
}

@immutable
class ProductFilter {
  const ProductFilter({
    this.query = '',
    this.categoryId,
    this.lowStockOnly = false,
    this.noBarcodeOnly = false,
    this.activeFilter = true,
  });

  final String query;
  final String? categoryId;
  final bool lowStockOnly;
  final bool noBarcodeOnly;

  /// `true` = active only, `false` = inactive only, `null` = both.
  final bool? activeFilter;

  ProductFilter copyWith({
    String? query,
    Object? categoryId = _sentinel,
    bool? lowStockOnly,
    bool? noBarcodeOnly,
    Object? activeFilter = _sentinel,
  }) {
    return ProductFilter(
      query: query ?? this.query,
      categoryId: identical(categoryId, _sentinel)
          ? this.categoryId
          : categoryId as String?,
      lowStockOnly: lowStockOnly ?? this.lowStockOnly,
      noBarcodeOnly: noBarcodeOnly ?? this.noBarcodeOnly,
      activeFilter: identical(activeFilter, _sentinel)
          ? this.activeFilter
          : activeFilter as bool?,
    );
  }

  static const Object _sentinel = Object();
}

sealed class SaveProductResult {
  const SaveProductResult();
}

class ProductSaved extends SaveProductResult {
  const ProductSaved(this.item);
  final ProductListItem item;
}

class DuplicateProductName extends SaveProductResult {
  const DuplicateProductName(this.existing);
  final ProductListItem existing;
}

class DuplicateProductBarcode extends SaveProductResult {
  const DuplicateProductBarcode(this.existing, this.barcode);
  final ProductListItem existing;
  final String barcode;
}

class ProductValidationError extends SaveProductResult {
  const ProductValidationError(this.message);
  final String message;
}

sealed class CategorySaveResult {
  const CategorySaveResult();
}

class CategorySaved extends CategorySaveResult {
  const CategorySaved(this.category);
  final db.Category category;
}

class DuplicateCategoryName extends CategorySaveResult {
  const DuplicateCategoryName(this.existing);
  final db.Category existing;
}

@immutable
class BulkPriceEditRequest {
  const BulkPriceEditRequest({
    this.productIds,
    this.categoryId,
    required this.isPercent,
    required this.signedValue,
    this.includeBuyPrice = false,
  });

  final Set<String>? productIds;
  final String? categoryId;

  /// When true, [signedValue] is basis points (e.g. +1000 = +10%, -500 = -5%).
  /// When false, [signedValue] is integer cents delta (e.g. +50 = +$0.50).
  final bool isPercent;
  final int signedValue;
  final bool includeBuyPrice;
}

@immutable
class ProductImportReport {
  const ProductImportReport({
    required this.importedCount,
    required this.skippedDuplicateCount,
    required this.skippedInvalidCount,
    required this.skippedReasons,
  });

  final int importedCount;
  final int skippedDuplicateCount;
  final int skippedInvalidCount;
  final List<String> skippedReasons;
}

@immutable
class DuplicateProductPair {
  const DuplicateProductPair({required this.first, required this.second});

  final ProductListItem first;
  final ProductListItem second;
}
