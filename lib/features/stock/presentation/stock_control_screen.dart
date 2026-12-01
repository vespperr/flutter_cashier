import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/utils/money.dart';
import '../../auth/presentation/session_provider.dart';
import '../../products/domain/product_models.dart';
import '../../products/presentation/products_providers.dart';
import '../data/stock_control_repository.dart';

class StockControlScreen extends ConsumerStatefulWidget {
  const StockControlScreen({super.key});

  @override
  ConsumerState<StockControlScreen> createState() => _StockControlScreenState();
}

class _StockControlScreenState extends ConsumerState<StockControlScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  // Adjustment tab state
  final _searchCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '1');
  final _noteCtrl = TextEditingController();
  String _reason = 'adjustment';
  ProductListItem? _selectedProduct;
  bool _submitting = false;

  // Stock count state
  final _countScanCtrl = TextEditingController();
  final Map<String, int> _countedMilli = {};
  final Map<String, TextEditingController> _countRowCtrls = {};

  // Expiry state
  int _expiryDays = 7;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchCtrl.dispose();
    _qtyCtrl.dispose();
    _noteCtrl.dispose();
    _countScanCtrl.dispose();
    for (final c in _countRowCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submitAdjustment() async {
    final l10n = AppLocalizations.of(context);
    final selected = _selectedProduct;
    if (selected == null) return;
    final parsed = Money.parseQuantityToMilli(
      _qtyCtrl.text,
      allowNegative: _reason == 'adjustment',
    );
    if (parsed == null || parsed == 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.invalidQuantityError)));
      return;
    }

    final change = _reason == 'waste' ? -parsed.abs() : parsed;
    setState(() => _submitting = true);
    try {
      await ref
          .read(stockControlRepositoryProvider)
          .recordMovement(
            productId: selected.product.id,
            quantityChangeMilli: change,
            reason: _reason,
            note: _noteCtrl.text,
            userId: ref.read(sessionProvider).id,
          );
      if (!mounted) return;
      _qtyCtrl.text = '1';
      _noteCtrl.clear();
      setState(() => _selectedProduct = null);
      ref.invalidate(stockCatalogProvider);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.stockUpdatedMessage)));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _scanForCount(String raw) async {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return;
    _countScanCtrl.clear();
    final repo = ref.read(productRepositoryProvider);
    final found = await repo.findProductAndPackByBarcode(trimmed);
    if (found == null) return;

    final next =
        (_countedMilli[found.item.product.id] ?? 0) + found.packSizeMilli;
    setState(() {
      _countedMilli[found.item.product.id] = next;
      final ctrl = _countRowCtrls.putIfAbsent(
        found.item.product.id,
        () => TextEditingController(),
      );
      ctrl.text = Money.formatQuantityMilli(next);
    });
  }

  Future<void> _applyStockCount() async {
    if (_countedMilli.isEmpty || _submitting) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _submitting = true);
    try {
      await ref
          .read(stockControlRepositoryProvider)
          .applyStockCount(
            countedMilliByProductId: _countedMilli,
            userId: ref.read(sessionProvider).id,
          );
      if (!mounted) return;
      setState(() {
        _countedMilli.clear();
        for (final c in _countRowCtrls.values) {
          c.clear();
        }
      });
      ref.invalidate(stockCatalogProvider);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.stockUpdatedMessage)));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final catalogAsync = ref.watch(stockCatalogProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.stockControlTitle),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: l10n.stockAdjustmentTab),
            Tab(text: l10n.stockCountTab),
            Tab(text: l10n.expiryReportTab),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildAdjustmentTab(l10n, catalogAsync),
          _buildStockCountTab(l10n, catalogAsync),
          _buildExpiryTab(l10n),
        ],
      ),
    );
  }

  Widget _buildAdjustmentTab(
    AppLocalizations l10n,
    AsyncValue<List<ProductListItem>> catalogAsync,
  ) {
    final items = catalogAsync.asData?.value ?? const <ProductListItem>[];
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = q.isEmpty
        ? items.take(30).toList()
        : items
              .where(
                (i) =>
                    i.product.name.toLowerCase().contains(q) ||
                    i.barcodes.any((b) => b.barcode.toLowerCase().contains(q)),
              )
              .take(30)
              .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment(
                      value: 'adjustment',
                      label: Text(l10n.adjustmentReason),
                    ),
                    ButtonSegment(
                      value: 'waste',
                      label: Text(l10n.wasteReason),
                    ),
                  ],
                  selected: {_reason},
                  onSelectionChanged: (s) => setState(() => _reason = s.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: l10n.scanOrSearchProductsHint,
                    prefixIcon: const Icon(Icons.search),
                  ),
                ),
                if (_selectedProduct != null) ...[
                  const SizedBox(height: 10),
                  Chip(
                    label: Text(
                      '${_selectedProduct!.product.name} '
                      '(${l10n.stockLabel}: ${Money.formatQuantityMilli(_selectedProduct!.stockMilli)})',
                    ),
                    onDeleted: () => setState(() => _selectedProduct = null),
                  ),
                ] else ...[
                  const SizedBox(height: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 200),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        return ListTile(
                          dense: true,
                          title: Text(item.product.name),
                          trailing: Text(
                            Money.formatQuantityMilli(item.stockMilli),
                          ),
                          onTap: () => setState(() => _selectedProduct = item),
                        );
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _qtyCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        decoration: InputDecoration(labelText: l10n.stockLabel),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _noteCtrl,
                        decoration: InputDecoration(
                          labelText: l10n.reasonLabel,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: _selectedProduct == null || _submitting
                      ? null
                      : _submitAdjustment,
                  child: Text(l10n.saveButton),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStockCountTab(
    AppLocalizations l10n,
    AsyncValue<List<ProductListItem>> catalogAsync,
  ) {
    final items = catalogAsync.asData?.value ?? const <ProductListItem>[];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _countScanCtrl,
                  onSubmitted: _scanForCount,
                  decoration: InputDecoration(
                    labelText: l10n.sellScanHint,
                    prefixIcon: const Icon(Icons.qr_code_scanner),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton(
                onPressed: _countedMilli.isEmpty || _submitting
                    ? null
                    : _applyStockCount,
                child: Text(l10n.applyStockCountButton),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            itemCount: items.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final item = items[index];
              final ctrl = _countRowCtrls.putIfAbsent(
                item.product.id,
                () => TextEditingController(),
              );
              final counted = _countedMilli[item.product.id];
              final variance = counted == null
                  ? null
                  : counted - item.stockMilli;

              return ListTile(
                title: Text(item.product.name),
                subtitle: Text(
                  '${l10n.expectedQtyLabel}: ${Money.formatQuantityMilli(item.stockMilli)}'
                  '${variance == null ? '' : ' • ${l10n.varianceLabel}: ${variance >= 0 ? '+' : ''}${Money.formatQuantityMilli(variance)}'}',
                ),
                trailing: SizedBox(
                  width: 120,
                  child: TextField(
                    controller: ctrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: l10n.countedQtyLabel,
                      isDense: true,
                    ),
                    onChanged: (raw) {
                      final parsed = Money.parseQuantityToMilli(raw);
                      setState(() {
                        if (parsed == null) {
                          _countedMilli.remove(item.product.id);
                        } else {
                          _countedMilli[item.product.id] = parsed;
                        }
                      });
                    },
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildExpiryTab(AppLocalizations l10n) {
    final expiryAsync = ref.watch(expiringProductsProvider(_expiryDays));
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: SegmentedButton<int>(
            segments: [
              ButtonSegment(value: 7, label: Text(l10n.expiring7Days)),
              ButtonSegment(value: 30, label: Text(l10n.expiring30Days)),
            ],
            selected: {_expiryDays},
            onSelectionChanged: (s) => setState(() => _expiryDays = s.first),
          ),
        ),
        Expanded(
          child: expiryAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text(e.toString())),
            data: (items) {
              if (items.isEmpty) {
                return Center(child: Text(l10n.noProductsFound));
              }
              return ListView.separated(
                itemCount: items.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final entry = items[index];
                  final dateStr = entry.product.expiryDate!
                      .toLocal()
                      .toString()
                      .substring(0, 10);
                  return ListTile(
                    title: Text(entry.product.name),
                    subtitle: Text(
                      '$dateStr (${entry.daysRemaining}d) • '
                      '${l10n.stockLabel}: ${Money.formatQuantityMilli(entry.stockMilli)}',
                    ),
                    trailing: entry.stockMilli > 0
                        ? OutlinedButton(
                            onPressed: () async {
                              await quickWriteOffWaste(
                                ref,
                                productId: entry.product.id,
                                currentStockMilli: entry.stockMilli,
                              );
                              ref.invalidate(
                                expiringProductsProvider(_expiryDays),
                              );
                              ref.invalidate(stockCatalogProvider);
                            },
                            child: Text(l10n.wasteReason),
                          )
                        : null,
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
