// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Central Kurdish (`ckb`).
class AppLocalizationsCkb extends AppLocalizations {
  AppLocalizationsCkb([String locale = 'ckb']) : super(locale);

  @override
  String get appTitle => 'کاشێری مارکێت';

  @override
  String get navSell => 'فرۆشتن';

  @override
  String get navProducts => 'کاڵاکان';

  @override
  String get navReports => 'ڕاپۆرتەکان';

  @override
  String get navMore => 'زیاتر';

  @override
  String get sellTitle => 'فرۆشتن';

  @override
  String get sellPhaseNotice =>
      'بنەمای قۆناغی ٠ ئامادەیە. شاشەی فرۆشتن و سکان لە قۆناغی ٢ دروست دەکرێت.';

  @override
  String get productsTitle => 'کاڵاکان';

  @override
  String get productsPhaseNotice =>
      'بنکەدراوەی قۆناغی ٠ و کاڵای نموونەیی ئامادەیە. بەڕێوەبردنی تەواوی کاڵاکان لە قۆناغی ١ دەکرێت.';

  @override
  String get reportsTitle => 'ڕاپۆرتەکان';

  @override
  String get reportsPhaseNotice =>
      'بنەمای قۆناغی ٠ ئامادەیە. ڕاپۆرتەکان لە قۆناغی ٩ دروست دەکرێن.';

  @override
  String get moreTitle => 'بەڕێوەبەر و ڕێکخستنەکان';

  @override
  String get moreSubtitle =>
      'تەنها بۆ بەڕێوەبەر دیارە. بەشە پێشکەوتووەکان لە قۆناغەکانی داهاتوودا دەکرێنەوە.';

  @override
  String get adminOnlyNotice =>
      'پێویستە بەڕێوەبەر بیت بۆ کردنەوەی لیستی زیاتر.';

  @override
  String get languageLabel => 'زمان';

  @override
  String get languageEnglish => 'ئینگلیزی (LTR)';

  @override
  String get languageKurdish => 'کوردی ناوەندی (RTL)';

  @override
  String get themeLabel => 'ڕووکار';

  @override
  String get themeLight => 'ڕووناک';

  @override
  String get themeDark => 'تاریک';

  @override
  String get activeRoleLabel => 'ڕۆڵی چالاک';

  @override
  String get roleAdmin => 'بەڕێوەبەر';

  @override
  String get roleCashier => 'کاشێر';

  @override
  String get switchToAdmin => 'گۆڕین بۆ بەڕێوەبەر';

  @override
  String get switchToCashier => 'گۆڕین بۆ کاشێر';

  @override
  String get databaseOverviewTitle => 'بنکەدراوەی ناوخۆیی ئامادەیە';

  @override
  String get productsCountLabel => 'کاڵای نموونەیی';

  @override
  String get categoriesCountLabel => 'جۆرەکان';

  @override
  String get customersCountLabel => 'کڕیارەکان';

  @override
  String get suppliersCountLabel => 'دابینکەرەکان';

  @override
  String get stockMovementsCountLabel => 'جوڵەی کۆگا';

  @override
  String get settingsCountLabel => 'ڕێکخستنەکان';

  @override
  String get shopNameLabel => 'ناوی فرۆشگا';

  @override
  String get layoutDirectionLabel => 'ئاراستە';

  @override
  String get directionLtr => 'چەپ بۆ ڕاست (LTR)';

  @override
  String get directionRtl => 'ڕاست بۆ چەپ (RTL)';

  @override
  String get upcomingModulesTitle => 'بەشەکانی بەڕێوەبەر (قۆناغەکانی داهاتوو)';

  @override
  String get moduleCustomers => 'کڕیارەکان و قەرز (قۆناغی ٥)';

  @override
  String get moduleSuppliers => 'دابینکەر و کڕین (قۆناغی ٦)';

  @override
  String get moduleStockControl => 'کۆنترۆڵی کۆگا (قۆناغی ٧)';

