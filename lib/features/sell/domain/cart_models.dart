import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/normalization.dart';
import '../../products/domain/product_models.dart';

@immutable
class CartLine {
  const CartLine({
    required this.product,
    required this.unit,
    required this.availableStockMilli,
    required this.quantityMilli,
    required this.unitSellPrice,
    required this.originalSellPrice,
    this.barcode,
    this.discountIsPercent = false,
    this.discountValue = 0,
  });

  final Product product;
  final Unit? unit;
  final int availableStockMilli;
  final int quantityMilli;
  final int unitSellPrice;
  final int originalSellPrice;
  final String? barcode;
  final bool discountIsPercent;

  /// When [discountIsPercent] is true, basis points (0-10000).
  /// Otherwise, fixed cents deducted from the line.
  final int discountValue;

  bool get isWeightBased => unit?.isWeightBased ?? false;

  int get grossLineAmount =>
      Money.computeLineTotal(unitSellPrice, quantityMilli);

  int get lineDiscountAmount {
    if (discountValue <= 0) return 0;
    final raw = discountIsPercent
        ? (grossLineAmount * discountValue + 5000) ~/ 10000
        : discountValue;
    return raw > grossLineAmount ? grossLineAmount : raw;
  }

  int get netBeforeTax => grossLineAmount - lineDiscountAmount;

  int get lineTaxAmount {
    if (product.taxRateBps <= 0 || netBeforeTax <= 0) return 0;
    return (netBeforeTax * product.taxRateBps + 5000) ~/ 10000;
  }

  int get lineTotal => netBeforeTax + lineTaxAmount;

  bool get isZeroOrLowStock =>
      availableStockMilli <= 0 || quantityMilli > availableStockMilli;

  bool get isBelowCost {
    final buy = product.buyPrice;
    if (buy == null || quantityMilli <= 0) return false;
    final effectiveUnit =
        (netBeforeTax * 1000 + (quantityMilli ~/ 2)) ~/ quantityMilli;
    return effectiveUnit < buy;
  }

  CartLine copyWith({
    int? availableStockMilli,
    int? quantityMilli,
    int? unitSellPrice,
    String? barcode,
    bool? discountIsPercent,
    int? discountValue,
  }) {
    return CartLine(
      product: product,
      unit: unit,
      availableStockMilli: availableStockMilli ?? this.availableStockMilli,
      quantityMilli: quantityMilli ?? this.quantityMilli,
      unitSellPrice: unitSellPrice ?? this.unitSellPrice,
      originalSellPrice: originalSellPrice,
      barcode: barcode ?? this.barcode,
      discountIsPercent: discountIsPercent ?? this.discountIsPercent,
      discountValue: discountValue ?? this.discountValue,
    );
  }
}

@immutable
class HeldSaleCart {
  const HeldSaleCart({
    required this.id,
    required this.lines,
    required this.heldAtUtc,
    this.customer,
    this.saleDiscountIsPercent = false,
    this.saleDiscountValue = 0,
    this.note,
  });

  final String id;
  final List<CartLine> lines;
  final DateTime heldAtUtc;
  final Customer? customer;
  final bool saleDiscountIsPercent;
  final int saleDiscountValue;
  final String? note;

  int get totalAmount => lines.fold(0, (sum, line) => sum + line.lineTotal);
}

@immutable
class CartState {
  const CartState({
    this.lines = const [],
    this.heldCarts = const [],
    this.attachedCustomer,
    this.saleDiscountIsPercent = false,
    this.saleDiscountValue = 0,
    this.note = '',
    this.roundingUnit = 0,
  });

  final List<CartLine> lines;
  final List<HeldSaleCart> heldCarts;
  final Customer? attachedCustomer;
  final bool saleDiscountIsPercent;
  final int saleDiscountValue;
  final String note;
  final int roundingUnit;

  bool get isEmpty => lines.isEmpty;

  int get subtotalAmount => lines.fold(0, (sum, l) => sum + l.netBeforeTax);

