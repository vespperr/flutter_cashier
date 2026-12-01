import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/utils/money.dart';
import '../../../auth/presentation/session_provider.dart';
import '../../domain/product_models.dart';
import '../products_providers.dart';

enum _BulkScope { allActive, category, selected }

class BulkPriceEditDialog extends ConsumerStatefulWidget {
  const BulkPriceEditDialog({super.key, required this.selectedIds});

  final Set<String> selectedIds;

  static Future<int?> show(
    BuildContext context, {
    required Set<String> selectedIds,
  }) {
    return showDialog<int>(
      context: context,
      builder: (_) => BulkPriceEditDialog(selectedIds: selectedIds),
    );
  }

  @override
  ConsumerState<BulkPriceEditDialog> createState() =>
      _BulkPriceEditDialogState();
}

class _BulkPriceEditDialogState extends ConsumerState<BulkPriceEditDialog> {
  final _formKey = GlobalKey<FormState>();
  final _valueController = TextEditingController();

  late _BulkScope _scope;
  String? _categoryId;
  bool _isPercent = true;
  bool _isIncrease = true;
  bool _includeBuyPrice = false;
  bool _isSaving = false;
  int _targetCount = 0;

  @override
  void initState() {
    super.initState();
    _scope = widget.selectedIds.isNotEmpty
        ? _BulkScope.selected
        : _BulkScope.allActive;
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshTargetCount());
  }

  @override
  void dispose() {
    _valueController.dispose();
    super.dispose();
  }

  BulkPriceEditRequest _buildRequest(int signedValue) {
    return BulkPriceEditRequest(
      productIds: _scope == _BulkScope.selected ? widget.selectedIds : null,
      categoryId: _scope == _BulkScope.category ? _categoryId : null,
      isPercent: _isPercent,
      signedValue: signedValue,
      includeBuyPrice: _includeBuyPrice,
    );
  }

  Future<void> _refreshTargetCount() async {
    final count = await ref
        .read(productRepositoryProvider)
        .countBulkTargets(_buildRequest(0));
    if (mounted) {
      setState(() => _targetCount = count);
    }
  }

  Future<void> _apply() async {
    if (_isSaving || !(_formKey.currentState?.validate() ?? false)) return;

    final raw = _valueController.text.trim();
    final magnitude = _isPercent
        ? Money.parsePercentToBps(raw)
        : Money.parseToCents(raw);
    if (magnitude == null) return;

    final signedValue = _isIncrease ? magnitude : -magnitude;
    setState(() => _isSaving = true);

    try {
      final updatedCount = await ref
          .read(productRepositoryProvider)
          .applyBulkPriceEdit(
            _buildRequest(signedValue),
            userId: ref.read(sessionProvider).id,
          );
      if (mounted) {
        Navigator.of(context).pop(updatedCount);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final categories = ref.watch(categoriesProvider).asData?.value ?? const [];

    return AlertDialog(
      title: Text(l10n.bulkPriceEditTitle),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.bulkScopeLabel,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text(l10n.bulkAllActive),
                      selected: _scope == _BulkScope.allActive,
                      onSelected: (_) {
                        setState(() => _scope = _BulkScope.allActive);
                        _refreshTargetCount();
                      },
                    ),
                    ChoiceChip(
                      label: Text(l10n.bulkByCategory),
                      selected: _scope == _BulkScope.category,
                      onSelected: (_) {
                        setState(() {
                          _scope = _BulkScope.category;
                          _categoryId ??= categories.firstOrNull?.id;
                        });
                        _refreshTargetCount();
                      },
                    ),
                    if (widget.selectedIds.isNotEmpty)
                      ChoiceChip(
                        label: Text(
                          l10n.bulkSelectedOnly(widget.selectedIds.length),
                        ),
                        selected: _scope == _BulkScope.selected,
                        onSelected: (_) {
                          setState(() => _scope = _BulkScope.selected);
                          _refreshTargetCount();
                        },
                      ),
                  ],
                ),
                if (_scope == _BulkScope.category) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    initialValue: categories.any((c) => c.id == _categoryId)
                        ? _categoryId
                        : null,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l10n.categoryLabel),
                    items: [
                      for (final c in categories)
                        DropdownMenuItem<String?>(
                          value: c.id,
                          child: Text(c.name, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (v) {
                      setState(() => _categoryId = v);
                      _refreshTargetCount();
                    },
                  ),
                ],
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text(l10n.bulkModePercent),
                      selected: _isPercent,
                      onSelected: (_) => setState(() => _isPercent = true),
                    ),
                    ChoiceChip(
                      label: Text(l10n.bulkModeFixed),
                      selected: !_isPercent,
                      onSelected: (_) => setState(() => _isPercent = false),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text(l10n.bulkDirectionIncrease),
                      selected: _isIncrease,
                      onSelected: (_) => setState(() => _isIncrease = true),
                    ),
                    ChoiceChip(
                      label: Text(l10n.bulkDirectionDecrease),
                      selected: !_isIncrease,
                      onSelected: (_) => setState(() => _isIncrease = false),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('bulk_value_field'),
                  controller: _valueController,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  ],
                  decoration: InputDecoration(
                    labelText: l10n.bulkValueLabel,
                    suffixText: _isPercent ? '%' : Money.defaultSymbol,
                  ),
                  validator: (v) {
                    final raw = (v ?? '').trim();
                    if (_isPercent) {
                      return Money.parsePercentToBps(raw) == null
                          ? l10n.invalidTaxError
                          : null;
                    }
                    return Money.parseToCents(raw) == null
                        ? l10n.invalidSellPriceError
                        : null;
                  },
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.bulkUpdateBuyPriceLabel),
                  value: _includeBuyPrice,
                  onChanged: (v) =>
                      setState(() => _includeBuyPrice = v ?? false),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancelButton),
        ),
        FilledButton(
          key: const Key('bulk_apply_btn'),
          onPressed: (_isSaving || _targetCount == 0) ? null : _apply,
          child: Text(l10n.bulkApplyButton(_targetCount)),
        ),
      ],
    );
  }
}