  @override
  String get moduleShifts => 'شەفت و سندووق (قۆناغی ٨)';

  @override
  String get moduleUsers => 'بەکارهێنەران و کۆدی PIN (قۆناغی ١٠)';

  @override
  String get moduleBackup => 'پاڵپشت و گەڕاندنەوە (قۆناغی ١٠)';

  @override
  String get moduleSync => 'هاوکاتکردن (قۆناغی ١١)';

  @override
  String errorLoadingData(String details) {
    return 'نەتوانرا زانیاری بخوێنرێتەوە: $details';
  }

  @override
  String get retry => 'دووبارە هەوڵبدەرەوە';

  @override
  String get scanOrSearchProductsHint => 'بارکۆد سکان بکە یان ناو بگەڕێ';

  @override
  String get addProduct => 'زیادکردنی کاڵا';

  @override
  String get cameraScan => 'سکان';

  @override
  String get filterAll => 'هەموو';

  @override
  String get filterLowStock => 'کۆگای کەم';

  @override
  String get filterNoBarcode => 'بێ بارکۆد';

  @override
  String get filterActive => 'چالاک';

  @override
  String get filterInactive => 'ناچالاک';

  @override
  String get allCategories => 'هەموو جۆرەکان';

  @override
  String get categoriesTitle => 'جۆرەکان';

  @override
  String get bulkPriceEditTitle => 'گۆڕینی نرخ بەکۆمەڵ';

  @override
  String get importExportTitle => 'هاوردە و هەناردە';

  @override
  String get duplicateCleanupTitle => 'پاککردنەوەی دووبارەکان';

  @override
  String get stockLabel => 'کۆگا';

  @override
  String get minStockLabel => 'کەمترین بڕ';

  @override
  String get sellPriceLabel => 'نرخی فرۆشتن';

  @override
  String get buyPriceLabel => 'نرخی کڕین (بژاردەیی)';

  @override
  String get taxRateLabel => 'باج ٪ (بژاردەیی)';

  @override
  String get categoryLabel => 'جۆر';

  @override
  String get noCategory => 'بێ جۆر';

  @override
  String get unitLabel => 'یەکە';

  @override
  String get batchLabel => 'ژمارەی وەجبە (بژاردەیی)';

  @override
  String get expiryDateLabel => 'بەرواری بەسەرچوون (بژاردەیی)';

  @override
  String get pickDateButton => 'هەڵبژاردنی بەروار';

  @override
  String get imagePathLabel => 'ڕێچکەی وێنە (بژاردەیی)';

  @override
  String get pickImageButton => 'هەڵبژاردنی وێنە';

  @override
  String get clearButton => 'پاککردنەوە';

  @override
  String get activeLabel => 'چالاک';

  @override
  String get inactiveBadge => 'ناچالاک';

  @override
  String get lowStockBadge => 'کۆگای کەم';

  @override
  String get noBarcodeLabel => 'بێ بارکۆد';

  @override
  String get barcodesSectionTitle => 'بارکۆد و قەبارەی پاکەت';

  @override
  String get barcodeLabel => 'بارکۆد';

  @override
  String get packSizeLabel => 'ژمارە لە پاکەتدا';

  @override
  String get barcodeLabelHint => 'ناونیشان (بۆ نموونە: تاک، کارتۆن)';

  @override
  String get addBarcodeRow => 'زیادکردنی بارکۆد';

  @override
  String get noProductsFound => 'هیچ کاڵایەک نەدۆزرایەوە';

  @override
  String itemsCountLabel(int count) {
    return '$count کاڵا';
  }

  @override
  String get quickAddTitle => 'زیادکردنی خێرا';

  @override
  String get newProductTitle => 'کاڵای نوێ';

  @override
  String get editProductTitle => 'دەستکاری کاڵا';

  @override
  String get saveButton => 'پاشەکەوتکردن';

  @override
  String get cancelButton => 'پاشگەزبوونەوە';

