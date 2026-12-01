import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/normalization.dart';
import '../../auth/presentation/session_provider.dart';
import '../domain/product_models.dart';
import 'products_providers.dart';
import 'widgets/bulk_price_edit_dialog.dart';
import 'widgets/camera_scanner_dialog.dart';
import 'widgets/categories_dialog.dart';
import 'widgets/duplicate_cleanup_dialog.dart';
import 'widgets/import_export_dialog.dart';
import 'widgets/product_form_dialog.dart';

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  final _scanSearchController = TextEditingController();
  final _scanSearchFocus = FocusNode();
  bool _selectionMode = false;

  bool get _supportsCameraScanner =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refocusSearch());
  }

  @override
  void dispose() {
    _scanSearchController.dispose();
    _scanSearchFocus.dispose();
    super.dispose();
  }

  void _refocusSearch() {
    if (mounted) _scanSearchFocus.requestFocus();
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _handleScanOrSearchSubmit(String raw) async {
    final normalized = normalizeBarcode(raw);
    if (normalized == null) {
      _refocusSearch();
      return;
    }

    final repo = ref.read(productRepositoryProvider);
    final existing = await repo.findByBarcode(normalized);
    if (!mounted) return;

    if (existing != null) {
      _scanSearchController.clear();
      ref.read(productFilterProvider.notifier).setQuery('');
      final res = await ProductFormDialog.showEdit(context, item: existing);
      _handleFormResult(res);
      return;
    }

    if (looksLikeBarcode(raw)) {
      _scanSearchController.clear();
      ref.read(productFilterProvider.notifier).setQuery('');
      final res = await ProductFormDialog.showQuickAdd(
        context,
        barcode: normalized,
      );
      _handleFormResult(res);
      return;
    }

    _refocusSearch();
  }

  Future<void> _openCameraScanner() async {
    final scanned = await CameraScannerDialog.show(context);
    if (!mounted) return;
    if (scanned != null) {
      await _handleScanOrSearchSubmit(scanned);
    } else {
      _refocusSearch();
    }
  }

  void _handleFormResult(ProductFormResult? result) {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    switch (result) {
      case ProductFormSaved():
        _showSnackBar(l10n.productSavedMessage);
      case ProductFormDeleted():
        _showSnackBar(l10n.productDeletedMessage);
      case null:
        break;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _refocusSearch());
  }

  Future<void> _openBulkPriceEdit() async {
    final l10n = AppLocalizations.of(context);
    final selected = ref.read(selectedProductIdsProvider);
    final updatedCount = await BulkPriceEditDialog.show(
      context,
      selectedIds: selected,
    );
    if (updatedCount != null && mounted) {
      ref.read(selectedProductIdsProvider.notifier).clear();
      setState(() => _selectionMode = false);
      _showSnackBar(l10n.bulkUpdatedMessage(updatedCount));
    }
    _refocusSearch();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final filter = ref.watch(productFilterProvider);
    final catalogAsync = ref.watch(productsCatalogProvider);
    final categories = ref.watch(categoriesProvider).asData?.value ?? const [];
    final selectedIds = ref.watch(selectedProductIdsProvider);
    final isAdmin = ref.watch(sessionProvider).isAdmin;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.productsTitle),
        actions: [
          IconButton(
            key: const Key('products_select_mode_btn'),
            tooltip: l10n.selectProductsTooltip,
            onPressed: () {
              setState(() {
                _selectionMode = !_selectionMode;
                if (!_selectionMode) {
                  ref.read(selectedProductIdsProvider.notifier).clear();
                }
              });
            },
            icon: Icon(
              _selectionMode ? Icons.check_box : Icons.check_box_outlined,
            ),
          ),
          PopupMenuButton<String>(
            key: const Key('products_tools_menu'),
            onSelected: (action) async {
              switch (action) {
                case 'categories':
                  await CategoriesDialog.show(context);
                case 'bulk':
                  await _openBulkPriceEdit();
                case 'import_export':
                  await ImportExportDialog.show(context);
                case 'duplicates':
                  await DuplicateCleanupDialog.show(context);
              }
              _refocusSearch();
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'categories',
                child: Text(l10n.categoriesTitle),
              ),
              PopupMenuItem(
                value: 'bulk',
                child: Text(l10n.bulkPriceEditTitle),
              ),
              PopupMenuItem(
                value: 'import_export',
                child: Text(l10n.importExportTitle),
              ),
              if (isAdmin)
                PopupMenuItem(
                  value: 'duplicates',
                  child: Text(l10n.duplicateCleanupTitle),
                ),
            ],
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildTopBar(l10n, filter),
            const SizedBox(height: 10),
            _buildFilterBar(l10n, filter, categories),
            const SizedBox(height: 10),
            Expanded(
              child: catalogAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Center(
                  child: Text(
                    l10n.errorLoadingData(err.toString()),
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return Center(
                      child: Text(
                        l10n.noProductsFound,
                        style: theme.textTheme.titleLarge,
                      ),
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8, left: 4),
                        child: Text(
                          l10n.itemsCountLabel(items.length),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Expanded(
                        child: ListView.separated(
                          itemCount: items.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, idx) {
                            final item = items[idx];
                            final selected = selectedIds.contains(
                              item.product.id,
                            );
                            return _ProductCard(
                              item: item,
                              selectionMode: _selectionMode,
                              selected: selected,
                              onToggleSelect: () => ref
                                  .read(selectedProductIdsProvider.notifier)
                                  .toggle(item.product.id),
                              onTap: () async {
                                if (_selectionMode) {
                                  ref
                                      .read(selectedProductIdsProvider.notifier)
                                      .toggle(item.product.id);
                                  return;
                                }
                                final res = await ProductFormDialog.showEdit(
                                  context,
                                  item: item,
                                );
                                _handleFormResult(res);
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(AppLocalizations l10n, ProductFilter filter) {
    final searchField = TextField(
      key: const Key('products_scan_search_field'),
      controller: _scanSearchController,
      focusNode: _scanSearchFocus,
      autofocus: true,
      textInputAction: TextInputAction.search,
      onChanged: (v) => ref.read(productFilterProvider.notifier).setQuery(v),
      onSubmitted: _handleScanOrSearchSubmit,
      decoration: InputDecoration(
        labelText: l10n.scanOrSearchProductsHint,
        prefixIcon: const Icon(Icons.qr_code_scanner, size: 26),
        suffixIcon: filter.query.isNotEmpty
            ? IconButton(
                onPressed: () {
                  _scanSearchController.clear();
                  ref.read(productFilterProvider.notifier).setQuery('');
                  _refocusSearch();
                },
                icon: const Icon(Icons.clear),
              )
            : null,
      ),
    );

    final buttons = Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        if (_supportsCameraScanner)
          SizedBox(
            height: 54,
            child: OutlinedButton.icon(
              onPressed: _openCameraScanner,
              icon: const Icon(Icons.camera_alt_outlined),
              label: Text(l10n.cameraScan),
            ),
          ),
        SizedBox(
          height: 54,
          child: FilledButton.icon(
            key: const Key('products_add_btn'),
            onPressed: () async {
              final res = await ProductFormDialog.showCreate(context);
              _handleFormResult(res);
            },
            icon: const Icon(Icons.add),
            label: Text(l10n.addProduct),
          ),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 680) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [searchField, const SizedBox(height: 10), buttons],
          );
        }
        return Row(
          children: [
            Expanded(child: searchField),
            const SizedBox(width: 12),
            buttons,
          ],
        );
      },
    );
  }

  Widget _buildFilterBar(
    AppLocalizations l10n,
    ProductFilter filter,
    List<dynamic> categories,
  ) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          SizedBox(
            width: 210,
            child: DropdownButtonFormField<String?>(
              key: const Key('products_category_filter'),
              initialValue: filter.categoryId,
              isExpanded: true,
              isDense: true,
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                labelText: l10n.categoryLabel,
              ),
              items: [
                DropdownMenuItem<String?>(
                  value: null,
                  child: Text(
                    l10n.allCategories,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                for (final c in categories)
                  DropdownMenuItem<String?>(
                    value: c.id as String,
                    child: Text(
                      c.name as String,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (v) =>
                  ref.read(productFilterProvider.notifier).setCategoryId(v),
            ),
          ),
          const SizedBox(width: 10),
          FilterChip(
            key: const Key('filter_low_stock'),
            label: Text(l10n.filterLowStock),
            selected: filter.lowStockOnly,
            onSelected: (_) =>
                ref.read(productFilterProvider.notifier).toggleLowStock(),
          ),
          const SizedBox(width: 8),
          FilterChip(
            key: const Key('filter_no_barcode'),
            label: Text(l10n.filterNoBarcode),
            selected: filter.noBarcodeOnly,
            onSelected: (_) =>
                ref.read(productFilterProvider.notifier).toggleNoBarcode(),
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            label: Text(l10n.filterActive),
            selected: filter.activeFilter == true,
            onSelected: (_) =>
                ref.read(productFilterProvider.notifier).setActiveFilter(true),
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            label: Text(l10n.filterInactive),
            selected: filter.activeFilter == false,
            onSelected: (_) =>
                ref.read(productFilterProvider.notifier).setActiveFilter(false),
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            label: Text(l10n.filterAll),
            selected: filter.activeFilter == null,
            onSelected: (_) =>
                ref.read(productFilterProvider.notifier).setActiveFilter(null),
          ),
        ],
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.item,
    required this.selectionMode,
    required this.selected,
    required this.onToggleSelect,
    required this.onTap,
  });

  final ProductListItem item;
  final bool selectionMode;
  final bool selected;
  final VoidCallback onToggleSelect;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final p = item.product;
    final unitShort = item.unit?.shortName ?? '';
    final stockText =
        '${Money.formatQuantityMilli(item.stockMilli)}${unitShort.isNotEmpty ? ' $unitShort' : ''}';
    final stockColor = item.stockMilli <= 0
        ? theme.colorScheme.error
        : (item.isLowStock
              ? const Color(0xFFB45309)
              : theme.colorScheme.secondary);

    final barcodeSummary = item.barcodes.isEmpty
        ? l10n.noBarcodeLabel
        : (item.barcodes.length == 1
              ? item.barcodes.first.barcode
              : '${item.barcodes.first.barcode} (+${item.barcodes.length - 1})');

    return Card(
      child: InkWell(
        key: Key('product_card_${p.id}'),
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              if (selectionMode) ...[
                Checkbox(value: selected, onChanged: (_) => onToggleSelect()),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            p.name,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        if (!p.isActive) ...[
                          const SizedBox(width: 8),
                          Chip(
                            label: Text(l10n.inactiveBadge),
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      children: [
                        Text(
                          barcodeSummary,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (item.category != null)
                          Text(
                            item.category!.name,
                            style: theme.textTheme.bodyMedium,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: stockColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: stockColor.withValues(alpha: 0.4)),
                ),
                child: Text(
                  '${l10n.stockLabel}: $stockText',
                  style: TextStyle(
                    color: stockColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Text(
                Money.format(p.sellPrice),
                style: theme.textTheme.titleLarge?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
