import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/database/seed_data.dart';
import '../../more/data/settings_repository.dart';
import '../../products/domain/product_models.dart';
import '../../products/presentation/products_providers.dart';
import '../data/sales_repository.dart';
import '../domain/cart_models.dart';
import '../domain/scale_barcode_parser.dart';

final salesRepositoryProvider = Provider<SalesRepository>((ref) {
  return SalesRepository(ref.watch(appDatabaseProvider));
});

final scaleBarcodeConfigProvider = Provider<ScaleBarcodeConfig>((ref) {
  final settings = ref.watch(allSettingsProvider).asData?.value ?? const {};
  final modeStr = settings[SettingKeys.scaleBarcodeMode] ?? 'price';
  return ScaleBarcodeConfig(
    prefix: settings[SettingKeys.scaleBarcodePrefix] ?? '2',
    mode: modeStr == 'weight'
        ? ScaleBarcodeMode.weight
        : ScaleBarcodeMode.price,
    itemDigits: int.tryParse(settings[SettingKeys.scaleItemDigits] ?? '') ?? 5,
    valueDigits:
        int.tryParse(settings[SettingKeys.scaleValueDigits] ?? '') ?? 5,
  );
});

class CartNotifier extends Notifier<CartState> {
  final CartController _controller = CartController();

  @override
  CartState build() {
    final settings = ref.watch(allSettingsProvider).asData?.value ?? const {};
    final rounding =
        int.tryParse(settings[SettingKeys.roundingUnit] ?? '') ?? 0;
    return CartState(roundingUnit: rounding);
  }

  void addProduct(
    ProductListItem item, {
    int quantityMilli = 1000,
    String? barcode,
  }) {
    state = _controller.addProduct(
      state,
      item,
      quantityMilli: quantityMilli,
      barcode: barcode,
    );
  }

  void incrementLine(String productId) =>
      state = _controller.incrementLine(state, productId);

  void decrementLine(String productId) =>
      state = _controller.decrementLine(state, productId);

  void setLineQuantityMilli(String productId, int quantityMilli) =>
      state = _controller.setLineQuantityMilli(state, productId, quantityMilli);

  void setLinePrice(String productId, int newSellPrice) =>
      state = _controller.setLinePrice(state, productId, newSellPrice);

  void setLineDiscount(
    String productId, {
    required bool isPercent,
    required int value,
  }) => state = _controller.setLineDiscount(
    state,
    productId,
    isPercent: isPercent,
    value: value,
  );

  void setSaleDiscount({required bool isPercent, required int value}) =>
      state = state.copyWith(
        saleDiscountIsPercent: isPercent,
        saleDiscountValue: value < 0 ? 0 : value,
      );

  void attachCustomer(dynamic customer) =>
      state = state.copyWith(attachedCustomer: customer);

  void setNote(String note) => state = state.copyWith(note: note);

  void removeLine(String productId) =>
      state = _controller.removeLine(state, productId);

  void clearActiveCart() => state = _controller.clearActiveCart(state);

  void holdCurrentCart() => state = _controller.holdCurrentCart(state);

  void recallHeldCart(String heldId) =>
      state = _controller.recallHeldCart(state, heldId);

  void discardHeldCart(String heldId) =>
      state = _controller.discardHeldCart(state, heldId);
}

final cartProvider = NotifierProvider<CartNotifier, CartState>(
  CartNotifier.new,
);

class SellSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String q) => state = q;
  void clear() => state = '';
}

final sellSearchQueryProvider =
    NotifierProvider<SellSearchQueryNotifier, String>(
      SellSearchQueryNotifier.new,
    );

final sellSearchResultsProvider = StreamProvider<List<ProductListItem>>((ref) {
  final q = ref.watch(sellSearchQueryProvider);
  if (q.trim().isEmpty) return Stream.value(const []);
  return ref
      .watch(productRepositoryProvider)
      .watchCatalog(
        filter: ProductFilter(query: q, activeFilter: true),
        limit: 25,
      );
});