  @override
  String get deleteButton => 'سڕینەوە';

  @override
  String get confirmDeleteProductTitle => 'کاڵاکە بسڕدرێتەوە؟';

  @override
  String confirmDeleteProductMessage(String name) {
    return '\"$name\" لە کاڵا چالاکەکان لادەبرێت بەڵام مێژووی فرۆشتن دەمێنێتەوە.';
  }

  @override
  String get alreadyExistsMessage => 'پێشتر هەیە';

  @override
  String get openExistingProductButton => 'کردنەوەی کاڵای هەبوو';

  @override
  String get lookingUpBarcode => 'پشکنینی ناوی کاڵا...';

  @override
  String get nameLabel => 'ناو';

  @override
  String get nameRequiredError => 'ناوی کاڵا بنووسە';

  @override
  String get invalidSellPriceError => 'نرخی فرۆشتنی دروست بنووسە';

  @override
  String get invalidBuyPriceError => 'نرخی کڕینی دروست بنووسە';

  @override
  String get invalidTaxError => 'ڕێژەی باجی دروست بنووسە (0-100)';

  @override
  String get invalidQuantityError => 'بڕی دروست بنووسە';

  @override
  String get invalidBarcodeError => 'بارکۆدی دروست بنووسە';

  @override
  String get productSavedMessage => 'کاڵا پاشەکەوت کرا';

  @override
  String get productDeletedMessage => 'کاڵا لابرا';

  @override
  String get newCategoryHint => 'ناوی جۆر';

  @override
  String get addCategoryButton => 'زیادکردن';

  @override
  String get categoryExistsError => 'پێشتر هەیە';

  @override
  String get renameCategoryTitle => 'گۆڕینی ناوی جۆر';

  @override
  String get noCategoriesYet => 'هێشتا هیچ جۆرێک نییە';

  @override
  String get bulkScopeLabel => 'جێبەجێکردن بۆ';

  @override
  String get bulkAllActive => 'هەموو کاڵا چالاکەکان';

  @override
  String get bulkByCategory => 'جۆری دیاریکراو';

  @override
  String bulkSelectedOnly(int count) {
    return 'هەڵبژێردراوەکان ($count)';
  }

  @override
  String get bulkModePercent => 'ڕێژەی سەدی (٪)';

  @override
  String get bulkModeFixed => 'بڕی دیاریکراو';

  @override
  String get bulkDirectionIncrease => 'زیادکردن (+)';

  @override
  String get bulkDirectionDecrease => 'کەمکردنەوە (-)';

  @override
  String get bulkValueLabel => 'بڕ';

  @override
  String get bulkUpdateBuyPriceLabel => 'نرخی کڕینیش بگۆڕە';

  @override
  String bulkApplyButton(int count) {
    return 'جێبەجێکردن ($count)';
  }

  @override
  String bulkUpdatedMessage(int count) {
    return 'نرخی $count کاڵا نوێکرایەوە';
  }

  @override
  String get exportCsvButton => 'هەناردە بۆ CSV';

  @override
  String get exportExcelButton => 'هەناردە بۆ Excel (.xlsx)';

  @override
  String get importFileButton => 'هاوردە لە CSV / Excel';

  @override
  String get importReportTitle => 'ڕاپۆرتی هاوردەکردن';

  @override
  String importedCountLabel(int count) {
    return 'هاوردەکراو: $count';
  }

  @override
  String skippedDuplicatesLabel(int count) {
    return 'دووبارەی بازدراو: $count';
  }

  @override
  String skippedInvalidLabel(int count) {
    return 'هەڵەی بازدراو: $count';
  }

  @override
  String exportedSuccessMessage(String path) {
    return 'هەناردەکرا بۆ $path';
  }

  @override
  String get noSimilarProductsFound =>
      'هیچ کاڵایەکی دووبارەی هاوشێوە نەدۆزرایەوە.';