  int get taxAmount => lines.fold(0, (sum, l) => sum + l.lineTaxAmount);

  int get lineDiscountsTotal =>
      lines.fold(0, (sum, l) => sum + l.lineDiscountAmount);

  int get saleDiscountAmount {
    if (saleDiscountValue <= 0 || subtotalAmount <= 0) return 0;
    final raw = saleDiscountIsPercent
        ? (subtotalAmount * saleDiscountValue + 5000) ~/ 10000
        : saleDiscountValue;
    return raw > subtotalAmount ? subtotalAmount : raw;
  }

  int get rawTotalAmount {
    final total = subtotalAmount - saleDiscountAmount + taxAmount;
    return total < 0 ? 0 : total;
  }

  int get totalAmount {
    if (roundingUnit <= 1) return rawTotalAmount;
    return ((rawTotalAmount + (roundingUnit ~/ 2)) ~/ roundingUnit) *
        roundingUnit;
  }

  bool get hasStockWarnings => lines.any((l) => l.isZeroOrLowStock);
  bool get hasBelowCostWarnings => lines.any((l) => l.isBelowCost);

  CartState copyWith({
    List<CartLine>? lines,
    List<HeldSaleCart>? heldCarts,
    Object? attachedCustomer = _sentinel,
    bool? saleDiscountIsPercent,
    int? saleDiscountValue,
    String? note,
    int? roundingUnit,
  }) {
    return CartState(
      lines: lines ?? this.lines,
      heldCarts: heldCarts ?? this.heldCarts,
      attachedCustomer: identical(attachedCustomer, _sentinel)
          ? this.attachedCustomer
          : attachedCustomer as Customer?,
      saleDiscountIsPercent:
          saleDiscountIsPercent ?? this.saleDiscountIsPercent,
      saleDiscountValue: saleDiscountValue ?? this.saleDiscountValue,
      note: note ?? this.note,
      roundingUnit: roundingUnit ?? this.roundingUnit,
    );
  }

  static const Object _sentinel = Object();
}

