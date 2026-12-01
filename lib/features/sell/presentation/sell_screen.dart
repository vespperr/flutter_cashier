import 'dart:io';

import 'package:drift/drift.dart' hide Column;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/database/seed_data.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/printing/printer_settings.dart';
import '../../../core/printing/receipt_printer.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/normalization.dart';
import '../../auth/presentation/session_provider.dart';
import '../../auth/presentation/widgets/admin_pin_dialog.dart';
import '../../more/data/settings_repository.dart';
import '../../products/domain/product_models.dart';
import '../../products/presentation/products_providers.dart';
import '../../products/presentation/widgets/camera_scanner_dialog.dart';
import '../../products/presentation/widgets/product_form_dialog.dart';
import '../data/beep_service.dart';
import '../domain/cart_models.dart';
import '../domain/scale_barcode_parser.dart';
import 'sell_providers.dart';
import 'widgets/pay_dialog.dart';

class SellScreen extends ConsumerStatefulWidget {
  const SellScreen({super.key});

  @override
  ConsumerState<SellScreen> createState() => _SellScreenState();
}

class _SellScreenState extends ConsumerState<SellScreen> {
  final _scanController = TextEditingController();
  final _scanFocus = FocusNode();
  final _scaleParser = const ScaleBarcodeParser();

  bool _isHandlingScan = false;
  bool _isCheckingOut = false;