  @override
  String get keepThisProduct => 'ئەمە بهێڵەرەوە و تێکەڵی بکە';

  @override
  String get mergeConfirmTitle => 'تێکەڵکردنی کاڵا دووبارەکان؟';

  @override
  String mergeConfirmMessage(String source, String target) {
    return 'هەموو بارکۆد، جوڵەی کۆگا، و مێژووی فرۆشتنی \"$source\" بگوازرێتەوە بۆ \"$target\"؟';
  }

  @override
  String mergedSuccessMessage(String source, String target) {
    return '\"$source\" تێکەڵکرا لەگەڵ \"$target\"';
  }

  @override
  String get selectProductsTooltip => 'هەڵبژاردن بۆ گۆڕینی نرخ';

  @override
  String get cameraScannerTitle => 'سکانکردنی بارکۆد';

  @override
  String get sellScanHint => 'بارکۆد سکان بکە یان ناو بگەڕێ (F1)';

  @override
  String get readyToScanTitle => 'ئامادەیە بۆ سکان';

  @override
  String get readyToScanSubtitle =>
      'بارکۆد یان تەرازوو سکان بکە یان بە ناو بگەڕێ.';

  @override
  String get holdAction => 'هەڵگرتن (F2)';

  @override
  String recallAction(int count) {
    return 'گەڕاندنەوە ($count)';
  }

  @override
  String get discountAction => 'داشکاندن (F4)';

  @override
  String get customerAction => 'کڕیار (F5)';

  @override
  String get payAction => 'پارەدان (F9)';

  @override
  String get voidCartAction => 'پووچەڵکردنەوە';

  @override
  String get noteLabel => 'تێبینی';

  @override
  String get subtotalLabel => 'کۆی لاوەکی';

  @override
  String get discountLabel => 'داشکاندن';

  @override
  String get taxLabel => 'باج';

  @override
  String get totalLabel => 'کۆی گشتی';

  @override
  String get reprintLastReceipt => 'چاپکردنەوەی دوایین پسوڵە';

  @override
  String get zeroStockWarning => 'کۆگا سفر/کەمە';

  @override
  String get belowCostWarning => 'کەمتر لە نرخی کڕین';

  @override
  String get priceOverrideTitle => 'گۆڕینی نرخ';

  @override
  String get weightInputTitle => 'نووسینی کێش';

  @override
  String get weightKgLabel => 'کێش (کیلۆگرام)';

  @override
  String get lineDiscountTitle => 'داشکاندنی ڕیز';

  @override
  String get saleDiscountTitle => 'داشکاندنی پسوڵە';

  @override
  String get adminPinRequiredTitle => 'کۆدی PINـی بەڕێوەبەر پێویستە';

  @override
  String get enterAdminPinLabel => 'کۆدی PINـی بەڕێوەبەر بنووسە';

  @override
  String get invalidPinError => 'کۆدی PIN هەڵەیە';

  @override
  String get discountExceedsRoleLimit =>
      'لە سنووری کاشێر زیاترە. PINـی بەڕێوەبەر بنووسە.';

  @override
  String get heldSalesTitle => 'فرۆشتنە هەڵگیراوەکان';

  @override
  String get resumeButton => 'بەردەوامبوون';

  @override
  String get discardButton => 'لابردن';

  @override
  String get payTitle => 'پارەدان';

  @override
  String get totalDueLabel => 'بڕی داواکراو';

  @override
  String get cashMethod => 'کاش';

  @override
  String get cardMethod => 'کارت';

  @override
  String get creditMethod => 'قەرز';

  @override
  String get splitMethod => 'دابەشکراو';

  @override
  String get amountReceivedLabel => 'بڕی وەرگیراو';

  @override
  String get cashPaidLabel => 'دراوی کاش';

  @override
  String get cardPaidLabel => 'دراوی کارت';

  @override
  String get creditAmountLabel => 'قەرز لەسەر هەژمار';

  @override
  String get changeLabel => 'باقی';

