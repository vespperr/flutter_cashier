import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/utils/money.dart';
import '../../../auth/presentation/session_provider.dart';
import '../../domain/product_models.dart';
import '../products_providers.dart';

/// Admin-only tool to find similar product names and merge duplicates while
/// preserving all barcodes, stock movements, and sales history.
class DuplicateCleanupDialog extends ConsumerStatefulWidget {
  const DuplicateCleanupDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (_) => const DuplicateCleanupDialog(),
    );
  }

  @override
  ConsumerState<DuplicateCleanupDialog> createState() =>
      _DuplicateCleanupDialogState();
}

class _DuplicateCleanupDialogState
    extends ConsumerState<DuplicateCleanupDialog> {
  late Future<List<DuplicateProductPair>> _pairsFuture;
  bool _isMerging = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _pairsFuture = ref.read(productRepositoryProvider).findSimilarProducts();
  }

  Future<void> _merge({
    required ProductListItem keep,
    required ProductListItem source,
  }) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.mergeConfirmTitle),
        content: Text(
          l10n.mergeConfirmMessage(source.product.name, keep.product.name),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancelButton),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.keepThisProduct),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    setState(() => _isMerging = true);
    try {
      await ref
          .read(productRepositoryProvider)
          .mergeProducts(
            sourceProductId: source.product.id,
            targetProductId: keep.product.id,
            userId: ref.read(sessionProvider).id,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              l10n.mergedSuccessMessage(source.product.name, keep.product.name),
            ),
          ),
        );
      setState(_reload);
    } finally {
      if (mounted) setState(() => _isMerging = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AlertDialog(
      title: Text(l10n.duplicateCleanupTitle),
      content: SizedBox(
        width: 540,
        child: FutureBuilder<List<DuplicateProductPair>>(
          future: _pairsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                height: 140,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snapshot.hasError) {
              return Text(l10n.errorLoadingData(snapshot.error.toString()));
            }
            final pairs = snapshot.data ?? const [];
            if (pairs.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Text(l10n.noSimilarProductsFound),
              );
            }

            return ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 380),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: pairs.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, idx) {
                  final pair = pairs[idx];
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Expanded(
                            child: _CandidateColumn(
                              item: pair.first,
                              onKeep: _isMerging
                                  ? null
                                  : () => _merge(
                                      keep: pair.first,
                                      source: pair.second,
                                    ),
                            ),
                          ),
                          const VerticalDivider(width: 24),
                          Expanded(
                            child: _CandidateColumn(
                              item: pair.second,
                              onKeep: _isMerging
                                  ? null
                                  : () => _merge(
                                      keep: pair.second,
                                      source: pair.first,
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancelButton),
        ),
      ],
    );
  }
}

class _CandidateColumn extends StatelessWidget {
  const _CandidateColumn({required this.item, required this.onKeep});

  final ProductListItem item;
  final VoidCallback? onKeep;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(item.product.name, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          '${Money.format(item.product.sellPrice)}  •  ${l10n.stockLabel}: ${Money.formatQuantityMilli(item.stockMilli)}',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 8),
        FilledButton(onPressed: onKeep, child: Text(l10n.keepThisProduct)),
      ],
    );
  }
}
