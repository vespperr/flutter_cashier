import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/utils/normalization.dart';
import '../domain/report_models.dart';

class ReportsRepository {
  ReportsRepository(this._db);

  final AppDatabase _db;

  Future<ReportsDashboard> loadDashboard(ReportRange range) async {
    final nowLocal = DateTime.now();
    final startLocal = switch (range) {
      ReportRange.today => DateTime(
        nowLocal.year,
        nowLocal.month,
        nowLocal.day,
      ),
      ReportRange.week => DateTime(
        nowLocal.year,
        nowLocal.month,
        nowLocal.day,
      ).subtract(const Duration(days: 6)),
      ReportRange.month => DateTime(
        nowLocal.year,
        nowLocal.month,
        nowLocal.day,
      ).subtract(const Duration(days: 29)),
    };
    final fromUtc = startLocal.toUtc();
    final toUtc = utcNow();
    final fromSec = fromUtc.millisecondsSinceEpoch;
    final toSec = toUtc.millisecondsSinceEpoch;

    final salesTotals = await _db
        .customSelect(
          'SELECT COUNT(*) AS cnt, COALESCE(SUM(total_amount), 0) AS total, '
          'COALESCE(SUM(discount_amount), 0) AS disc '
          'FROM sales WHERE deleted_at IS NULL AND created_at >= ? AND created_at <= ?',
          variables: [Variable<int>(fromSec), Variable<int>(toSec)],
        )
        .getSingle();

    final returnsTotal = await _db
        .customSelect(
          'SELECT COALESCE(SUM(total_refund), 0) AS refund '
          'FROM sale_returns WHERE deleted_at IS NULL AND created_at >= ? AND created_at <= ?',
          variables: [Variable<int>(fromSec), Variable<int>(toSec)],
        )
        .getSingle();

    final rawGross = salesTotals.read<int>('total');
    final salesCount = salesTotals.read<int>('cnt');
    final refunds = returnsTotal.read<int>('refund');
    final totalSales = rawGross - refunds;
    final avgBasket = salesCount == 0 ? 0 : totalSales ~/ salesCount;

    final profitRow = await _db
        .customSelect(
          'SELECT COALESCE(SUM(si.line_total - ((COALESCE(si.buy_price, 0) * si.quantity_milli + 500) / 1000)), 0) AS item_profit '
          'FROM sale_items si INNER JOIN sales s ON s.id = si.sale_id '
          'WHERE s.deleted_at IS NULL AND si.deleted_at IS NULL '
          'AND s.created_at >= ? AND s.created_at <= ?',
          variables: [Variable<int>(fromSec), Variable<int>(toSec)],
        )
        .getSingle();
    final estimatedProfit =
        profitRow.read<int>('item_profit') -
        salesTotals.read<int>('disc') -
        refunds;

    final payRows = await _db
        .customSelect(
          'SELECT sp.method AS method, COUNT(*) AS cnt, '
          'COALESCE(SUM(CASE WHEN sp.method = \'cash\' THEN sp.amount - s.change_amount ELSE sp.amount END), 0) AS total '
          'FROM sale_payments sp INNER JOIN sales s ON s.id = sp.sale_id '
          'WHERE s.deleted_at IS NULL AND sp.deleted_at IS NULL '
          'AND s.created_at >= ? AND s.created_at <= ? '
          'GROUP BY sp.method ORDER BY total DESC',
          variables: [Variable<int>(fromSec), Variable<int>(toSec)],
        )
        .get();

    final catRows = await _db
        .customSelect(
          'SELECT COALESCE(c.name, \'Uncategorized\') AS label, '
          'COALESCE(SUM(si.line_total), 0) AS total, COUNT(*) AS cnt '
          'FROM sale_items si '
          'INNER JOIN sales s ON s.id = si.sale_id '
          'INNER JOIN products p ON p.id = si.product_id '
          'LEFT JOIN categories c ON c.id = p.category_id '
          'WHERE s.deleted_at IS NULL AND si.deleted_at IS NULL '
          'AND s.created_at >= ? AND s.created_at <= ? '
          'GROUP BY c.id, label ORDER BY total DESC LIMIT 10',
          variables: [Variable<int>(fromSec), Variable<int>(toSec)],
        )
        .get();

    final cashierRows = await _db
        .customSelect(
          'SELECT COALESCE(u.name, \'System\') AS label, '
          'COALESCE(SUM(s.total_amount), 0) AS total, COUNT(*) AS cnt '
          'FROM sales s LEFT JOIN users u ON u.id = s.user_id '
          'WHERE s.deleted_at IS NULL AND s.created_at >= ? AND s.created_at <= ? '
          'GROUP BY s.user_id, label ORDER BY total DESC',
          variables: [Variable<int>(fromSec), Variable<int>(toSec)],
        )
        .get();

    final topRows = await _db
        .customSelect(
          'SELECT si.product_id, si.product_name, '
          'COALESCE(SUM(si.quantity_milli), 0) AS qty, '
          'COALESCE(SUM(si.line_total), 0) AS revenue, '
          'COALESCE(SUM(si.line_total - ((COALESCE(si.buy_price, 0) * si.quantity_milli + 500) / 1000)), 0) AS profit '
          'FROM sale_items si INNER JOIN sales s ON s.id = si.sale_id '
          'WHERE s.deleted_at IS NULL AND si.deleted_at IS NULL '
          'AND s.created_at >= ? AND s.created_at <= ? '
          'GROUP BY si.product_id, si.product_name ORDER BY revenue DESC LIMIT 10',
          variables: [Variable<int>(fromSec), Variable<int>(toSec)],
        )
        .get();

    final slowRows = await _db
        .customSelect(
          'SELECT p.id AS product_id, p.name AS product_name, '
          'COALESCE(SUM(CASE WHEN s.deleted_at IS NULL AND s.created_at >= ? AND s.created_at <= ? THEN si.quantity_milli ELSE 0 END), 0) AS qty, '
          'COALESCE(SUM(CASE WHEN s.deleted_at IS NULL AND s.created_at >= ? AND s.created_at <= ? THEN si.line_total ELSE 0 END), 0) AS revenue '
          'FROM products p '
          'LEFT JOIN sale_items si ON si.product_id = p.id AND si.deleted_at IS NULL '
          'LEFT JOIN sales s ON s.id = si.sale_id '
          'WHERE p.deleted_at IS NULL AND p.is_active = 1 '
          'GROUP BY p.id, p.name ORDER BY qty ASC, p.name ASC LIMIT 10',
          variables: [
            Variable<int>(fromSec),
            Variable<int>(toSec),
            Variable<int>(fromSec),
            Variable<int>(toSec),
          ],
        )
        .get();

    final stockValRow = await _db
        .customSelect(
          'SELECT '
          'COALESCE(SUM((CASE WHEN stock_milli > 0 THEN stock_milli ELSE 0 END) * COALESCE(buy_price, 0) / 1000), 0) AS cost_val, '
          'COALESCE(SUM((CASE WHEN stock_milli > 0 THEN stock_milli ELSE 0 END) * sell_price / 1000), 0) AS retail_val, '
          'COALESCE(SUM(CASE WHEN stock_milli <= min_stock_milli THEN 1 ELSE 0 END), 0) AS low_cnt '
          'FROM ('
          '  SELECT p.buy_price, p.sell_price, p.min_stock_milli, '
          '  COALESCE((SELECT SUM(sm.quantity_change_milli) FROM stock_movements sm WHERE sm.product_id = p.id AND sm.deleted_at IS NULL), 0) AS stock_milli '
          '  FROM products p WHERE p.deleted_at IS NULL AND p.is_active = 1'
          ')',
        )
        .getSingle();

    final expCutoff = toUtc
        .add(const Duration(days: 30))
        .millisecondsSinceEpoch;
    final expRow = await _db
        .customSelect(
          'SELECT COUNT(*) AS cnt FROM products '
          'WHERE deleted_at IS NULL AND is_active = 1 AND expiry_date IS NOT NULL AND expiry_date <= ?',
          variables: [Variable<int>(expCutoff)],
        )
        .getSingle();

    final custDebtRow = await _db
        .customSelect(
          'SELECT COALESCE(SUM(CASE WHEN balance > 0 THEN balance ELSE 0 END), 0) AS debt '
          'FROM customers WHERE deleted_at IS NULL',
        )
        .getSingle();

    final supDebtRow = await _db
        .customSelect(
          'SELECT COALESCE(SUM(CASE WHEN balance > 0 THEN balance ELSE 0 END), 0) AS debt '
          'FROM suppliers WHERE deleted_at IS NULL',
        )
        .getSingle();

    return ReportsDashboard(
      range: range,
      fromUtc: fromUtc,
      toUtc: toUtc,
      totalSales: totalSales,
      estimatedProfit: estimatedProfit,
      salesCount: salesCount,
      avgBasket: avgBasket,
      stockValueCost: stockValRow.read<int>('cost_val'),
      stockValueRetail: stockValRow.read<int>('retail_val'),
      customerDebtTotal: custDebtRow.read<int>('debt'),
      supplierDebtTotal: supDebtRow.read<int>('debt'),
      lowStockCount: stockValRow.read<int>('low_cnt'),
      expiringCount: expRow.read<int>('cnt'),
      byPaymentMethod: payRows
          .map(
            (r) => NamedMetric(
              label: r.read<String>('method'),
              amount: r.read<int>('total'),
              count: r.read<int>('cnt'),
            ),
          )
          .toList(growable: false),
      byCategory: catRows
          .map(
            (r) => NamedMetric(
              label: r.read<String>('label'),
              amount: r.read<int>('total'),
              count: r.read<int>('cnt'),
            ),
          )
          .toList(growable: false),
      byCashier: cashierRows
          .map(
            (r) => NamedMetric(
              label: r.read<String>('label'),
              amount: r.read<int>('total'),
              count: r.read<int>('cnt'),
            ),
          )
          .toList(growable: false),
      topProducts: topRows
          .map(
            (r) => ProductReportRow(
              productId: r.read<String>('product_id'),
              productName: r.read<String>('product_name'),
              quantityMilli: r.read<int>('qty'),
              revenue: r.read<int>('revenue'),
              profit: r.read<int>('profit'),
            ),
          )
          .toList(growable: false),
      slowProducts: slowRows
          .map(
            (r) => ProductReportRow(
              productId: r.read<String>('product_id'),
              productName: r.read<String>('product_name'),
              quantityMilli: r.read<int>('qty'),
              revenue: r.read<int>('revenue'),
              profit: 0,
            ),
          )
          .toList(growable: false),
    );
  }
}

final reportsRepositoryProvider = Provider<ReportsRepository>((ref) {
  return ReportsRepository(ref.watch(appDatabaseProvider));
});

final reportsDashboardProvider =
    FutureProvider.family<ReportsDashboard, ReportRange>((ref, range) {
      return ref.watch(reportsRepositoryProvider).loadDashboard(range);
    });