  bool get _supportsCameraScanner =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refocusScanner());
  }

  @override
  void dispose() {
    _scanController.dispose();
    _scanFocus.dispose();
    super.dispose();
  }

  void _refocusScanner() {
    if (mounted) _scanFocus.requestFocus();
  }

  void _clearSearch() {
    _scanController.clear();
    ref.read(sellSearchQueryProvider.notifier).clear();
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _addProductAndBeep(
    ProductListItem item, {
    int quantityMilli = 1000,
    String? barcode,
  }) async {
    ref
        .read(cartProvider.notifier)
        .addProduct(item, quantityMilli: quantityMilli, barcode: barcode);
    _clearSearch();
    await ref.read(beepServiceProvider).playScanBeep();
    _refocusScanner();
  }

  Future<void> _handleScanSubmit(String raw) async {
    if (_isHandlingScan) return;
    final normalized = normalizeBarcode(raw);
    if (normalized == null) {
      _clearSearch();
      _refocusScanner();
      return;
    }

    _isHandlingScan = true;
    try {
      final repo = ref.read(productRepositoryProvider);

      // 1. Exact barcode match (single or box pack size).
      final exact = await repo.findProductAndPackByBarcode(normalized);
      if (!mounted) return;
      if (exact != null) {
        await _addProductAndBeep(
          exact.item,
          quantityMilli: exact.packSizeMilli,
          barcode: exact.barcode,
        );
        return;
      }

      // 2. Weight/price scale barcode (EAN-13 starting with configured prefix).
      final scaleCfg = ref.read(scaleBarcodeConfigProvider);
      final parsedScale = _scaleParser.tryParse(normalized, scaleCfg);
      if (parsedScale != null) {
        final scaleItem = await repo.findByScaleItemCode(parsedScale.itemCode);
        if (!mounted) return;
        if (scaleItem != null) {
          final qtyMilli = parsedScale.mode == ScaleBarcodeMode.weight
              ? parsedScale.embeddedValue
              : (scaleItem.product.sellPrice > 0
                    ? (parsedScale.embeddedValue * 1000 +
                              (scaleItem.product.sellPrice ~/ 2)) ~/
                          scaleItem.product.sellPrice
                    : 1000);
          await _addProductAndBeep(
            scaleItem,
            quantityMilli: qtyMilli <= 0 ? 1000 : qtyMilli,
            barcode: normalized,
          );
          return;
        }
      }

      // 3. Name/partial search or Quick Add.
      if (RegExp(r'^\d{6,}$').hasMatch(normalized)) {
        await _openQuickAdd(normalized);
        return;
      }

      final matches = await repo
          .watchCatalog(
            filter: ProductFilter(query: raw, activeFilter: true),
            limit: 10,
          )
          .first;
      if (!mounted) return;

      if (looksLikeBarcode(raw) && matches.isEmpty) {
        await _openQuickAdd(normalized);
        return;
      }

      if (matches.length == 1) {
        await _addProductAndBeep(matches.first);
        return;
      }

      _refocusScanner();
    } finally {
      _isHandlingScan = false;
    }
  }

  Future<void> _openQuickAdd(String barcode) async {
    _clearSearch();
    final res = await ProductFormDialog.showQuickAdd(context, barcode: barcode);
    if (!mounted) return;

    switch (res) {
      case ProductFormSaved(:final item):
        ref.read(cartProvider.notifier).addProduct(item, barcode: barcode);
        await ref.read(beepServiceProvider).playScanBeep();
      case ProductFormDeleted(:final productId):
        ref.read(cartProvider.notifier).removeLine(productId);
      case null:
        break;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _refocusScanner());
  }

  Future<void> _openCameraScanner() async {
    final code = await CameraScannerDialog.show(context);
    if (!mounted) return;
    if (code != null) {
      await _handleScanSubmit(code);
    } else {
      _refocusScanner();
    }
  }

  Future<void> _overrideLinePrice(CartLine line) async {
    final l10n = AppLocalizations.of(context);
    final session = ref.read(sessionProvider);
    if (!session.isAdmin && !session.hasPermission('price.override')) {
      final approver = await showAdminPinDialog(
        context,
        ref,
        requiredPermission: 'price.override',
      );
      if (approver == null || !mounted) {
        _refocusScanner();
        return;
      }
    }

    final controller = TextEditingController(
      text: Money.formatInput(line.unitSellPrice),
    );
    final updated = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${l10n.priceOverrideTitle}: ${line.product.name}'),
        content: TextField(
          key: const Key('override_price_field'),
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onSubmitted: (_) {
            final cents = Money.parseToCents(controller.text);
            if (cents != null) Navigator.of(ctx).pop(cents);
          },
          decoration: InputDecoration(labelText: l10n.sellPriceLabel),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.cancelButton),
          ),
          FilledButton(
            onPressed: () {
              final cents = Money.parseToCents(controller.text);
              if (cents != null) Navigator.of(ctx).pop(cents);
            },
            child: Text(l10n.saveButton),
          ),
        ],
      ),
    );
    controller.dispose();
    if (updated != null && mounted) {
      ref.read(cartProvider.notifier).setLinePrice(line.product.id, updated);
    }
    _refocusScanner();
  }

  Future<void> _enterWeight(CartLine line) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController(
      text: Money.formatQuantityMilli(line.quantityMilli),
    );
    final qtyMilli = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${l10n.weightInputTitle}: ${line.product.name}'),
        content: TextField(
          key: const Key('weight_input_field'),
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onSubmitted: (_) {
            final q = Money.parseQuantityToMilli(controller.text);
            if (q != null && q > 0) Navigator.of(ctx).pop(q);
          },
          decoration: InputDecoration(labelText: l10n.weightKgLabel),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.cancelButton),
          ),
          FilledButton(
            onPressed: () {
              final q = Money.parseQuantityToMilli(controller.text);
              if (q != null && q > 0) Navigator.of(ctx).pop(q);
            },
            child: Text(l10n.saveButton),
          ),
        ],
      ),
    );
    controller.dispose();
    if (qtyMilli != null && mounted) {
      ref
          .read(cartProvider.notifier)
          .setLineQuantityMilli(line.product.id, qtyMilli);
    }
    _refocusScanner();
  }

  Future<void> _editLineDiscount(CartLine line) async {
    final l10n = AppLocalizations.of(context);
    var isPercent = line.discountIsPercent;
    final ctrl = TextEditingController(
      text: line.discountValue == 0
          ? ''
          : (isPercent
                ? Money.formatBps(line.discountValue)
                : Money.formatInput(line.discountValue)),
    );

    final res = await showDialog<({bool isPercent, int value})>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text('${l10n.lineDiscountTitle}: ${line.product.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: Text(l10n.bulkModeFixed),
                    selected: !isPercent,
                    onSelected: (_) => setLocal(() => isPercent = false),
                  ),
                  ChoiceChip(
                    label: Text(l10n.bulkModePercent),
                    selected: isPercent,
                    onSelected: (_) => setLocal(() => isPercent = true),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: ctrl,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: l10n.discountLabel),
              ),
            ],
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.cancelButton),
            ),
            FilledButton(
              onPressed: () {
                final raw = ctrl.text.trim();
                if (raw.isEmpty) {
                  Navigator.of(ctx).pop((isPercent: isPercent, value: 0));
                  return;
                }
                final val = isPercent
                    ? Money.parsePercentToBps(raw)
                    : Money.parseToCents(raw);
                if (val != null) {
                  Navigator.of(ctx).pop((isPercent: isPercent, value: val));
                }
              },
              child: Text(l10n.saveButton),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
    if (res != null && mounted) {
      ref
          .read(cartProvider.notifier)
          .setLineDiscount(
            line.product.id,
            isPercent: res.isPercent,
            value: res.value,
          );
    }
    _refocusScanner();
  }

  Future<void> _openSaleDiscountDialog(CartState cart) async {
    if (cart.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    var isPercent = cart.saleDiscountIsPercent;
    final ctrl = TextEditingController(
      text: cart.saleDiscountValue == 0
          ? ''
          : (isPercent
                ? Money.formatBps(cart.saleDiscountValue)
                : Money.formatInput(cart.saleDiscountValue)),
    );

    final res = await showDialog<({bool isPercent, int value})>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(l10n.saleDiscountTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: Text(l10n.bulkModePercent),
                    selected: isPercent,
                    onSelected: (_) => setLocal(() => isPercent = true),
                  ),
                  ChoiceChip(
                    label: Text(l10n.bulkModeFixed),
                    selected: !isPercent,
                    onSelected: (_) => setLocal(() => isPercent = false),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                key: const Key('sale_discount_field'),
                controller: ctrl,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: l10n.discountLabel),
              ),
            ],
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.cancelButton),
            ),
            FilledButton(
              onPressed: () {
                final raw = ctrl.text.trim();
                if (raw.isEmpty) {
                  Navigator.of(ctx).pop((isPercent: isPercent, value: 0));
                  return;
                }
                final val = isPercent
                    ? Money.parsePercentToBps(raw)
                    : Money.parseToCents(raw);
                if (val != null) {
                  Navigator.of(ctx).pop((isPercent: isPercent, value: val));
                }
              },
              child: Text(l10n.saveButton),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
    if (res == null || !mounted) {
      _refocusScanner();
      return;
    }

    // Check role discount limit.
    final session = ref.read(sessionProvider);
    if (!session.isAdmin && !session.hasPermission('discount.unlimited')) {
      final settings = ref.read(allSettingsProvider).asData?.value ?? const {};
      final maxBps =
          int.tryParse(settings[SettingKeys.cashierMaxDiscountBps] ?? '') ??
          1000;
      final candidateBps = res.isPercent
          ? res.value
          : (cart.subtotalAmount > 0
                ? (res.value * 10000) ~/ cart.subtotalAmount
                : 0);
      if (candidateBps > maxBps) {
        final approver = await showAdminPinDialog(
          context,
          ref,
          requiredPermission: 'discount.unlimited',
          subtitle: l10n.discountExceedsRoleLimit,
        );
        if (approver == null || !mounted) {
          _refocusScanner();
          return;
        }
      }
    }

    ref
        .read(cartProvider.notifier)
        .setSaleDiscount(isPercent: res.isPercent, value: res.value);
    _refocusScanner();
  }

  Future<void> _openCustomerPicker() async {
    final l10n = AppLocalizations.of(context);
    final db = ref.read(appDatabaseProvider);
    final customers =
        await (db.select(db.customers)
              ..where((t) => t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm.asc(t.name)]))
            .get();
    if (!mounted) return;

    final selected = await showDialog<Customer?>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.customersTitle),
        content: SizedBox(
          width: 400,
          height: 280,
          child: ListView(
            children: [
              ListTile(
                title: Text(l10n.clearButton),
                onTap: () => Navigator.of(ctx).pop(null),
              ),
              for (final c in customers)
                ListTile(
                  title: Text(c.name),
                  subtitle: Text(
                    '${c.phone}  •  ${l10n.balanceLabel}: ${Money.format(c.balance)}',
                  ),
                  onTap: () => Navigator.of(ctx).pop(c),
                ),
            ],
          ),
        ),
      ),
    );
    if (mounted) {
      ref.read(cartProvider.notifier).attachCustomer(selected);
    }
    _refocusScanner();
  }

  Future<void> _openRecallDialog(CartState cart) async {
    if (cart.heldCarts.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    if (cart.heldCarts.length == 1 && cart.isEmpty) {
      ref.read(cartProvider.notifier).recallHeldCart(cart.heldCarts.first.id);
      _refocusScanner();
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final held = ref.watch(cartProvider).heldCarts;
          return AlertDialog(
            title: Text(l10n.heldSalesTitle),
            content: SizedBox(
              width: 420,
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: held.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, idx) {
                  final h = held[idx];
                  return Card(
                    child: ListTile(
                      title: Text(
                        '${h.lines.length} ${l10n.productsTitle} • ${Money.format(h.totalAmount)}',
                      ),
                      trailing: Wrap(
                        spacing: 6,
                        children: [
                          OutlinedButton(
                            onPressed: () => ref
                                .read(cartProvider.notifier)
                                .discardHeldCart(h.id),
                            child: Text(l10n.discardButton),
                          ),
                          FilledButton(
                            onPressed: () {
                              ref
                                  .read(cartProvider.notifier)
                                  .recallHeldCart(h.id);
                              Navigator.of(ctx).pop();
                            },
                            child: Text(l10n.resumeButton),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            actions: [
              OutlinedButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(l10n.cancelButton),
              ),
            ],
          );
        },
      ),
    );
    _refocusScanner();
  }

  Future<void> _onPayPressed(CartState cart) async {
    if (cart.isEmpty || _isCheckingOut) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _isCheckingOut = true);

    try {
      final res = await PayDialog.show(context, cart: cart);
      if (!mounted || res == null) return;

      ref.read(cartProvider.notifier).clearActiveCart();
      if (!res.printResult.success) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              duration: const Duration(seconds: 5),
              content: Text(
                l10n.salePrintFailedNotice(
                  res.receipt.sale.receiptNumber,
                  res.printResult.errorMessage ?? '',
                ),
              ),
              action: SnackBarAction(
                label: l10n.reprintButton,
                onPressed: () => ref
                    .read(receiptPrinterProvider)
                    .printSaleReceipt(
                      res.receipt,
                      ref.read(printerSettingsProvider),
                    ),
              ),
            ),
          );
      } else {
        _showSnack(l10n.saleCompletedNotice(res.receipt.sale.receiptNumber));
      }
    } finally {
      if (mounted) {
        setState(() => _isCheckingOut = false);
        WidgetsBinding.instance.addPostFrameCallback((_) => _refocusScanner());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cart = ref.watch(cartProvider);
    final searchQuery = ref.watch(sellSearchQueryProvider);
    final searchAsync = ref.watch(sellSearchResultsProvider);
    final lastReceipt = ref.watch(lastReceiptProvider);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.f1): _refocusScanner,
        const SingleActivator(LogicalKeyboardKey.f2): () {
          if (!cart.isEmpty) {
            ref.read(cartProvider.notifier).holdCurrentCart();
            _refocusScanner();
          }
        },
        const SingleActivator(LogicalKeyboardKey.f3): () =>
            _openRecallDialog(cart),
        const SingleActivator(LogicalKeyboardKey.f4): () =>
            _openSaleDiscountDialog(cart),
        const SingleActivator(LogicalKeyboardKey.f5): _openCustomerPicker,
        const SingleActivator(LogicalKeyboardKey.f9): () => _onPayPressed(cart),
        const SingleActivator(LogicalKeyboardKey.escape): () {
          _clearSearch();
          _refocusScanner();
        },
        const SingleActivator(LogicalKeyboardKey.numpadAdd): () {
          if (_scanController.text.isEmpty && cart.lines.isNotEmpty) {
            ref
                .read(cartProvider.notifier)
                .incrementLine(cart.lines.last.product.id);
          }
        },
        const SingleActivator(LogicalKeyboardKey.numpadSubtract): () {
          if (_scanController.text.isEmpty && cart.lines.isNotEmpty) {
            ref
                .read(cartProvider.notifier)
                .decrementLine(cart.lines.last.product.id);
          }
        },
      },
      child: Scaffold(
        body: SafeArea(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: _refocusScanner,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: _buildTopBar(l10n, cart, searchQuery, lastReceipt),
                ),
                if (searchQuery.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Card(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 180),
                        child: searchAsync.when(
                          loading: () => const Padding(
                            padding: EdgeInsets.all(12),
                            child: Center(child: CircularProgressIndicator()),
                          ),
                          error: (e, _) => Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(l10n.errorLoadingData(e.toString())),
                          ),
                          data: (items) {
                            if (items.isEmpty) {
                              return Padding(
                                padding: const EdgeInsets.all(12),
                                child: Text(l10n.noProductsFound),
                              );
                            }
                            return ListView.separated(
                              shrinkWrap: true,
                              itemCount: items.length,
                              separatorBuilder: (_, _) =>
                                  const Divider(height: 1),
                              itemBuilder: (_, idx) {
                                final item = items[idx];
                                return ListTile(
                                  title: Text(item.product.name),
                                  subtitle: Text(
                                    '${item.primaryBarcode ?? l10n.noBarcodeLabel} • ${l10n.stockLabel}: ${Money.formatQuantityMilli(item.stockMilli)}',
                                  ),
                                  trailing: Text(
                                    Money.format(item.product.sellPrice),
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  onTap: () => _addProductAndBeep(item),
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                if (cart.attachedCustomer != null || cart.note.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Wrap(
                      spacing: 8,
                      children: [
                        if (cart.attachedCustomer != null)
                          InputChip(
                            label: Text(
                              '${cart.attachedCustomer!.name} (${Money.format(cart.attachedCustomer!.balance)})',
                            ),
                            onDeleted: () {
                              ref
                                  .read(cartProvider.notifier)
                                  .attachCustomer(null);
                              _refocusScanner();
                            },
                          ),
                      ],
                    ),
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: cart.isEmpty
                        ? Center(
                            child: SingleChildScrollView(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.shopping_cart_outlined,
                                    size: 64,
                                    color: theme.colorScheme.outline,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    l10n.readyToScanTitle,
                                    style: theme.textTheme.headlineMedium,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    l10n.readyToScanSubtitle,
                                    style: theme.textTheme.bodyLarge,
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.separated(
                            itemCount: cart.lines.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (_, idx) {
                              final line = cart.lines[idx];
                              return _CartLineCard(
                                line: line,
                                onIncrement: () {
                                  ref
                                      .read(cartProvider.notifier)
                                      .incrementLine(line.product.id);
                                  _refocusScanner();
                                },
                                onDecrement: () {
                                  ref
                                      .read(cartProvider.notifier)
                                      .decrementLine(line.product.id);
                                  _refocusScanner();
                                },
                                onEditWeight: () => _enterWeight(line),
                                onOverridePrice: () => _overrideLinePrice(line),
                                onDiscount: () => _editLineDiscount(line),
                                onRemove: () {
                                  ref
                                      .read(cartProvider.notifier)
                                      .removeLine(line.product.id);
                                  _refocusScanner();
                                },
                              );
                            },
                          ),
                  ),
                ),
                _buildFooter(l10n, theme, cart),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(
    AppLocalizations l10n,
    CartState cart,
    String query,
    dynamic lastReceipt,
  ) {
    final scanField = TextField(
      key: const Key('sell_scan_field'),
      controller: _scanController,
      focusNode: _scanFocus,
      autofocus: true,
      textInputAction: TextInputAction.done,
      onChanged: (v) => ref.read(sellSearchQueryProvider.notifier).setQuery(v),
      onSubmitted: _handleScanSubmit,
      decoration: InputDecoration(
        labelText: l10n.sellScanHint,
        prefixIcon: const Icon(Icons.qr_code_scanner, size: 26),
        suffixIcon: query.isNotEmpty
            ? IconButton(
                onPressed: () {
                  _clearSearch();
                  _refocusScanner();
                },
                icon: const Icon(Icons.clear),
              )
            : null,
      ),
    );

    final quickActions = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (_supportsCameraScanner)
          OutlinedButton.icon(
            onPressed: _openCameraScanner,
            icon: const Icon(Icons.camera_alt_outlined),
            label: Text(l10n.cameraScan),
          ),
        OutlinedButton.icon(
          key: const Key('sell_customer_btn'),
          onPressed: _openCustomerPicker,
          icon: const Icon(Icons.person_outline),
          label: Text(l10n.customerAction),
        ),
        if (cart.heldCarts.isNotEmpty)
          OutlinedButton.icon(
            key: const Key('sell_recall_btn'),
            onPressed: () => _openRecallDialog(cart),
            icon: const Icon(Icons.pause_circle_outline),
            label: Text(l10n.recallAction(cart.heldCarts.length)),
          ),
        if (lastReceipt != null)
          OutlinedButton.icon(
            key: const Key('sell_reprint_btn'),
            onPressed: () async {
              final res = await ref
                  .read(receiptPrinterProvider)
                  .printSaleReceipt(
                    lastReceipt,
                    ref.read(printerSettingsProvider),
                  );
              if (!mounted) return;
              _showSnack(
                res.success
                    ? l10n.printSuccessNotice
                    : (res.errorMessage ?? ''),
              );
              _refocusScanner();
            },
            icon: const Icon(Icons.print_outlined),
            label: Text(l10n.reprintLastReceipt),
          ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [scanField, const SizedBox(height: 8), quickActions],
    );
  }

  Widget _buildFooter(AppLocalizations l10n, ThemeData theme, CartState cart) {
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(top: BorderSide(color: theme.colorScheme.outline)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 680;
          final totals = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (cart.saleDiscountAmount > 0 || cart.taxAmount > 0)
                Text(
                  '${l10n.subtotalLabel}: ${Money.format(cart.subtotalAmount)}'
                  '${cart.saleDiscountAmount > 0 ? ' • ${l10n.discountLabel}: -${Money.format(cart.saleDiscountAmount)}' : ''}'
                  '${cart.taxAmount > 0 ? ' • ${l10n.taxLabel}: ${Money.format(cart.taxAmount)}' : ''}',
                  style: theme.textTheme.bodyMedium,
                ),
              Text(
                Money.format(cart.totalAmount),
                key: const Key('sell_total_amount'),
                style: TextStyle(
                  fontSize: compact ? 28 : 34,
                  fontWeight: FontWeight.w900,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          );

          final buttons = Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (!cart.isEmpty) ...[
                OutlinedButton(
                  key: const Key('sell_discount_btn'),
                  onPressed: () => _openSaleDiscountDialog(cart),
                  child: Text(l10n.discountAction),
                ),
                OutlinedButton(
                  key: const Key('sell_hold_btn'),
                  onPressed: () {
                    ref.read(cartProvider.notifier).holdCurrentCart();
                    _refocusScanner();
                  },
                  child: Text(l10n.holdAction),
                ),
                OutlinedButton(
                  key: const Key('sell_void_btn'),
                  onPressed: () async {
                    await ref
                        .read(salesRepositoryProvider)
                        .logVoidCart(
                          cart: cart,
                          userId: ref.read(sessionProvider).id,
                        );
                    ref.read(cartProvider.notifier).clearActiveCart();
                    _refocusScanner();
                  },
                  child: Text(l10n.voidCartAction),
                ),
              ],
              SizedBox(
                width: compact ? double.infinity : 190,
                height: 58,
                child: FilledButton(
                  key: const Key('sell_pay_button'),
                  style: FilledButton.styleFrom(
                    backgroundColor: theme.colorScheme.secondary,
                  ),
                  onPressed: (cart.isEmpty || _isCheckingOut)
                      ? null
                      : () => _onPayPressed(cart),
                  child: Text(
                    l10n.payAction,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ],
          );

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [totals, const SizedBox(height: 10), buttons],
            );
          }

          return Row(
            children: [
              Expanded(child: totals),
              const SizedBox(width: 12),
              buttons,
            ],
          );
        },
      ),
    );
  }
}

class _CartLineCard extends StatelessWidget {
  const _CartLineCard({
    required this.line,
    required this.onIncrement,
    required this.onDecrement,
    required this.onEditWeight,
    required this.onOverridePrice,
    required this.onDiscount,
    required this.onRemove,
  });

  final CartLine line;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onEditWeight;
  final VoidCallback onOverridePrice;
  final VoidCallback onDiscount;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final unitShort = line.unit?.shortName ?? '';

    return Card(
      key: Key('cart_row_${line.product.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 180, maxWidth: 320),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(line.product.name, style: theme.textTheme.titleMedium),
                  Wrap(
                    spacing: 8,
                    children: [
                      InkWell(
                        key: Key('cart_price_${line.product.id}'),
                        onTap: onOverridePrice,
                        child: Text(
                          Money.format(line.unitSellPrice),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                      if (line.isZeroOrLowStock)
                        Text(
                          l10n.zeroStockWarning,
                          key: Key('cart_stock_warn_${line.product.id}'),
                          style: TextStyle(
                            color: theme.colorScheme.error,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      if (line.isBelowCost)
                        Text(
                          l10n.belowCostWarning,
                          key: Key('cart_cost_warn_${line.product.id}'),
                          style: const TextStyle(
                            color: Color(0xFFB45309),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  key: Key('cart_dec_${line.product.id}'),
                  onPressed: onDecrement,
                  icon: const Icon(Icons.remove_circle_outline, size: 28),
                ),
                InkWell(
                  onTap: line.isWeightBased ? onEditWeight : null,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      '${Money.formatQuantityMilli(line.quantityMilli)}${unitShort.isNotEmpty ? ' $unitShort' : ''}',
                      key: Key('cart_qty_${line.product.id}'),
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ),
                IconButton(
                  key: Key('cart_inc_${line.product.id}'),
                  onPressed: onIncrement,
                  icon: const Icon(Icons.add_circle_outline, size: 28),
                ),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: l10n.discountLabel,
                  onPressed: onDiscount,
                  icon: const Icon(Icons.percent),
                ),
                Text(
                  Money.format(line.lineTotal),
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
                IconButton(
                  key: Key('cart_remove_${line.product.id}'),
                  onPressed: onRemove,
                  icon: Icon(
                    Icons.delete_outline,
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
