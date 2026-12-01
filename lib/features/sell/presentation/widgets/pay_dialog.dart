import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/printing/esc_pos_receipt_builder.dart';
import '../../../../core/printing/printer_settings.dart';
import '../../../../core/printing/receipt_printer.dart';
import '../../../../core/utils/money.dart';
import '../../../auth/presentation/session_provider.dart';
import '../../data/sales_repository.dart';
import '../../domain/cart_models.dart';
import '../sell_providers.dart';

enum _PayTab { cash, card, credit, split }

class PayDialogResult {
  const PayDialogResult({required this.receipt, required this.printResult});

  final ReceiptPayload receipt;
  final PrintResult printResult;
}

class PayDialog extends ConsumerStatefulWidget {
  const PayDialog({super.key, required this.cart});

  final CartState cart;

  static Future<PayDialogResult?> show(
    BuildContext context, {
    required CartState cart,
  }) {
    return showDialog<PayDialogResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PayDialog(cart: cart),
    );
  }

  @override
  ConsumerState<PayDialog> createState() => _PayDialogState();
}

class _PayDialogState extends ConsumerState<PayDialog> {
  late final String _saleId;
  late final TextEditingController _cashController;
  final _cardController = TextEditingController();
  final _creditController = TextEditingController();

  final _cashFocus = FocusNode();
  final _confirmFocus = FocusNode();

  _PayTab _tab = _PayTab.cash;
  bool _isSubmitting = false;
  String? _errorText;

  int get _total => widget.cart.totalAmount;

  @override
  void initState() {
    super.initState();
    _saleId = const Uuid().v4();
    _cashController = TextEditingController(text: Money.formatInput(_total));
    WidgetsBinding.instance.addPostFrameCallback((_) => _selectAllCash());
  }

  @override
  void dispose() {
    _cashController.dispose();
    _cardController.dispose();
    _creditController.dispose();
    _cashFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  void _selectAllCash() {
    if (!mounted || _tab != _PayTab.cash) return;
    _cashFocus.requestFocus();
    _cashController.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _cashController.text.length,
    );
  }

  List<PaymentAllocation> _buildPayments() {
    switch (_tab) {
      case _PayTab.cash:
        final cash = Money.parseToCents(_cashController.text) ?? 0;
        return [PaymentAllocation(method: 'cash', amount: cash)];
      case _PayTab.card:
        return [PaymentAllocation(method: 'card', amount: _total)];
      case _PayTab.credit:
        return [PaymentAllocation(method: 'credit', amount: _total)];
      case _PayTab.split:
        return [
          PaymentAllocation(
            method: 'cash',
            amount: Money.parseToCents(_cashController.text) ?? 0,
          ),
          PaymentAllocation(
            method: 'card',
            amount: Money.parseToCents(_cardController.text) ?? 0,
          ),
          PaymentAllocation(
            method: 'credit',
            amount: Money.parseToCents(_creditController.text) ?? 0,
          ),
        ];
    }
  }

  int get _tenderedSum => _buildPayments().fold<int>(0, (s, p) => s + p.amount);

  int get _changeAmount => _tenderedSum > _total ? _tenderedSum - _total : 0;

  void _addQuickCash(int deltaCents) {
    final current = Money.parseToCents(_cashController.text) ?? 0;
    final next = current + deltaCents;
    setState(() {
      _cashController.text = Money.formatInput(next);
      _errorText = null;
    });
  }

