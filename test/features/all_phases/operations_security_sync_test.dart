import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_cashier/core/backup/encrypted_backup_service.dart';
import 'package:flutter_cashier/core/database/app_database.dart';
import 'package:flutter_cashier/core/database/seed_data.dart';
import 'package:flutter_cashier/core/sync/sync_service.dart';
import 'package:flutter_cashier/features/auth/data/auth_repository.dart';
import 'package:flutter_cashier/features/customers/data/customers_repository.dart';
import 'package:flutter_cashier/features/more/data/settings_repository.dart';
import 'package:flutter_cashier/features/products/data/product_repository.dart';
import 'package:flutter_cashier/features/reports/data/reports_export_service.dart';
import 'package:flutter_cashier/features/reports/data/reports_repository.dart';
import 'package:flutter_cashier/features/reports/domain/report_models.dart';
import 'package:flutter_cashier/features/returns/data/returns_repository.dart';
import 'package:flutter_cashier/features/sell/data/sales_repository.dart';
import 'package:flutter_cashier/features/sell/domain/cart_models.dart';
import 'package:flutter_cashier/features/shifts/data/shifts_repository.dart';
import 'package:flutter_cashier/features/stock/data/stock_control_repository.dart';
import 'package:flutter_cashier/features/suppliers/data/suppliers_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

class _FakeSyncTransport implements SyncTransport {
  final Set<String> seenEntityIds = {};
  int pushCalls = 0;

  @override
  Future<Set<String>> pushBatch({
    required Uri baseUri,
    required String deviceId,
    required List<SyncOutboxEntry> batch,
  }) async {
    pushCalls++;
    for (final b in batch) {
      seenEntityIds.add(b.entityId);
    }
    return batch.map((e) => e.id).toSet();
  }

  @override
  Future<List<Map<String, dynamic>>> pullProducts({
    required Uri baseUri,
    DateTime? sinceUtc,
  }) async {
    return const [];
  }
}

