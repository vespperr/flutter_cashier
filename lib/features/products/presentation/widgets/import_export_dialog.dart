import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../auth/presentation/session_provider.dart';
import '../../domain/product_models.dart';
import '../products_providers.dart';

class ImportExportDialog extends ConsumerStatefulWidget {
  const ImportExportDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (_) => const ImportExportDialog(),
    );
  }

  @override
  ConsumerState<ImportExportDialog> createState() => _ImportExportDialogState();
}

class _ImportExportDialogState extends ConsumerState<ImportExportDialog> {
  bool _isBusy = false;
  String? _statusMessage;
  ProductImportReport? _report;

  Future<void> _export({required bool excel}) async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _isBusy = true;
      _statusMessage = null;
    });

    try {
      final items = await ref
          .read(productRepositoryProvider)
          .getAllActiveProductsForExport();
      final service = ref.read(productImportExportServiceProvider);
      final bytes = excel
          ? service.exportExcelBytes(items)
          : service.exportCsvBytes(items);
      final ext = excel ? 'xlsx' : 'csv';
      final mime = excel
          ? 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
          : 'text/csv';

      final savedUri = await FilePicker.saveFile(
        dialogTitle: l10n.importExportTitle,
        fileName: 'products.$ext',
        mimeType: mime,
        bytes: bytes,
      );

      if (mounted && savedUri != null) {
        final displayPath = savedUri.scheme == 'file'
            ? savedUri.toFilePath()
            : savedUri.toString();
        setState(
          () => _statusMessage = l10n.exportedSuccessMessage(displayPath),
        );
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _statusMessage = l10n.errorLoadingData(error.toString()),
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _import() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _isBusy = true;
      _statusMessage = null;
    });

    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['csv', 'xlsx', 'xls'],
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      final report = await ref
          .read(productImportExportServiceProvider)
          .importFromBytes(
            bytes: bytes,
            fileName: file.name,
            userId: ref.read(sessionProvider).id,
          );
      if (mounted) {
        setState(() => _report = report);
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _statusMessage = l10n.errorLoadingData(error.toString()),
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AlertDialog(
      title: Text(l10n.importExportTitle),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                onPressed: _isBusy ? null : () => _export(excel: false),
                icon: const Icon(Icons.download),
                label: Text(l10n.exportCsvButton),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: _isBusy ? null : () => _export(excel: true),
                icon: const Icon(Icons.table_view),
                label: Text(l10n.exportExcelButton),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _isBusy ? null : _import,
                icon: const Icon(Icons.upload_file),
                label: Text(l10n.importFileButton),
              ),
              if (_isBusy) ...[
                const SizedBox(height: 16),
                const Center(child: CircularProgressIndicator()),
              ],
              if (_statusMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  _statusMessage!,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
              if (_report != null) ...[
                const Divider(height: 24),
                Text(
                  l10n.importReportTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(l10n.importedCountLabel(_report!.importedCount)),
                Text(
                  l10n.skippedDuplicatesLabel(_report!.skippedDuplicateCount),
                ),
                Text(l10n.skippedInvalidLabel(_report!.skippedInvalidCount)),
                if (_report!.skippedReasons.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 160),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: _report!.skippedReasons.length,
                      itemBuilder: (_, idx) => Text(
                        '• ${_report!.skippedReasons[idx]}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: _isBusy ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancelButton),
        ),
      ],
    );
  }
}