  void _setTab(_PayTab next) {
    if (_isSubmitting || _tab == next) return;
    setState(() {
      _tab = next;
      _errorText = null;
      if (next == _PayTab.cash) {
        _cashController.text = Money.formatInput(_total);
      } else if (next == _PayTab.split) {
        _cashController.text = Money.formatInput(_total);
        _cardController.text = '0.00';
        _creditController.text = '0.00';
      }
    });
    if (next == _PayTab.cash) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _selectAllCash());
    } else if (next == _PayTab.card || next == _PayTab.credit) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _confirmFocus.requestFocus();
      });
    }
  }

  Future<void> _confirm() async {
    if (_isSubmitting) return;
    final l10n = AppLocalizations.of(context);
    final payments = _buildPayments();
    final creditSum = payments
        .where((p) => p.method == 'credit')
        .fold<int>(0, (s, p) => s + p.amount);

    if (creditSum > 0 && widget.cart.attachedCustomer == null) {
      setState(() => _errorText = l10n.creditRequiresCustomerError);
      return;
    }

    if (creditSum > 0 && widget.cart.attachedCustomer != null) {
      final c = widget.cart.attachedCustomer!;
      if (c.creditLimit > 0 && c.balance + creditSum > c.creditLimit) {
        setState(() => _errorText = l10n.creditLimitExceededError);
        return;
      }
    }

    if (_total > 0 && _tenderedSum < _total) {
      setState(() => _errorText = l10n.insufficientPaymentError);
      return;
    }

    // Lock Pay button immediately after first tap.
    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    try {
      final receipt = await ref
          .read(salesRepositoryProvider)
          .completeSale(
            saleId: _saleId,
            cart: widget.cart,
            payments: payments,
            userId: ref.read(sessionProvider).id,
          );
      ref.read(lastReceiptProvider.notifier).setLast(receipt);

      final printRes = await ref
          .read(receiptPrinterProvider)
          .printSaleReceipt(receipt, ref.read(printerSettingsProvider));

      if (!mounted) return;
      Navigator.of(
        context,
      ).pop(PayDialogResult(receipt: receipt, printResult: printRes));
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorText = error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return AlertDialog(
      title: Row(
        children: [
          Expanded(child: Text(l10n.payTitle)),
          IconButton(
            onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(l10n.totalDueLabel, style: theme.textTheme.titleLarge),
                    Text(
                      Money.format(_total),
                      key: const Key('pay_total_due'),
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    key: const Key('pay_tab_cash'),
                    label: Text(l10n.cashMethod),
                    selected: _tab == _PayTab.cash,
                    onSelected: (_) => _setTab(_PayTab.cash),
                  ),
                  ChoiceChip(
                    key: const Key('pay_tab_card'),
                    label: Text(l10n.cardMethod),
                    selected: _tab == _PayTab.card,
                    onSelected: (_) => _setTab(_PayTab.card),
                  ),
                  ChoiceChip(
                    key: const Key('pay_tab_credit'),
                    label: Text(l10n.creditMethod),
                    selected: _tab == _PayTab.credit,
                    onSelected: (_) => _setTab(_PayTab.credit),
                  ),
                  ChoiceChip(
                    key: const Key('pay_tab_split'),
                    label: Text(l10n.splitMethod),
                    selected: _tab == _PayTab.split,
                    onSelected: (_) => _setTab(_PayTab.split),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (_tab == _PayTab.cash) ...[
                TextField(
                  key: const Key('pay_cash_field'),
                  controller: _cashController,
                  focusNode: _cashFocus,
                  autofocus: true,
                  enabled: !_isSubmitting,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  ],
                  onChanged: (_) => setState(() => _errorText = null),
                  onSubmitted: (_) => _confirm(),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.amountReceivedLabel,
                    prefixText: '${Money.defaultSymbol} ',
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: _isSubmitting
                          ? null
                          : () => setState(() {
                              _cashController.text = Money.formatInput(_total);
                              _errorText = null;
                            }),
                      child: Text(Money.format(_total)),
                    ),
                    for (final add in [500, 1000, 2000, 5000])
                      OutlinedButton(
                        onPressed: _isSubmitting
                            ? null
                            : () => _addQuickCash(add),
                        child: Text('+${Money.format(add)}'),
                      ),
                  ],
                ),
              ],
              if (_tab == _PayTab.split) ...[
                TextField(
                  key: const Key('split_cash_field'),
                  controller: _cashController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => setState(() => _errorText = null),
                  decoration: InputDecoration(labelText: l10n.cashPaidLabel),
                ),
                const SizedBox(height: 10),
                TextField(
                  key: const Key('split_card_field'),
                  controller: _cardController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => setState(() => _errorText = null),
                  decoration: InputDecoration(labelText: l10n.cardPaidLabel),
                ),
                const SizedBox(height: 10),
                TextField(
                  key: const Key('split_credit_field'),
                  controller: _creditController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => setState(() => _errorText = null),
                  decoration: InputDecoration(
                    labelText: l10n.creditAmountLabel,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(l10n.changeLabel, style: theme.textTheme.titleLarge),
                    Text(
                      Money.format(_changeAmount),
                      key: const Key('pay_change_amount'),
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: theme.colorScheme.secondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (_errorText != null) ...[
                const SizedBox(height: 10),
                Text(
                  _errorText!,
                  style: TextStyle(
                    color: theme.colorScheme.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancelButton),
        ),
        SizedBox(
          width: 210,
          height: 56,
          child: FilledButton.icon(
            key: const Key('pay_confirm_btn'),
            focusNode: _confirmFocus,
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.secondary,
            ),
            onPressed: _isSubmitting ? null : _confirm,
            icon: _isSubmitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.print),
            label: Text(
              _isSubmitting ? l10n.savingLabel : l10n.confirmPayButton,
            ),
          ),
        ),
      ],
    );
  }
}