/// Pure cart transitions enforcing one cart line per product always.
class CartController {
  CartController({Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final Uuid _uuid;

  CartState addProduct(
    CartState state,
    ProductListItem item, {
    int quantityMilli = 1000,
    String? barcode,
  }) {
    final step = quantityMilli <= 0 ? 1000 : quantityMilli;
    final idx = state.lines.indexWhere((l) => l.product.id == item.product.id);
    if (idx == -1) {
      return state.copyWith(
        lines: List.unmodifiable([
          ...state.lines,
          CartLine(
            product: item.product,
            unit: item.unit,
            availableStockMilli: item.stockMilli,
            quantityMilli: step,
            unitSellPrice: item.product.sellPrice,
            originalSellPrice: item.product.sellPrice,
            barcode: barcode ?? item.primaryBarcode,
          ),
        ]),
      );
    }

    final next = List<CartLine>.of(state.lines);
    final existing = next[idx];
    next[idx] = existing.copyWith(
      availableStockMilli: item.stockMilli,
      quantityMilli: existing.quantityMilli + step,
    );
    return state.copyWith(lines: List.unmodifiable(next));
  }

  CartState incrementLine(CartState state, String productId) {
    final idx = state.lines.indexWhere((l) => l.product.id == productId);
    if (idx == -1) return state;
    final next = List<CartLine>.of(state.lines);
    final line = next[idx];
    next[idx] = line.copyWith(quantityMilli: line.quantityMilli + 1000);
    return state.copyWith(lines: List.unmodifiable(next));
  }

  CartState decrementLine(CartState state, String productId) {
    final idx = state.lines.indexWhere((l) => l.product.id == productId);
    if (idx == -1) return state;
    final next = List<CartLine>.of(state.lines);
    final line = next[idx];
    final nextQty = line.quantityMilli - 1000;
    if (nextQty <= 0) {
      next.removeAt(idx);
    } else {
      next[idx] = line.copyWith(quantityMilli: nextQty);
    }
    return state.copyWith(lines: List.unmodifiable(next));
  }

  CartState setLineQuantityMilli(
    CartState state,
    String productId,
    int quantityMilli,
  ) {
    if (quantityMilli <= 0) return removeLine(state, productId);
    final idx = state.lines.indexWhere((l) => l.product.id == productId);
    if (idx == -1) return state;
    final next = List<CartLine>.of(state.lines);
    next[idx] = next[idx].copyWith(quantityMilli: quantityMilli);
    return state.copyWith(lines: List.unmodifiable(next));
  }

  CartState setLinePrice(CartState state, String productId, int newSellPrice) {
    if (newSellPrice < 0) return state;
    final idx = state.lines.indexWhere((l) => l.product.id == productId);
    if (idx == -1) return state;
    final next = List<CartLine>.of(state.lines);
    next[idx] = next[idx].copyWith(unitSellPrice: newSellPrice);
    return state.copyWith(lines: List.unmodifiable(next));
  }

  CartState setLineDiscount(
    CartState state,
    String productId, {
    required bool isPercent,
    required int value,
  }) {
    final idx = state.lines.indexWhere((l) => l.product.id == productId);
    if (idx == -1) return state;
    final next = List<CartLine>.of(state.lines);
    next[idx] = next[idx].copyWith(
      discountIsPercent: isPercent,
      discountValue: value < 0 ? 0 : value,
    );
    return state.copyWith(lines: List.unmodifiable(next));
  }

  CartState removeLine(CartState state, String productId) {
    final next = state.lines
        .where((l) => l.product.id != productId)
        .toList(growable: false);
    if (next.length == state.lines.length) return state;
    return state.copyWith(lines: List.unmodifiable(next));
  }

  CartState clearActiveCart(CartState state) {
    return state.copyWith(
      lines: const [],
      attachedCustomer: null,
      saleDiscountIsPercent: false,
      saleDiscountValue: 0,
      note: '',
    );
  }

  CartState holdCurrentCart(CartState state) {
    if (state.lines.isEmpty) return state;
    final held = HeldSaleCart(
      id: _uuid.v4(),
      lines: List.unmodifiable(state.lines),
      heldAtUtc: utcNow(),
      customer: state.attachedCustomer,
      saleDiscountIsPercent: state.saleDiscountIsPercent,
      saleDiscountValue: state.saleDiscountValue,
      note: state.note.trim().isEmpty ? null : state.note.trim(),
    );
    return clearActiveCart(
      state,
    ).copyWith(heldCarts: List.unmodifiable([...state.heldCarts, held]));
  }

  CartState recallHeldCart(CartState state, String heldId) {
    final idx = state.heldCarts.indexWhere((h) => h.id == heldId);
    if (idx == -1) return state;
    final target = state.heldCarts[idx];
    final remaining = List<HeldSaleCart>.of(state.heldCarts)..removeAt(idx);

    if (state.lines.isNotEmpty) {
      remaining.add(
        HeldSaleCart(
          id: _uuid.v4(),
          lines: List.unmodifiable(state.lines),
          heldAtUtc: utcNow(),
          customer: state.attachedCustomer,
          saleDiscountIsPercent: state.saleDiscountIsPercent,
          saleDiscountValue: state.saleDiscountValue,
          note: state.note.trim().isEmpty ? null : state.note.trim(),
        ),
      );
    }

    return state.copyWith(
      lines: List.unmodifiable(target.lines),
      heldCarts: List.unmodifiable(remaining),
      attachedCustomer: target.customer,
      saleDiscountIsPercent: target.saleDiscountIsPercent,
      saleDiscountValue: target.saleDiscountValue,
      note: target.note ?? '',
    );
  }

  CartState discardHeldCart(CartState state, String heldId) {
    final remaining = state.heldCarts
        .where((h) => h.id != heldId)
        .toList(growable: false);
    return state.copyWith(heldCarts: List.unmodifiable(remaining));
  }
}
