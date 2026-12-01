import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../data/open_food_facts_service.dart';
import '../data/product_import_export_service.dart';
import '../data/product_repository.dart';
import '../domain/product_models.dart';

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  return ProductRepository(ref.watch(appDatabaseProvider));
});

final openFoodFactsServiceProvider = Provider<OpenFoodFactsService>((ref) {
  return OpenFoodFactsService();
});

final productImportExportServiceProvider = Provider<ProductImportExportService>(
  (ref) {
    return ProductImportExportService(ref.watch(productRepositoryProvider));
  },
);

class ProductFilterNotifier extends Notifier<ProductFilter> {
  @override
  ProductFilter build() => const ProductFilter();

  void setQuery(String query) => state = state.copyWith(query: query);
  void setCategoryId(String? categoryId) =>
      state = state.copyWith(categoryId: categoryId);
  void toggleLowStock() =>
      state = state.copyWith(lowStockOnly: !state.lowStockOnly);
  void toggleNoBarcode() =>
      state = state.copyWith(noBarcodeOnly: !state.noBarcodeOnly);
  void setActiveFilter(bool? active) =>
      state = state.copyWith(activeFilter: active);
  void reset() => state = const ProductFilter();
}

final productFilterProvider =
    NotifierProvider<ProductFilterNotifier, ProductFilter>(
      ProductFilterNotifier.new,
    );

final productsCatalogProvider = StreamProvider<List<ProductListItem>>((ref) {
  ref.watch(databaseSeedProvider);
  final repo = ref.watch(productRepositoryProvider);
  final filter = ref.watch(productFilterProvider);
  return repo.watchCatalog(filter: filter);
});

final categoriesProvider = StreamProvider<List<Category>>((ref) {
  ref.watch(databaseSeedProvider);
  return ref.watch(productRepositoryProvider).watchCategories();
});

final unitsProvider = StreamProvider<List<Unit>>((ref) {
  ref.watch(databaseSeedProvider);
  return ref.watch(productRepositoryProvider).watchUnits();
});

class SelectedProductIdsNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void toggle(String id) {
    final next = Set<String>.of(state);
    if (!next.add(id)) {
      next.remove(id);
    }
    state = Set.unmodifiable(next);
  }

  void clear() => state = const {};
}

final selectedProductIdsProvider =
    NotifierProvider<SelectedProductIdsNotifier, Set<String>>(
      SelectedProductIdsNotifier.new,
    );
