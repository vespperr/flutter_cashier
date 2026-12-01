import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../domain/product_models.dart';
import '../products_providers.dart';

/// Dialog for creating, renaming, and soft-deleting unique categories.
class CategoriesDialog extends ConsumerStatefulWidget {
  const CategoriesDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (_) => const CategoriesDialog(),
    );
  }

  @override
  ConsumerState<CategoriesDialog> createState() => _CategoriesDialogState();
}

class _CategoriesDialogState extends ConsumerState<CategoriesDialog> {
  final TextEditingController _addController = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _addController.dispose();
    super.dispose();
  }

  Future<void> _addCategory() async {
    final l10n = AppLocalizations.of(context);
    final raw = _addController.text.trim();
    if (raw.isEmpty) return;

    final result = await ref
        .read(productRepositoryProvider)
        .createCategory(raw);
    if (!mounted) return;
    switch (result) {
      case CategorySaved():
        _addController.clear();
        setState(() => _errorText = null);
      case DuplicateCategoryName():
        setState(() => _errorText = l10n.categoryExistsError);
    }
  }

  Future<void> _renameCategory(Category category) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController(text: category.name);
    String? error;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocalState) => AlertDialog(
          title: Text(l10n.renameCategoryTitle),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(
              labelText: l10n.newCategoryHint,
              errorText: error,
            ),
            onSubmitted: (_) async {
              final raw = controller.text.trim();
              if (raw.isEmpty) return;
              final res = await ref
                  .read(productRepositoryProvider)
                  .renameCategory(category.id, raw);
              if (!ctx.mounted) return;
              if (res is DuplicateCategoryName) {
                setLocalState(() => error = l10n.categoryExistsError);
              } else {
                Navigator.of(ctx).pop();
              }
            },
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.cancelButton),
            ),
            FilledButton(
              onPressed: () async {
                final raw = controller.text.trim();
                if (raw.isEmpty) return;
                final res = await ref
                    .read(productRepositoryProvider)
                    .renameCategory(category.id, raw);
                if (!ctx.mounted) return;
                if (res is DuplicateCategoryName) {
                  setLocalState(() => error = l10n.categoryExistsError);
                } else {
                  Navigator.of(ctx).pop();
                }
              },
              child: Text(l10n.saveButton),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final categoriesAsync = ref.watch(categoriesProvider);

    return AlertDialog(
      title: Row(
        children: [
          Expanded(child: Text(l10n.categoriesTitle)),
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('category_name_input'),
                    controller: _addController,
                    decoration: InputDecoration(
                      labelText: l10n.newCategoryHint,
                      errorText: _errorText,
                    ),
                    onChanged: (_) {
                      if (_errorText != null) setState(() => _errorText = null);
                    },
                    onSubmitted: (_) => _addCategory(),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  height: 54,
                  child: FilledButton(
                    key: const Key('category_add_btn'),
                    onPressed: _addCategory,
                    child: Text(l10n.addCategoryButton),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 280),
              child: categoriesAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Text(l10n.errorLoadingData(err.toString())),
                data: (categories) {
                  if (categories.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(l10n.noCategoriesYet),
                    );
                  }
                  return ListView.separated(
                    shrinkWrap: true,
                    itemCount: categories.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final cat = categories[index];
                      return ListTile(
                        title: Text(cat.name),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: () => _renameCategory(cat),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                            IconButton(
                              onPressed: () => ref
                                  .read(productRepositoryProvider)
                                  .softDeleteCategory(cat.id),
                              icon: Icon(
                                Icons.delete_outline,
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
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