  @override
  String get confirmPayButton => 'پارەدان و چاپ';

  @override
  String get savingLabel => 'پاشەکەوت دەکرێت...';

  @override
  String get creditRequiresCustomerError => 'بۆ قەرز کڕیار هەڵبژێرە';

  @override
  String get creditLimitExceededError => 'لە سنووری قەرزی کڕیار تێپەڕی';

  @override
  String get insufficientPaymentError => 'پارەی دراو بەشی کۆی گشتی ناکات';

  @override
  String saleCompletedNotice(String receipt) {
    return 'فرۆشتنی $receipt پاشەکەوت کرا';
  }

  @override
  String salePrintFailedNotice(String receipt, String error) {
    return 'فرۆشتنی $receipt پاشەکەوت کرا، چاپ سەرکەوتوو نەبوو: $error';
  }

  @override
  String get reprintButton => 'چاپکردنەوە';

  @override
  String get printerSettingsTitle => 'ڕێکخستنی چاپگەر و پسوڵە';

  @override
  String get printerConnectionLabel => 'جۆری پەیوەندی چاپگەر';

  @override
  String get printerNone => 'ناچالاک (بێ چاپگەر)';

  @override
  String get printerNetwork => 'تۆڕ (TCP 9100)';

  @override
  String get printerDevicePath => 'ڕێچکەی ئامێر';

  @override
  String get printerIpLabel => 'ناونیشانی IP';

  @override
  String get printerPortLabel => 'پۆرت';

  @override
  String get printerPathLabel => 'ڕێچکەی چاپگەر';

  @override
  String get openDrawerOnCashLabel => 'کردنەوەی سندووق لە فرۆشتنی کاشدا';

  @override
  String get receiptFooterLabel => 'خوارەوەی پسوڵە';

  @override
  String get receiptShowQrLabel => 'چاپکردنی QR لەسەر پسوڵە';

  @override
  String get testPrintButton => 'چاپی تاقیکردنەوە';

  @override
  String get openDrawerButton => 'کردنەوەی سندووق';

  @override
  String get printSuccessNotice => 'نێردرا بۆ چاپگەر';

  @override
  String get returnsTitle => 'گەڕانەوەکان';

  @override
  String get findReceiptHint => 'ژمارەی پسوڵە بنووسە یان سکان بکە';

  @override
  String get findButton => 'گەڕان';

  @override
  String get saleNotFoundError => 'پسوڵە نەدۆزرایەوە';

  @override
  String get refundCash => 'گەڕاندنەوەی کاش';

  @override
  String get refundCredit => 'گەڕاندنەوە بۆ قەرزی کڕیار';

  @override
  String get reasonLabel => 'هۆکار';

  @override
  String get processReturnButton => 'تەواوکردنی گەڕانەوە';

  @override
  String get returnSavedMessage => 'گەڕانەوە تۆمارکرا و کۆگا نوێکرایەوە';

  @override
  String get customersTitle => 'کڕیارەکان و قەرز';

  @override
  String get addCustomerButton => 'زیادکردنی کڕیار';

  @override
  String get phoneLabel => 'ژمارەی مۆبایل';

  @override
  String get creditLimitLabel => 'سنووری قەرز';

  @override
  String get balanceLabel => 'باڵانس';

  @override
  String get owesFilter => 'تەنها قەرزدارەکان';

  @override
  String get recordPaymentButton => 'دانەوەی قەرز';

  @override
  String get statementButton => 'کەشفی حیساب';

  @override
  String get printStatementButton => 'چاپی کەشف';

  @override
  String get exportStatementButton => 'هەناردەی کەشف';

  @override
  String get customerSavedMessage => 'کڕیار پاشەکەوت کرا';

  @override
  String get paymentRecordedMessage => 'پارەدان تۆمارکرا';

  @override
  String get suppliersTitle => 'دابینکەرەکان و کڕین';

