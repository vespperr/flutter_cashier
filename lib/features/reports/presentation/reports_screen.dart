import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/utils/money.dart';
import '../../auth/presentation/session_provider.dart';
import '../data/reports_export_service.dart';
import '../data/reports_repository.dart';
import '../domain/report_models.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  ReportRange _range = ReportRange.today;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(sessionProvider);
    final canViewFull =
        session.isAdmin || session.hasPermission('reports.view');
    final effectiveRange = canViewFull ? _range : ReportRange.today;
    final reportAsync = ref.watch(reportsDashboardProvider(effectiveRange));

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.reportsTitle),
        actions: [
          IconButton(
            tooltip: l10n.retry,
            onPressed: () =>
                ref.invalidate(reportsDashboardProvider(effectiveRange)),
            icon: const Icon(Icons.refresh),
          ),
          if (canViewFull) ...[
            TextButton.icon(
              onPressed: () async {
                final data = reportAsync.asData?.value;
                if (data == null) return;
                final saved = await const ReportsExportService().savePdf(data);
                if (!context.mounted || saved == null) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.exportedSuccessMessage(saved))),
                );
              },
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: Text(l10n.exportPdfButton),
            ),
            TextButton.icon(
              onPressed: () async {
                final data = reportAsync.asData?.value;
                if (data == null) return;
                final saved = await const ReportsExportService().saveExcel(
                  data,
                );
                if (!context.mounted || saved == null) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.exportedSuccessMessage(saved))),
                );
              },
              icon: const Icon(Icons.table_chart_outlined),
              label: Text(l10n.exportXlsxButton),
            ),
          ],
        ],
      ),
      body: reportAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (data) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (canViewFull) ...[
              SegmentedButton<ReportRange>(
                segments: [
                  ButtonSegment(
                    value: ReportRange.today,
                    label: Text(l10n.reportsToday),
                  ),
                  ButtonSegment(
                    value: ReportRange.week,
                    label: Text(l10n.reportsWeek),
                  ),
                  ButtonSegment(
                    value: ReportRange.month,
                    label: Text(l10n.reportsMonth),
                  ),
                ],
                selected: {_range},
                onSelectionChanged: (s) => setState(() => _range = s.first),
              ),
              const SizedBox(height: 14),
            ],
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _MetricCard(
                  label: l10n.totalSalesMetric,
                  value: Money.format(data.totalSales),
                ),
                if (canViewFull)
                  _MetricCard(
                    label: l10n.estimatedProfitMetric,
                    value: Money.format(data.estimatedProfit),
                  ),
                _MetricCard(
                  label: l10n.salesCountMetric,
                  value: '${data.salesCount}',
                ),
                _MetricCard(
                  label: l10n.avgBasketMetric,
                  value: Money.format(data.avgBasket),
                ),
                _MetricCard(
                  label: l10n.filterLowStock,
                  value: '${data.lowStockCount}',
                ),
                if (canViewFull) ...[
                  _MetricCard(
                    label: l10n.stockValueCostMetric,
                    value: Money.format(data.stockValueCost),
                  ),
                  _MetricCard(
                    label: l10n.stockValueRetailMetric,
                    value: Money.format(data.stockValueRetail),
                  ),
                  _MetricCard(
                    label: l10n.customerDebtMetric,
                    value: Money.format(data.customerDebtTotal),
                  ),
                  _MetricCard(
                    label: l10n.supplierDebtMetric,
                    value: Money.format(data.supplierDebtTotal),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 18),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.paymentBreakdownTitle,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    for (final m in data.byPaymentMethod)
                      ListTile(
                        dense: true,
                        title: Text(m.label.toUpperCase()),
                        subtitle: Text('${m.count}'),
                        trailing: Text(Money.format(m.amount)),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.topProductsTitle,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    for (final p in data.topProducts)
                      ListTile(
                        dense: true,
                        title: Text(p.productName),
                        subtitle: Text(
                          Money.formatQuantityMilli(p.quantityMilli),
                        ),
                        trailing: Text(Money.format(p.revenue)),
                      ),
                  ],
                ),
              ),
            ),
            if (canViewFull) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.slowProductsTitle,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      for (final p in data.slowProducts)
                        ListTile(
                          dense: true,
                          title: Text(p.productName),
                          trailing: Text(
                            Money.formatQuantityMilli(p.quantityMilli),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 170,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 6),
              Text(value, style: Theme.of(context).textTheme.titleLarge),
            ],
          ),
        ),
      ),
    );
  }
}
