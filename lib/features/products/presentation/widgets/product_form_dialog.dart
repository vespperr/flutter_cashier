import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/seed_data.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/normalization.dart';
import '../../../auth/presentation/session_provider.dart';
import '../../../more/data/settings_repository.dart';
import '../../domain/product_models.dart';
import '../products_providers.dart';

enum ProductFormMode { quickAdd, create, edit }

sealed class ProductFormResult {
  const ProductFormResult();
}

class ProductFormSaved extends ProductFormResult {
  const ProductFormSaved(this.item);
  final ProductListItem item;
}

class ProductFormDeleted extends ProductFormResult {
  const ProductFormDeleted(this.productId);
  final String productId;
}

class _BarcodeRowControllers {
  _BarcodeRowControllers({
    this.id,
    String barcode = '',
    String packSize = '1',
    String label = '',
  }) : barcodeController = TextEditingController(text: barcode),
       packSizeController = TextEditingController(text: packSize),
       labelController = TextEditingController(text: label);

  final String? id;
  final TextEditingController barcodeController;
  final TextEditingController packSizeController;
  final TextEditingController labelController;

  void dispose() {
    barcodeController.dispose();
    packSizeController.dispose();
    labelController.dispose();
  }
}

/// Dialog for Quick Add, New Product, and Edit Product with multi-barcode
/// pack sizes, remembered Quick Add category, and strict duplicate protection.
class ProductFormDialog extends ConsumerStatefulWidget {
  const ProductFormDialog._({
    required this.mode,
    this.initialBarcode,
    this.existingItem,
  });