  @override
  String get addSupplierButton => 'زیادکردنی دابینکەر';

  @override
  String get newPurchaseButton => 'کڕینی نوێ';

  @override
  String get reorderListButton => 'لیستی داواکردنەوە';

  @override
  String get supplierLabel => 'دابینکەر';

  @override
  String get unitCostLabel => 'تێچووی یەکە';

  @override
  String get payNowLabel => 'پارەدانی ئێستا';

  @override
  String get completePurchaseButton => 'پاشەکەوتکردنی کڕین';

  @override
  String get purchaseSavedMessage => 'کڕین تۆمارکرا و کۆگا زیادکرا';

  @override
  String get stockControlTitle => 'کۆنترۆڵی کۆگا';

  @override
  String get stockAdjustmentTab => 'دەستکاری / زیان';

  @override
  String get stockCountTab => 'ژماردنی کۆگا';

  @override
  String get expiryReportTab => 'بەسەرچوون (٧/٣٠ ڕۆژ)';

  @override
  String get wasteReason => 'تیاچوون / شکان';

  @override
  String get adjustmentReason => 'دەستکاری';

  @override
  String get countedQtyLabel => 'ژمێردراو';

  @override
  String get expectedQtyLabel => 'چاوەڕوانکراو';

  @override
  String get varianceLabel => 'جیاوازی';

  @override
  String get applyStockCountButton => 'جێبەجێکردنی ژماردن';

  @override
  String get stockUpdatedMessage => 'جوڵەی کۆگا تۆمارکرا';

  @override
  String get expiring7Days => 'لە ٧ ڕۆژدا بەسەردەچێت';

  @override
  String get expiring30Days => 'لە ٣٠ ڕۆژدا بەسەردەچێت';

  @override
  String get shiftsTitle => 'شەفت و سندووق';

  @override
  String get openShiftButton => 'کردنەوەی شەفت';

  @override
  String get closeShiftButton => 'داخستنی شەفت';

  @override
  String get startingCashLabel => 'کاشی سەرەتا';

  @override
  String get countedCashLabel => 'کاشی ژمێردراو';

  @override
  String get expectedCashLabel => 'کاشی چاوەڕوانکراو';

  @override
  String get differenceLabel => 'جیاوازی';

  @override
  String get cashInButton => 'هاتنەناوەوەی کاش';

  @override
  String get cashOutButton => 'دەرچوونی کاش';

  @override
  String get printZReportButton => 'چاپی ڕاپۆرتی Z';

  @override
  String get shiftOpenStatus => 'شەفت کراوەیە';

  @override
  String get shiftClosedStatus => 'هیچ شەفتێکی کراوە نییە';

  @override
  String get reportsToday => 'ئەمڕۆ';

  @override
  String get reportsWeek => '٧ ڕۆژ';

  @override
  String get reportsMonth => '٣٠ ڕۆژ';

  @override
  String get totalSalesMetric => 'کۆی فرۆشتن';

  @override
  String get estimatedProfitMetric => 'قازانجی خەمڵێنراو';

  @override
  String get salesCountMetric => 'ژمارەی پسوڵە';

  @override
  String get avgBasketMetric => 'تێکڕای سەبەتە';

  @override
  String get stockValueCostMetric => 'بەهای کۆگا (کڕین)';

  @override
  String get stockValueRetailMetric => 'بەهای کۆگا (فرۆشتن)';

  @override
  String get customerDebtMetric => 'قەرزی کڕیاران';

  @override
  String get supplierDebtMetric => 'قەرزی دابینکەران';

  @override
  String get topProductsTitle => 'پڕفرۆشترین کاڵاکان';

  @override
  String get slowProductsTitle => 'کاڵا کەمفرۆشەکان';

  @override
  String get paymentBreakdownTitle => 'بەپێی جۆری پارەدان';

  @override
  String get exportPdfButton => 'PDF';

  @override
  String get exportXlsxButton => 'Excel';

