// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Market POS';

  @override
  String get navSell => 'SELL';

  @override
  String get navProducts => 'PRODUCTS';

  @override
  String get navReports => 'REPORTS';

  @override
  String get navMore => 'More';

  @override
  String get sellTitle => 'Sell';

  @override
  String get sellPhaseNotice =>
      'Phase 0 foundation ready. Sell screen & scan-to-add will be built in Phase 2.';

  @override
  String get productsTitle => 'Products';

  @override
  String get productsPhaseNotice =>
      'Phase 0 database & seed products ready. Full catalog management will be built in Phase 1.';

  @override
  String get reportsTitle => 'Reports';

  @override
  String get reportsPhaseNotice =>
      'Phase 0 foundation ready. Reports & dashboards will be built in Phase 9.';

  @override
  String get moreTitle => 'Admin & Settings';

  @override
  String get moreSubtitle =>
      'Visible to admin only. Advanced modules open in later phases.';

  @override
  String get adminOnlyNotice => 'Admin access required for More menu.';

  @override
  String get languageLabel => 'Language';

  @override
  String get languageEnglish => 'English (LTR)';

  @override
  String get languageKurdish => 'Sorani Kurdish (RTL)';

  @override
  String get themeLabel => 'Theme';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get activeRoleLabel => 'Active Role';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get roleCashier => 'Cashier';

  @override
  String get switchToAdmin => 'Switch to Admin';

  @override
  String get switchToCashier => 'Switch to Cashier';

  @override
  String get databaseOverviewTitle => 'Local Database Ready';

  @override
  String get productsCountLabel => 'Demo Products';

  @override
  String get categoriesCountLabel => 'Categories';

  @override
  String get customersCountLabel => 'Customers';

  @override
  String get suppliersCountLabel => 'Suppliers';

  @override
  String get stockMovementsCountLabel => 'Stock Movements';

  @override
  String get settingsCountLabel => 'Settings';

  @override
  String get shopNameLabel => 'Shop Name';

  @override
  String get layoutDirectionLabel => 'Direction';

  @override
  String get directionLtr => 'LTR';

  @override
  String get directionRtl => 'RTL';

  @override
  String get upcomingModulesTitle => 'Admin Modules (Upcoming Phases)';

  @override
  String get moduleCustomers => 'Customers & Credit (Phase 5)';

  @override
  String get moduleSuppliers => 'Suppliers & Purchases (Phase 6)';

  @override
  String get moduleStockControl => 'Stock Control (Phase 7)';

  @override
  String get moduleShifts => 'Shifts & Cash (Phase 8)';

  @override
  String get moduleUsers => 'Users & PIN Security (Phase 10)';

  @override
  String get moduleBackup => 'Backup & Restore (Phase 10)';

  @override
  String get moduleSync => 'Sync Service (Phase 11)';

  @override
  String errorLoadingData(String details) {
    return 'Could not load local data: $details';
  }

  @override
  String get retry => 'Retry';

  @override
  String get scanOrSearchProductsHint => 'Scan barcode or search name';

  @override
  String get addProduct => 'ADD PRODUCT';

  @override
  String get cameraScan => 'SCAN';

  @override
  String get filterAll => 'All';

  @override
  String get filterLowStock => 'Low stock';

  @override
  String get filterNoBarcode => 'No barcode';

  @override
  String get filterActive => 'Active';

  @override
  String get filterInactive => 'Inactive';

  @override
  String get allCategories => 'All categories';

  @override
  String get categoriesTitle => 'Categories';

  @override
  String get bulkPriceEditTitle => 'Bulk Price Edit';

  @override
  String get importExportTitle => 'Import / Export';

  @override
  String get duplicateCleanupTitle => 'Duplicate Cleanup';

  @override
  String get stockLabel => 'Stock';

  @override
  String get minStockLabel => 'Min stock';

  @override
  String get sellPriceLabel => 'Sell price';

  @override
  String get buyPriceLabel => 'Buy price (optional)';

  @override
  String get taxRateLabel => 'Tax % (optional)';

  @override
  String get categoryLabel => 'Category';

  @override
  String get noCategory => 'No category';

  @override
  String get unitLabel => 'Unit';

  @override
  String get batchLabel => 'Batch (optional)';

  @override
  String get expiryDateLabel => 'Expiry date (optional)';

  @override
  String get pickDateButton => 'Pick date';

  @override
  String get imagePathLabel => 'Image path (optional)';

  @override
  String get pickImageButton => 'Choose image';

  @override
  String get clearButton => 'Clear';

  @override
  String get activeLabel => 'Active';

  @override
  String get inactiveBadge => 'Inactive';

  @override
  String get lowStockBadge => 'Low stock';

  @override
  String get noBarcodeLabel => 'No barcode';

  @override
  String get barcodesSectionTitle => 'Barcodes & Pack Sizes';

  @override
  String get barcodeLabel => 'Barcode';

  @override
  String get packSizeLabel => 'Pack size';

  @override
  String get barcodeLabelHint => 'Label (e.g. Single, Box)';

  @override
  String get addBarcodeRow => 'Add barcode';

  @override
  String get noProductsFound => 'No matching products';

  @override
  String itemsCountLabel(int count) {
    return '$count items';
  }

  @override
  String get quickAddTitle => 'Quick Add';

  @override
  String get newProductTitle => 'New Product';

  @override
  String get editProductTitle => 'Edit Product';

  @override
  String get saveButton => 'SAVE';

  @override
  String get cancelButton => 'Cancel';

  @override
  String get deleteButton => 'Delete';

  @override
  String get confirmDeleteProductTitle => 'Delete product?';

  @override
  String confirmDeleteProductMessage(String name) {
    return 'Hide \"$name\" from active products while keeping sales and stock history?';
  }

  @override
  String get alreadyExistsMessage => 'Already exists';

  @override
  String get openExistingProductButton => 'Open existing product';

  @override
  String get lookingUpBarcode => 'Checking product name...';

  @override
  String get nameLabel => 'Name';

  @override
  String get nameRequiredError => 'Enter a product name';

  @override
  String get invalidSellPriceError => 'Enter a valid sell price';

  @override
  String get invalidBuyPriceError => 'Enter a valid buy price';

  @override
  String get invalidTaxError => 'Enter a valid tax % (0-100)';

  @override
  String get invalidQuantityError => 'Enter a valid quantity';

  @override
  String get invalidBarcodeError => 'Enter a valid barcode';

  @override
  String get productSavedMessage => 'Product saved';

  @override
  String get productDeletedMessage => 'Product removed';

  @override
  String get newCategoryHint => 'Category name';

  @override
  String get addCategoryButton => 'Add';

  @override
  String get categoryExistsError => 'Already exists';

  @override
  String get renameCategoryTitle => 'Rename category';

  @override
  String get noCategoriesYet => 'No categories yet';

  @override
  String get bulkScopeLabel => 'Apply to';

  @override
  String get bulkAllActive => 'All active products';

  @override
  String get bulkByCategory => 'Category';

  @override
  String bulkSelectedOnly(int count) {
    return 'Selected ($count)';
  }

  @override
  String get bulkModePercent => 'Percent (%)';

  @override
  String get bulkModeFixed => 'Fixed amount';

  @override
  String get bulkDirectionIncrease => 'Increase (+)';

  @override
  String get bulkDirectionDecrease => 'Decrease (-)';

  @override
  String get bulkValueLabel => 'Value';

  @override
  String get bulkUpdateBuyPriceLabel => 'Also update buy price';

  @override
  String bulkApplyButton(int count) {
    return 'APPLY ($count)';
  }

  @override
  String bulkUpdatedMessage(int count) {
    return 'Updated prices for $count products';
  }

  @override
  String get exportCsvButton => 'Export CSV';

  @override
  String get exportExcelButton => 'Export Excel (.xlsx)';

  @override
  String get importFileButton => 'Import CSV / Excel';

  @override
  String get importReportTitle => 'Import Report';

  @override
  String importedCountLabel(int count) {
    return 'Imported: $count';
  }

  @override
  String skippedDuplicatesLabel(int count) {
    return 'Skipped duplicates: $count';
  }

  @override
  String skippedInvalidLabel(int count) {
    return 'Skipped invalid rows: $count';
  }

  @override
  String exportedSuccessMessage(String path) {
    return 'Exported to $path';
  }

  @override
  String get noSimilarProductsFound => 'No similar duplicate products found.';

  @override
  String get keepThisProduct => 'Keep this & merge';

  @override
  String get mergeConfirmTitle => 'Merge duplicate products?';

  @override
  String mergeConfirmMessage(String source, String target) {
    return 'Move all barcodes, stock movements, and sales history from \"$source\" into \"$target\"?';
  }

  @override
  String mergedSuccessMessage(String source, String target) {
    return 'Merged \"$source\" into \"$target\"';
  }

  @override
  String get selectProductsTooltip => 'Select for bulk edit';

  @override
  String get cameraScannerTitle => 'Scan Barcode';

  @override
  String get sellScanHint => 'Scan barcode or search (F1)';

  @override
  String get readyToScanTitle => 'Ready to scan';

  @override
  String get readyToScanSubtitle =>
      'Scan a barcode, scale label, or search by name.';

  @override
  String get holdAction => 'HOLD (F2)';

  @override
  String recallAction(int count) {
    return 'RECALL ($count)';
  }

  @override
  String get discountAction => 'DISCOUNT (F4)';

  @override
  String get customerAction => 'CUSTOMER (F5)';

  @override
  String get payAction => 'PAY (F9)';

  @override
  String get voidCartAction => 'VOID';

  @override
  String get noteLabel => 'Note';

  @override
  String get subtotalLabel => 'Subtotal';

  @override
  String get discountLabel => 'Discount';

  @override
  String get taxLabel => 'Tax';

  @override
  String get totalLabel => 'TOTAL';

  @override
  String get reprintLastReceipt => 'Reprint last';

  @override
  String get zeroStockWarning => 'Zero/low stock';

  @override
  String get belowCostWarning => 'Below cost';

  @override
  String get priceOverrideTitle => 'Override Price';

  @override
  String get weightInputTitle => 'Enter Weight';

  @override
  String get weightKgLabel => 'Weight (kg)';

  @override
  String get lineDiscountTitle => 'Line Discount';

  @override
  String get saleDiscountTitle => 'Sale Discount';

  @override
  String get adminPinRequiredTitle => 'Admin PIN Required';

  @override
  String get enterAdminPinLabel => 'Enter Admin PIN';

  @override
  String get invalidPinError => 'Invalid PIN';

  @override
  String get discountExceedsRoleLimit =>
      'Exceeds cashier discount limit. Enter Admin PIN.';

  @override
  String get heldSalesTitle => 'Held Sales';

  @override
  String get resumeButton => 'Resume';

  @override
  String get discardButton => 'Discard';

  @override
  String get payTitle => 'Pay';

  @override
  String get totalDueLabel => 'Total Due';

  @override
  String get cashMethod => 'CASH';

  @override
  String get cardMethod => 'CARD';

  @override
  String get creditMethod => 'CREDIT';

  @override
  String get splitMethod => 'SPLIT';

  @override
  String get amountReceivedLabel => 'Amount received';

  @override
  String get cashPaidLabel => 'Cash paid';

  @override
  String get cardPaidLabel => 'Card paid';

  @override
  String get creditAmountLabel => 'Credit (on account)';

  @override
  String get changeLabel => 'Change';

  @override
  String get confirmPayButton => 'PAY & PRINT';

  @override
  String get savingLabel => 'Saving...';

  @override
  String get creditRequiresCustomerError =>
      'Attach a customer for credit sales';

  @override
  String get creditLimitExceededError => 'Credit limit exceeded';

  @override
  String get insufficientPaymentError => 'Payment does not cover total';

  @override
  String saleCompletedNotice(String receipt) {
    return 'Sale $receipt saved';
  }

  @override
  String salePrintFailedNotice(String receipt, String error) {
    return 'Sale $receipt saved, print failed: $error';
  }

  @override
  String get reprintButton => 'REPRINT';

  @override
  String get printerSettingsTitle => 'Printer & Receipt Settings';

  @override
  String get printerConnectionLabel => 'Printer connection';

  @override
  String get printerNone => 'Off (No printer)';

  @override
  String get printerNetwork => 'Network (TCP 9100)';

  @override
  String get printerDevicePath => 'Device / Share path';

  @override
  String get printerIpLabel => 'Printer IP';

  @override
  String get printerPortLabel => 'Port';

  @override
  String get printerPathLabel => 'Path (e.g. \\\\localhost\\POS80)';

  @override
  String get openDrawerOnCashLabel => 'Open cash drawer on cash sales';

  @override
  String get receiptFooterLabel => 'Receipt footer';

  @override
  String get receiptShowQrLabel => 'Print QR code on receipt';

  @override
  String get testPrintButton => 'TEST PRINT';

  @override
  String get openDrawerButton => 'OPEN DRAWER';

  @override
  String get printSuccessNotice => 'Sent to printer';

  @override
  String get returnsTitle => 'Returns';

  @override
  String get findReceiptHint => 'Enter or scan receipt #';

  @override
  String get findButton => 'Find';

  @override
  String get saleNotFoundError => 'Sale not found';

  @override
  String get refundCash => 'Refund Cash';

  @override
  String get refundCredit => 'Refund to Customer Credit';

  @override
  String get reasonLabel => 'Reason';

  @override
  String get processReturnButton => 'PROCESS RETURN';

  @override
  String get returnSavedMessage => 'Return processed & stock restored';

  @override
  String get customersTitle => 'Customers & Credit';

  @override
  String get addCustomerButton => 'ADD CUSTOMER';

  @override
  String get phoneLabel => 'Phone';

  @override
  String get creditLimitLabel => 'Credit limit';

  @override
  String get balanceLabel => 'Balance';

  @override
  String get owesFilter => 'With balance only';

  @override
  String get recordPaymentButton => 'PAY DEBT';

  @override
  String get statementButton => 'Statement';

  @override
  String get printStatementButton => 'Print statement';

  @override
  String get exportStatementButton => 'Export statement';

  @override
  String get customerSavedMessage => 'Customer saved';

  @override
  String get paymentRecordedMessage => 'Payment recorded';

  @override
  String get suppliersTitle => 'Suppliers & Purchases';

  @override
  String get addSupplierButton => 'ADD SUPPLIER';

  @override
  String get newPurchaseButton => 'NEW PURCHASE';

  @override
  String get reorderListButton => 'REORDER LIST';

  @override
  String get supplierLabel => 'Supplier';

  @override
  String get unitCostLabel => 'Unit cost';

  @override
  String get payNowLabel => 'Pay now';

  @override
  String get completePurchaseButton => 'SAVE PURCHASE';

  @override
  String get purchaseSavedMessage => 'Purchase saved & stock updated';

  @override
  String get stockControlTitle => 'Stock Control';

  @override
  String get stockAdjustmentTab => 'Adjust / Waste';

  @override
  String get stockCountTab => 'Stock Count';

  @override
  String get expiryReportTab => 'Expiry (7/30d)';

  @override
  String get wasteReason => 'Waste / Damage';

  @override
  String get adjustmentReason => 'Adjustment';

  @override
  String get countedQtyLabel => 'Counted';

  @override
  String get expectedQtyLabel => 'Expected';

  @override
  String get varianceLabel => 'Variance';

  @override
  String get applyStockCountButton => 'APPLY COUNT';

  @override
  String get stockUpdatedMessage => 'Stock movements recorded';

  @override
  String get expiring7Days => 'Expiring in 7 days';

  @override
  String get expiring30Days => 'Expiring in 30 days';

  @override
  String get shiftsTitle => 'Shifts & Cash';

  @override
  String get openShiftButton => 'OPEN SHIFT';

  @override
  String get closeShiftButton => 'CLOSE SHIFT';

  @override
  String get startingCashLabel => 'Starting cash';

  @override
  String get countedCashLabel => 'Counted cash';

  @override
  String get expectedCashLabel => 'Expected cash';

  @override
  String get differenceLabel => 'Difference';

  @override
  String get cashInButton => 'Cash In';

  @override
  String get cashOutButton => 'Cash Out';

  @override
  String get printZReportButton => 'Print Z-Report';

  @override
  String get shiftOpenStatus => 'Shift Open';

  @override
  String get shiftClosedStatus => 'No Open Shift';

  @override
  String get reportsToday => 'Today';

  @override
  String get reportsWeek => '7 Days';

  @override
  String get reportsMonth => '30 Days';

  @override
  String get totalSalesMetric => 'Total Sales';

  @override
  String get estimatedProfitMetric => 'Est. Profit';

  @override
  String get salesCountMetric => 'Sales Count';

  @override
  String get avgBasketMetric => 'Avg Basket';

  @override
  String get stockValueCostMetric => 'Stock (Cost)';

  @override
  String get stockValueRetailMetric => 'Stock (Retail)';

  @override
  String get customerDebtMetric => 'Customer Debt';

  @override
  String get supplierDebtMetric => 'Supplier Debt';

  @override
  String get topProductsTitle => 'Top Products';

  @override
  String get slowProductsTitle => 'Slow-Moving Products';

  @override
  String get paymentBreakdownTitle => 'By Payment Method';

  @override
  String get exportPdfButton => 'PDF';

  @override
  String get exportXlsxButton => 'Excel';

  @override
  String get pinLoginTitle => 'Cashier PIN Login';

  @override
  String get enterPinPrompt => 'Enter 4+ digit PIN';

  @override
  String get loginButton => 'UNLOCK';

  @override
  String get switchUserButton => 'Switch User';

  @override
  String get lockScreenButton => 'Lock POS';

  @override
  String get usersAndRolesTitle => 'Users & Roles';

  @override
  String get addUserButton => 'ADD USER';

  @override
  String get pinLabel => 'PIN';

  @override
  String get roleLabel => 'Role';

  @override
  String get permissionsLabel => 'Permissions';

  @override
  String get backupRestoreTitle => 'Backup & Restore';

  @override
  String get createBackupButton => 'CREATE ENCRYPTED BACKUP';

  @override
  String get restoreBackupButton => 'RESTORE ENCRYPTED BACKUP';

  @override
  String get backupPasswordLabel => 'Encryption passphrase';

  @override
  String get backupReminderBanner =>
      'No backup in the last 24 hours. Create a backup now.';

  @override
  String get backupCreatedNotice => 'Encrypted backup saved';

  @override
  String get backupRestoredNotice => 'Backup restored';

  @override
  String get syncTitle => 'Sync & Owner API';

  @override
  String get syncNowButton => 'SYNC NOW';

  @override
  String get syncServerUrlLabel => 'Sync server URL';

  @override
  String get syncStatusSynced => 'Synced';

  @override
  String syncStatusPending(int count) {
    return 'Pending ($count)';
  }

  @override
  String get syncStatusError => 'Sync Error';

  @override
  String get labelsTitle => 'Barcode & Shelf Labels';

  @override
  String get printShelfLabelButton => 'PRINT LABEL (80mm)';

  @override
  String get exportLabelsPdfButton => 'EXPORT LABELS PDF';

  @override
  String get userGuideTitle => 'Quick User Guide';

  @override
  String get userGuideBody =>
      '1. SELL (Home): Scan barcode or search name (F1). Press F2 to hold, F3 to recall, F4 for discount, F5 for customer, F9 to pay.\n2. QUICK ADD: Unknown barcodes open Quick Add automatically and add straight to cart.\n3. RETURNS & SHIFTS: Open Admin More menu for Returns, Credit Book, Purchases, Stock Count, Shifts, Backup, and Sync.';

  @override
  String get scaleSettingsTitle => 'Scale & Rounding Settings';

  @override
  String get scalePrefixLabel => 'Scale barcode prefix';

  @override
  String get scaleModePrice => 'Embedded price';

  @override
  String get scaleModeWeight => 'Embedded weight (g)';

  @override
  String get roundingRuleLabel => 'Rounding step (minor units, 0 = off)';

  @override
  String get returnPinLimitLabel => 'Return PIN threshold (cents)';

  @override
  String get cashierDiscountLimitLabel => 'Cashier max discount (%)';

  @override
  String get autoLockMinutesLabel => 'Auto-lock idle minutes (0 = off)';
}