  static Future<ProductFormResult?> showQuickAdd(
    BuildContext context, {
    required String barcode,
  }) {
    return showDialog<ProductFormResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ProductFormDialog._(
        mode: ProductFormMode.quickAdd,
        initialBarcode: normalizeBarcode(barcode) ?? barcode.trim(),
      ),
    );
  }

  static Future<ProductFormResult?> showCreate(BuildContext context) {
    return showDialog<ProductFormResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const ProductFormDialog._(mode: ProductFormMode.create),
    );
  }

  static Future<ProductFormResult?> showEdit(
    BuildContext context, {
    required ProductListItem item,
  }) {
    return showDialog<ProductFormResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          ProductFormDialog._(mode: ProductFormMode.edit, existingItem: item),
    );
  }

  final ProductFormMode mode;
  final String? initialBarcode;
  final ProductListItem? existingItem;

  @override
  ConsumerState<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends ConsumerState<ProductFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late ProductFormMode _mode;
  ProductListItem? _editingItem;

  late final TextEditingController _nameController;
  late final TextEditingController _sellPriceController;
  late final TextEditingController _buyPriceController;
  late final TextEditingController _taxController;
  late final TextEditingController _minStockController;
  late final TextEditingController _stockController;
  late final TextEditingController _batchController;
  late final TextEditingController _imagePathController;

  final List<_BarcodeRowControllers> _barcodeRows = [];

  final _nameFocus = FocusNode();
  final _sellPriceFocus = FocusNode();
  final _buyPriceFocus = FocusNode();
  final _stockFocus = FocusNode();

  String? _selectedCategoryId;
  String? _selectedUnitId;
  DateTime? _expiryDate;
  bool _isActive = true;

  bool _isSaving = false;
  bool _isLookingUpOnline = false;
  bool _userEditedName = false;
  String? _conflictMessage;
  ProductListItem? _conflictItem;

  bool get _isQuickAdd => _mode == ProductFormMode.quickAdd;

  @override
  void initState() {
    super.initState();
    _mode = widget.mode;
    _editingItem = widget.existingItem;

    final p = _editingItem?.product;
    _nameController = TextEditingController(text: p?.name ?? '');
    _sellPriceController = TextEditingController(
      text: p != null ? Money.formatInput(p.sellPrice) : '',
    );
    _buyPriceController = TextEditingController(
      text: p?.buyPrice != null ? Money.formatInput(p!.buyPrice!) : '',
    );
    _taxController = TextEditingController(
      text: (p != null && p.taxRateBps > 0)
          ? Money.formatBps(p.taxRateBps)
          : '',
    );
    _minStockController = TextEditingController(
      text: p != null ? Money.formatQuantityMilli(p.minStockMilli) : '5',
    );
    _stockController = TextEditingController(
      text: _editingItem != null
          ? Money.formatQuantityMilli(_editingItem!.stockMilli)
          : '0',
    );
    _batchController = TextEditingController(text: p?.batchNumber ?? '');
    _imagePathController = TextEditingController(text: p?.imagePath ?? '');

    _selectedCategoryId = p?.categoryId;
    _selectedUnitId = p?.unitId;
    _expiryDate = p?.expiryDate;
    _isActive = p?.isActive ?? true;

    if (_editingItem != null && _editingItem!.barcodes.isNotEmpty) {
      for (final bc in _editingItem!.barcodes) {
        _barcodeRows.add(
          _BarcodeRowControllers(
            id: bc.id,
            barcode: bc.barcode,
            packSize: Money.formatQuantityMilli(bc.packSizeMilli),
            label: bc.label ?? '',
          ),
        );
      }
    } else if (widget.initialBarcode != null) {
      _barcodeRows.add(_BarcodeRowControllers(barcode: widget.initialBarcode!));
    } else if (_mode == ProductFormMode.create) {
      _barcodeRows.add(_BarcodeRowControllers());
    }

    _stockFocus.addListener(() {
      if (_stockFocus.hasFocus && _stockController.text.isNotEmpty) {
        _stockController.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _stockController.text.length,
        );
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) => _initAsyncState());
  }

  Future<void> _initAsyncState() async {
    if (!mounted) return;
    final repo = ref.read(productRepositoryProvider);

    // Ensure default unit is selected when creating.
    if (_selectedUnitId == null) {
      final units = await repo.getUnits();
      if (mounted && units.isNotEmpty) {
        final piece = units.where((u) => u.shortName == 'pc').firstOrNull;
        setState(() => _selectedUnitId = piece?.id ?? units.first.id);
      }
    }

    // Quick Add remembers last selected category.
    if (_isQuickAdd && _selectedCategoryId == null) {
      final lastCat = await ref
          .read(settingsRepositoryProvider)
          .getSetting(SettingKeys.lastQuickAddCategoryId);
      if (mounted && lastCat != null && lastCat.isNotEmpty) {
        final cats = await repo.getCategories();
        if (mounted && cats.any((c) => c.id == lastCat)) {
          setState(() => _selectedCategoryId = lastCat);
        }
      }
    }

    if (_isQuickAdd && widget.initialBarcode != null) {
      final existing = await repo.findByBarcode(widget.initialBarcode!);
      if (!mounted) return;
      if (existing != null) {
        _switchToExisting(existing);
        return;
      }

      setState(() => _isLookingUpOnline = true);
      final foundName = await ref
          .read(openFoodFactsServiceProvider)
          .lookupProductName(widget.initialBarcode!);
      if (!mounted) return;
      setState(() {
        _isLookingUpOnline = false;
        if (foundName != null &&
            !_userEditedName &&
            _nameController.text.trim().isEmpty) {
          _nameController.text = foundName;
          _nameController.selection = TextSelection(
            baseOffset: 0,
            extentOffset: foundName.length,
          );
        }
      });
    }
  }

  void _switchToExisting(ProductListItem item) {
    for (final row in _barcodeRows) {
      row.dispose();
    }
    _barcodeRows.clear();

    for (final bc in item.barcodes) {
      _barcodeRows.add(
        _BarcodeRowControllers(
          id: bc.id,
          barcode: bc.barcode,
          packSize: Money.formatQuantityMilli(bc.packSizeMilli),
          label: bc.label ?? '',
        ),
      );
    }

    setState(() {
      _mode = ProductFormMode.edit;
      _editingItem = item;
      _nameController.text = item.product.name;
      _sellPriceController.text = Money.formatInput(item.product.sellPrice);
      _buyPriceController.text = item.product.buyPrice != null
          ? Money.formatInput(item.product.buyPrice!)
          : '';
      _taxController.text = item.product.taxRateBps > 0
          ? Money.formatBps(item.product.taxRateBps)
          : '';
      _minStockController.text = Money.formatQuantityMilli(
        item.product.minStockMilli,
      );
      _stockController.text = Money.formatQuantityMilli(item.stockMilli);
      _batchController.text = item.product.batchNumber ?? '';
      _imagePathController.text = item.product.imagePath ?? '';
      _selectedCategoryId = item.product.categoryId;
      _selectedUnitId = item.product.unitId;
      _expiryDate = item.product.expiryDate;
      _isActive = item.product.isActive;
      _conflictMessage = null;
      _conflictItem = null;
    });
    _nameFocus.requestFocus();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _sellPriceController.dispose();
    _buyPriceController.dispose();
    _taxController.dispose();
    _minStockController.dispose();
    _stockController.dispose();
    _batchController.dispose();
    _imagePathController.dispose();
    for (final row in _barcodeRows) {
      row.dispose();
    }
    _nameFocus.dispose();
    _sellPriceFocus.dispose();
    _buyPriceFocus.dispose();
    _stockFocus.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final picked = await FilePicker.pickFile(type: FileType.image);
      final path = picked?.path;
      if (path != null && mounted) {
        setState(() => _imagePathController.text = path);
      }
    } catch (_) {
      // Ignore if platform picker is unavailable.
    }
  }

  Future<void> _pickExpiryDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiryDate?.toLocal() ?? now.add(const Duration(days: 30)),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(
        () => _expiryDate = DateTime.utc(picked.year, picked.month, picked.day),
      );
    }
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    if (_isSaving) return;

    setState(() {
      _conflictMessage = null;
      _conflictItem = null;
    });

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final sellPrice = Money.parseToCents(_sellPriceController.text);
    final buyRaw = _buyPriceController.text.trim();
    final buyPrice = buyRaw.isEmpty ? null : Money.parseToCents(buyRaw);
    final taxRaw = _taxController.text.trim();
    final taxBps = taxRaw.isEmpty ? 0 : (Money.parsePercentToBps(taxRaw) ?? 0);
    final minStockMilli =
        Money.parseQuantityToMilli(_minStockController.text) ?? 5000;
    final stockRaw = _stockController.text.trim();
    final stockMilli = stockRaw.isEmpty
        ? 0
        : (Money.parseQuantityToMilli(stockRaw, allowNegative: true) ?? 0);

    if (sellPrice == null) return;

    final barcodeDrafts = <ProductBarcodeDraft>[];
    for (final row in _barcodeRows) {
      final normBc = normalizeBarcode(row.barcodeController.text);
      if (normBc == null) continue;
      final pack = Money.parseQuantityToMilli(row.packSizeController.text);
      barcodeDrafts.add(
        ProductBarcodeDraft(
          id: row.id,
          barcode: normBc,
          packSizeMilli: (pack == null || pack <= 0) ? 1000 : pack,
          label: row.labelController.text.trim(),
        ),
      );
    }

    setState(() => _isSaving = true);
    try {
      final repo = ref.read(productRepositoryProvider);
      final userId = ref.read(sessionProvider).id;

      final res = await repo.saveProduct(
        id: _editingItem?.product.id,
        name: _nameController.text,
        categoryId: _selectedCategoryId,
        unitId: _selectedUnitId,
        sellPrice: sellPrice,
        buyPrice: buyPrice,
        taxRateBps: taxBps,
        minStockMilli: minStockMilli,
        targetStockMilli: stockMilli,
        batchNumber: _batchController.text,
        expiryDate: _expiryDate,
        imagePath: _imagePathController.text,
        isActive: _isActive,
        barcodes: barcodeDrafts,
        userId: userId,
      );

      if (!mounted) return;
      switch (res) {
        case ProductSaved(:final item):
          if (_isQuickAdd && _selectedCategoryId != null) {
            await ref
                .read(settingsRepositoryProvider)
                .setSetting(
                  SettingKeys.lastQuickAddCategoryId,
                  _selectedCategoryId!,
                );
          }
          if (!mounted) return;
          Navigator.of(context).pop(ProductFormSaved(item));
        case DuplicateProductName(:final existing):
          setState(() {
            _conflictMessage =
                '${l10n.alreadyExistsMessage}: ${existing.product.name}';
            _conflictItem = existing;
          });
        case DuplicateProductBarcode(:final existing, :final barcode):
          setState(() {
            _conflictMessage =
                '${l10n.alreadyExistsMessage}: $barcode (${existing.product.name})';
            _conflictItem = existing;
          });
        case ProductValidationError(:final message):
          setState(() {
            _conflictMessage = message;
            _conflictItem = null;
          });
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _confirmSoftDelete() async {
    final item = _editingItem;
    if (item == null || _isSaving) return;
    final l10n = AppLocalizations.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.confirmDeleteProductTitle),
        content: Text(l10n.confirmDeleteProductMessage(item.product.name)),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancelButton),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.deleteButton),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isSaving = true);
    try {
      await ref
          .read(productRepositoryProvider)
          .softDeleteProduct(
            item.product.id,
            userId: ref.read(sessionProvider).id,
          );
      if (mounted) {
        Navigator.of(context).pop(ProductFormDeleted(item.product.id));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final categories = ref.watch(categoriesProvider).asData?.value ?? const [];
    final units = ref.watch(unitsProvider).asData?.value ?? const [];

    final title = switch (_mode) {
      ProductFormMode.quickAdd => l10n.quickAddTitle,
      ProductFormMode.create => l10n.newProductTitle,
      ProductFormMode.edit => l10n.editProductTitle,
    };

    return AlertDialog(
      title: Row(
        children: [
          Expanded(child: Text(title)),
          IconButton(
            onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
      content: SizedBox(
        width: 540,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_conflictMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.error.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: theme.colorScheme.error),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _conflictMessage!,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.error,
                          ),
                        ),
                        if (_conflictItem != null) ...[
                          const SizedBox(height: 8),
                          FilledButton(
                            onPressed: () => _switchToExisting(_conflictItem!),
                            child: Text(l10n.openExistingProductButton),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                if (_isQuickAdd && _barcodeRows.isNotEmpty) ...[
                  TextFormField(
                    controller: _barcodeRows.first.barcodeController,
                    readOnly: true,
                    canRequestFocus: false,
                    decoration: InputDecoration(
                      labelText: l10n.barcodeLabel,
                      prefixIcon: const Icon(Icons.qr_code),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  key: const Key('product_name_field'),
                  controller: _nameController,
                  focusNode: _nameFocus,
                  autofocus: true,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => _userEditedName = true,
                  onFieldSubmitted: (_) => _sellPriceFocus.requestFocus(),
                  decoration: InputDecoration(
                    labelText: l10n.nameLabel,
                    suffixIcon: _isLookingUpOnline
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : null,
                  ),
                  validator: (v) => cleanProductName(v ?? '').isEmpty
                      ? l10n.nameRequiredError
                      : null,
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: const Key('product_sell_price_field'),
                        controller: _sellPriceController,
                        focusNode: _sellPriceFocus,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                        ],
                        textInputAction: TextInputAction.next,
                        onFieldSubmitted: (_) => _buyPriceFocus.requestFocus(),
                        decoration: InputDecoration(
                          labelText: l10n.sellPriceLabel,
                          prefixText: '${Money.defaultSymbol} ',
                        ),
                        validator: (v) => Money.parseToCents(v ?? '') == null
                            ? l10n.invalidSellPriceError
                            : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        key: const Key('product_buy_price_field'),
                        controller: _buyPriceController,
                        focusNode: _buyPriceFocus,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                        ],
                        textInputAction: TextInputAction.next,
                        onFieldSubmitted: (_) => _stockFocus.requestFocus(),
                        decoration: InputDecoration(
                          labelText: l10n.buyPriceLabel,
                          prefixText: '${Money.defaultSymbol} ',
                        ),
                        validator: (v) {
                          final raw = (v ?? '').trim();
                          if (raw.isEmpty) return null;
                          return Money.parseToCents(raw) == null
                              ? l10n.invalidBuyPriceError
                              : null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String?>(
                        key: const Key('product_category_dropdown'),
                        initialValue:
                            categories.any((c) => c.id == _selectedCategoryId)
                            ? _selectedCategoryId
                            : null,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: l10n.categoryLabel,
                        ),
                        items: [
                          DropdownMenuItem<String?>(
                            value: null,
                            child: Text(
                              l10n.noCategory,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          for (final c in categories)
                            DropdownMenuItem<String?>(
                              value: c.id,
                              child: Text(
                                c.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (value) =>
                            setState(() => _selectedCategoryId = value),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String?>(
                        key: const Key('product_unit_dropdown'),
                        initialValue: units.any((u) => u.id == _selectedUnitId)
                            ? _selectedUnitId
                            : null,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: l10n.unitLabel),
                        items: [
                          for (final u in units)
                            DropdownMenuItem<String?>(
                              value: u.id,
                              child: Text(
                                '${u.name} (${u.shortName})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (value) =>
                            setState(() => _selectedUnitId = value),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('product_stock_field'),
                  controller: _stockController,
                  focusNode: _stockFocus,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^-?[0-9.]*')),
                  ],
                  textInputAction: _isQuickAdd
                      ? TextInputAction.done
                      : TextInputAction.next,
                  onFieldSubmitted: _isQuickAdd ? (_) => _submit() : null,
                  decoration: InputDecoration(labelText: l10n.stockLabel),
                  validator: (v) {
                    final raw = (v ?? '').trim();
                    if (raw.isEmpty) return null;
                    return Money.parseQuantityToMilli(
                              raw,
                              allowNegative: true,
                            ) ==
                            null
                        ? l10n.invalidQuantityError
                        : null;
                  },
                ),
                if (!_isQuickAdd) ...[
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _taxController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9.]'),
                            ),
                          ],
                          decoration: InputDecoration(
                            labelText: l10n.taxRateLabel,
                          ),
                          validator: (v) {
                            final raw = (v ?? '').trim();
                            if (raw.isEmpty) return null;
                            return Money.parsePercentToBps(raw) == null
                                ? l10n.invalidTaxError
                                : null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _minStockController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9.]'),
                            ),
                          ],
                          decoration: InputDecoration(
                            labelText: l10n.minStockLabel,
                          ),
                          validator: (v) {
                            final raw = (v ?? '').trim();
                            if (raw.isEmpty) return null;
                            return Money.parseQuantityToMilli(raw) == null
                                ? l10n.invalidQuantityError
                                : null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _batchController,
                          decoration: InputDecoration(
                            labelText: l10n.batchLabel,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: l10n.expiryDateLabel,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _expiryDate == null
                                      ? '-'
                                      : _expiryDate!
                                            .toIso8601String()
                                            .substring(0, 10),
                                ),
                              ),
                              IconButton(
                                onPressed: _pickExpiryDate,
                                icon: const Icon(
                                  Icons.calendar_today,
                                  size: 20,
                                ),
                              ),
                              if (_expiryDate != null)
                                IconButton(
                                  onPressed: () =>
                                      setState(() => _expiryDate = null),
                                  icon: const Icon(Icons.clear, size: 20),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _imagePathController,
                          decoration: InputDecoration(
                            labelText: l10n.imagePathLabel,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: _pickImage,
                        icon: const Icon(Icons.image_outlined),
                        label: Text(l10n.pickImageButton),
                      ),
                    ],
                  ),
                  if (_imagePathController.text.trim().isNotEmpty &&
                      File(_imagePathController.text.trim()).existsSync()) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          File(_imagePathController.text.trim()),
                          width: 72,
                          height: 72,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.activeLabel),
                    value: _isActive,
                    onChanged: (v) => setState(() => _isActive = v),
                  ),
                  const Divider(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.barcodesSectionTitle,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      TextButton.icon(
                        key: const Key('add_barcode_row_btn'),
                        onPressed: () => setState(
                          () => _barcodeRows.add(_BarcodeRowControllers()),
                        ),
                        icon: const Icon(Icons.add),
                        label: Text(l10n.addBarcodeRow),
                      ),
                    ],
                  ),
                  for (var i = 0; i < _barcodeRows.length; i++) ...[
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextFormField(
                            key: Key('barcode_row_code_$i'),
                            controller: _barcodeRows[i].barcodeController,
                            decoration: InputDecoration(
                              labelText: l10n.barcodeLabel,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: TextFormField(
                            key: Key('barcode_row_pack_$i'),
                            controller: _barcodeRows[i].packSizeController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[0-9.]'),
                              ),
                            ],
                            decoration: InputDecoration(
                              labelText: l10n.packSizeLabel,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: TextFormField(
                            controller: _barcodeRows[i].labelController,
                            decoration: InputDecoration(
                              labelText: l10n.barcodeLabelHint,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            setState(() {
                              final removed = _barcodeRows.removeAt(i);
                              removed.dispose();
                            });
                          },
                          icon: Icon(
                            Icons.delete_outline,
                            color: theme.colorScheme.error,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        if (_mode == ProductFormMode.edit)
          OutlinedButton(
            key: const Key('product_delete_btn'),
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
            ),
            onPressed: _isSaving ? null : _confirmSoftDelete,
            child: Text(l10n.deleteButton),
          ),
        OutlinedButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancelButton),
        ),
        FilledButton(
          key: const Key('product_save_btn'),
          style: FilledButton.styleFrom(
            backgroundColor: theme.colorScheme.secondary,
          ),
          onPressed: _isSaving ? null : _submit,
          child: _isSaving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(l10n.saveButton),
        ),
      ],
    );
  }
}