  @override
  String get pinLoginTitle => 'چوونەژوورەوە بە PIN';

  @override
  String get enterPinPrompt => 'کۆدی PIN بنووسە';

  @override
  String get loginButton => 'کردنەوە';

  @override
  String get switchUserButton => 'گۆڕینی بەکارهێنەر';

  @override
  String get lockScreenButton => 'قوفڵکردن';

  @override
  String get usersAndRolesTitle => 'بەکارهێنەران و ڕۆڵەکان';

  @override
  String get addUserButton => 'زیادکردنی بەکارهێنەر';

  @override
  String get pinLabel => 'کۆدی PIN';

  @override
  String get roleLabel => 'ڕۆڵ';

  @override
  String get permissionsLabel => 'دەسەڵاتەکان';

  @override
  String get backupRestoreTitle => 'پاڵپشت و گەڕاندنەوە';

  @override
  String get createBackupButton => 'دروستکردنی پاڵپشتی کۆدکراو';

  @override
  String get restoreBackupButton => 'گەڕاندنەوەی پاڵپشتی کۆدکراو';

  @override
  String get backupPasswordLabel => 'وشەی نهێنی کۆدکردن';

  @override
  String get backupReminderBanner => 'لە ٢٤ کاتژمێری ڕابردوودا پاڵپشت نەکراوە.';

  @override
  String get backupCreatedNotice => 'پاڵپشتی کۆدکراو پاشەکەوت کرا';

  @override
  String get backupRestoredNotice => 'پاڵپشت گەڕێندرایەوە';

  @override
  String get syncTitle => 'هاوکاتکردن و API';

  @override
  String get syncNowButton => 'هاوکاتکردنی ئێستا';

  @override
  String get syncServerUrlLabel => 'ناونیشانی سێرڤەر';

  @override
  String get syncStatusSynced => 'هاوکاتکراو';

  @override
  String syncStatusPending(int count) {
    return 'چاوەڕوان ($count)';
  }

  @override
  String get syncStatusError => 'هەڵەی هاوکاتکردن';

  @override
  String get labelsTitle => 'لەیبڵی بارکۆد و نرخ';

  @override
  String get printShelfLabelButton => 'چاپی لەیبڵ (80mm)';

  @override
  String get exportLabelsPdfButton => 'هەناردەی لەیبڵ بۆ PDF';

  @override
  String get userGuideTitle => 'ڕێنمایی خێرا';

  @override
  String get userGuideBody =>
      '١. فرۆشتن: بارکۆد سکان بکە یان ناو بگەڕێ (F1). F2 هەڵگرتن، F3 گەڕاندنەوە، F4 داشکاندن، F5 کڕیار، F9 پارەدان.\n٢. زیادکردنی خێرا: بارکۆدی نوێ خۆکارانە زیادکردنی خێرا دەکاتەوە و دەیخاتە سەبەتەوە.\n٣. بەڕێوەبەر: لە زیاترەوە گەڕانەوە، قەرز، کڕین، کۆگا، شەفت، پاڵپشت و هاوکاتکردن بەڕێوەببە.';

  @override
  String get scaleSettingsTitle => 'ڕێکخستنی تەرازوو و گردکردنەوە';

  @override
  String get scalePrefixLabel => 'پێشگری بارکۆدی تەرازوو';

  @override
  String get scaleModePrice => 'نرخ لە ناو کۆددا';

  @override
  String get scaleModeWeight => 'کێش لە ناو کۆددا (گرام)';

  @override
  String get roundingRuleLabel => 'هەنگاوی گردکردنەوە (0 = ناچالاک)';

  @override
  String get returnPinLimitLabel => 'سنووری PIN بۆ گەڕانەوە';

  @override
  String get cashierDiscountLimitLabel => 'زۆرترین داشکاندنی کاشێر (٪)';

  @override
  String get autoLockMinutesLabel => 'قوفڵی خۆکار (خولەک، 0 = ناچالاک)';
}