void main() {
  test(
    'Phases 4-11 end-to-end: returns, customers, suppliers, stock, shifts, reports, security, backup, sync',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      await SeedData.ensureSeeded(db);
      addTearDown(db.close);

      final settingsRepo = SettingsRepository(db);
      final authRepo = AuthRepository(db);
      final productRepo = ProductRepository(db);
      final customersRepo = CustomersRepository(db);
      final suppliersRepo = SuppliersRepository(db);
      final shiftsRepo = ShiftsRepository(db);
      final salesRepo = SalesRepository(db);
      final returnsRepo = ReturnsRepository(db);
      final stockRepo = StockControlRepository(db);
      final reportsRepo = ReportsRepository(db);

      // Phase 10: PIN login & role permission checks.
      final cashier = await authRepo.authenticateByPin('0000');
      expect(cashier, isNotNull);
      expect(cashier!.isAdmin, isFalse);
      expect(
        await authRepo.verifyApproverPin(
          pin: '0000',
          requiredPermission: 'returns.approve',
        ),
        isNull,
      );
      final admin = await authRepo.verifyApproverPin(
        pin: '1234',
        requiredPermission: 'returns.approve',
      );
      expect(admin, isNotNull);
      expect(admin!.isAdmin, isTrue);

      // Phase 5: Customer unique phone + credit book.
      final custRes = await customersRepo.saveCustomer(
        name: 'Nadia',
        phone: '07508887766',
        creditLimit: 10000,
      );
      expect(custRes, isA<CustomerSaved>());
      final customer = (custRes as CustomerSaved).customer;

      final dupCust = await customersRepo.saveCustomer(
        name: 'Duplicate',
        phone: '07508887766',
      );
      expect(dupCust, isA<DuplicateCustomerPhone>());

      // Phase 6: Supplier unique name/phone + purchase updates buyPrice & stock.
      final supRes = await suppliersRepo.saveSupplier(
        name: 'Fresh Wholesale',
        phone: '07509990000',
      );
      expect(supRes, isA<SupplierSaved>());
      final supplier = (supRes as SupplierSaved).supplier;

      final dupSup = await suppliersRepo.saveSupplier(
        name: 'fresh  wholesale',
        phone: '07501119999',
      );
      expect(dupSup, isA<DuplicateSupplier>());

      final cola = (await productRepo.findByBarcode('5449000000996'))!;
      final stockBeforePurchase = cola.stockMilli;

      await suppliersRepo.createPurchase(
        supplierId: supplier.id,
        lines: [
          PurchaseLineInput(
            product: cola.product,
            quantityMilli: 10000,
            unitCost: 80,
          ),
        ],
        paidAmount: 200,
        userId: SeedData.adminUserId,
      );
      final afterPurchase = (await productRepo.getProductById(
        cola.product.id,
      ))!;
      expect(afterPurchase.stockMilli, stockBeforePurchase + 10000);
      expect(afterPurchase.product.buyPrice, 80);

      final supAfter = await (db.select(
        db.suppliers,
      )..where((t) => t.id.equals(supplier.id))).getSingle();
      expect(supAfter.balance, 600); // 800 total - 200 paid = 600 balance

      await suppliersRepo.recordSupplierPayment(
        supplierId: supplier.id,
        amount: 600,
        method: 'cash',
      );
      final supPaid = await (db.select(
        db.suppliers,
      )..where((t) => t.id.equals(supplier.id))).getSingle();
      expect(supPaid.balance, 0);

      // Phase 7: Stock count & waste movement.
      await stockRepo.applyStockCount(
        countedMilliByProductId: {
          cola.product.id: afterPurchase.stockMilli - 2000,
        },
        userId: SeedData.adminUserId,
      );
      final afterCount = (await productRepo.getProductById(cola.product.id))!;
      expect(afterCount.stockMilli, afterPurchase.stockMilli - 2000);

      // Phase 8: Open shift -> complete cash sale -> cash in/out -> close shift -> verify expected cash.
      final shift = await shiftsRepo.openShift(
        startingCash: 5000,
        userId: SeedData.adminUserId,
      );
      final cart = CartState(
        lines: [
          CartLine(
            product: afterCount.product,
            unit: afterCount.unit,
            availableStockMilli: afterCount.stockMilli,
            quantityMilli: 2000,
            unitSellPrice: 150,
            originalSellPrice: 150,
          ),
        ],
        attachedCustomer: customer,
      );
      final receipt = await salesRepo.completeSale(
        saleId: '22222222-2222-4222-8222-222222222222',
        cart: cart,
        payments: const [PaymentAllocation(method: 'cash', amount: 300)],
        userId: SeedData.adminUserId,
      );

      await shiftsRepo.recordCashMovement(
        shiftId: shift.id,
        amount: 1000,
        type: 'in',
        reason: 'Float',
      );
      await shiftsRepo.recordCashMovement(
        shiftId: shift.id,
        amount: 400,
        type: 'out',
        reason: 'Coffee',
      );

      // Phase 4: Partial cash return (1 of 2 Cola = 150 refund) restores stock!
      final lookup = await returnsRepo.findSaleByReceiptOrId(
        receipt.sale.receiptNumber,
      );
      expect(lookup, isNotNull);
      await returnsRepo.processReturn(
        originalSale: lookup!.sale,
        lines: [
          ReturnLineInput(
            saleItem: lookup.lines.first.saleItem,
            quantityMilli: 1000,
            refundAmount: 150,
          ),
        ],
        refundMethod: 'cash',
        reason: 'Damaged',
        userId: SeedData.adminUserId,
      );
      final afterReturn = (await productRepo.getProductById(cola.product.id))!;
      expect(afterReturn.stockMilli, afterCount.stockMilli - 1000);

      final closedShift = await shiftsRepo.closeShift(
        shiftId: shift.id,
        countedCash: 5750,
        userId: SeedData.adminUserId,
      );
      // expected = opening(5000) + cashSale(300) - cashRefund(150) + in(1000) - out(400) = 5750
      expect(closedShift.expectedCash, 5750);
      expect(closedShift.shift.difference, 0);

      // Phase 9: Reports & PDF/XLSX generation.
      final dash = await reportsRepo.loadDashboard(ReportRange.today);
      expect(dash.salesCount, 1);
      expect(dash.totalSales, 150); // 300 - 150 return
      const exporter = ReportsExportService();
      final pdfBytes = await exporter.buildPdfBytes(dash);
      final xlsxBytes = exporter.buildExcelBytes(dash);
      expect(pdfBytes.length, greaterThan(200));
      expect(xlsxBytes.length, greaterThan(200));

      // Phase 10: Encrypted backup encrypt/decrypt + wrong passphrase check.
      final plainPayload = Uint8List.fromList(
        'SQLite format 3\x00hello-pos'.codeUnits,
      );
      final encrypted = EncryptedBackupService.encryptBytes(
        plainPayload,
        'secret-1234',
      );
      final decrypted = EncryptedBackupService.decryptBytes(
        encrypted,
        'secret-1234',
      );
      expect(decrypted, plainPayload);
      expect(
        () => EncryptedBackupService.decryptBytes(encrypted, 'wrong-pass'),
        throwsFormatException,
      );

      final tmpDir = await Directory.systemTemp.createTemp('pos_bk_test_');
      addTearDown(() => tmpDir.delete(recursive: true));
      final bkPath = p.join(tmpDir.path, 'backup.mposbk');
      await const EncryptedBackupService().exportLiveDatabaseEncrypted(
        db: db,
        settings: settingsRepo,
        passphrase: 'pass-9999',
        customOutputPath: bkPath,
        tempDirectory: tmpDir,
      );
      expect(File(bkPath).existsSync(), isTrue);

      // Phase 11: Sync outbox push + backoff + owner snapshot.
      final fakeSync = _FakeSyncTransport();
      final syncSvc = SyncService(db, settingsRepo, transport: fakeSync);
      final syncRes = await syncSvc.syncNow(
        overrideServerUrl: 'https://pos.example.com',
      );
      expect(syncRes.errorMessage, isNull);
      expect(syncRes.pushedCount, greaterThan(0));
      expect(SyncService.computeBackoff(0).inSeconds, 2);
      expect(SyncService.computeBackoff(3).inSeconds, 16);
      final snap = await syncSvc.buildOwnerDashboardSnapshot();
      expect(snap['todaySalesCount'], 1);
    },
  );
}
