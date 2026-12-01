import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ckb.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ckb'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Market POS'**
  String get appTitle;

  /// No description provided for @navSell.
  ///
  /// In en, this message translates to:
  /// **'SELL'**
  String get navSell;

  /// No description provided for @navProducts.
  ///
  /// In en, this message translates to:
  /// **'PRODUCTS'**
  String get navProducts;

  /// No description provided for @navReports.
  ///
  /// In en, this message translates to:
  /// **'REPORTS'**
  String get navReports;

  /// No description provided for @navMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get navMore;

  /// No description provided for @sellTitle.
  ///
  /// In en, this message translates to:
  /// **'Sell'**
  String get sellTitle;

  /// No description provided for @sellPhaseNotice.
  ///
  /// In en, this message translates to:
  /// **'Phase 0 foundation ready. Sell screen & scan-to-add will be built in Phase 2.'**
  String get sellPhaseNotice;

  /// No description provided for @productsTitle.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get productsTitle;

  /// No description provided for @productsPhaseNotice.
  ///
  /// In en, this message translates to:
  /// **'Phase 0 database & seed products ready. Full catalog management will be built in Phase 1.'**
  String get productsPhaseNotice;

  /// No description provided for @reportsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reportsTitle;

  /// No description provided for @reportsPhaseNotice.
  ///
  /// In en, this message translates to:
  /// **'Phase 0 foundation ready. Reports & dashboards will be built in Phase 9.'**
  String get reportsPhaseNotice;

  /// No description provided for @moreTitle.
  ///
  /// In en, this message translates to:
  /// **'Admin & Settings'**
  String get moreTitle;

  /// No description provided for @moreSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Visible to admin only. Advanced modules open in later phases.'**
  String get moreSubtitle;

  /// No description provided for @adminOnlyNotice.
  ///
  /// In en, this message translates to:
  /// **'Admin access required for More menu.'**
  String get adminOnlyNotice;

  /// No description provided for @languageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageLabel;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English (LTR)'**
  String get languageEnglish;

  /// No description provided for @languageKurdish.
  ///
  /// In en, this message translates to:
  /// **'Sorani Kurdish (RTL)'**
  String get languageKurdish;

  /// No description provided for @themeLabel.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get themeLabel;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @activeRoleLabel.
  ///
  /// In en, this message translates to:
  /// **'Active Role'**
  String get activeRoleLabel;

  /// No description provided for @roleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get roleAdmin;

  /// No description provided for @roleCashier.
  ///
  /// In en, this message translates to:
  /// **'Cashier'**
  String get roleCashier;

  /// No description provided for @switchToAdmin.
  ///
  /// In en, this message translates to:
  /// **'Switch to Admin'**
  String get switchToAdmin;

  /// No description provided for @switchToCashier.
  ///
  /// In en, this message translates to:
  /// **'Switch to Cashier'**
  String get switchToCashier;

  /// No description provided for @databaseOverviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Local Database Ready'**
  String get databaseOverviewTitle;

  /// No description provided for @productsCountLabel.
  ///
  /// In en, this message translates to:
  /// **'Demo Products'**
  String get productsCountLabel;

  /// No description provided for @categoriesCountLabel.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categoriesCountLabel;

  /// No description provided for @customersCountLabel.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get customersCountLabel;

  /// No description provided for @suppliersCountLabel.
  ///
  /// In en, this message translates to:
  /// **'Suppliers'**
  String get suppliersCountLabel;

  /// No description provided for @stockMovementsCountLabel.
  ///
  /// In en, this message translates to:
  /// **'Stock Movements'**
  String get stockMovementsCountLabel;

  /// No description provided for @settingsCountLabel.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsCountLabel;

  /// No description provided for @shopNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Shop Name'**
  String get shopNameLabel;

  /// No description provided for @layoutDirectionLabel.
  ///
  /// In en, this message translates to:
  /// **'Direction'**
  String get layoutDirectionLabel;

  /// No description provided for @directionLtr.
  ///
  /// In en, this message translates to:
  /// **'LTR'**
  String get directionLtr;

  /// No description provided for @directionRtl.
  ///
  /// In en, this message translates to:
  /// **'RTL'**
  String get directionRtl;

  /// No description provided for @upcomingModulesTitle.
  ///
  /// In en, this message translates to:
  /// **'Admin Modules (Upcoming Phases)'**
  String get upcomingModulesTitle;

  /// No description provided for @moduleCustomers.
  ///
  /// In en, this message translates to:
  /// **'Customers & Credit (Phase 5)'**
  String get moduleCustomers;

  /// No description provided for @moduleSuppliers.
  ///
  /// In en, this message translates to:
  /// **'Suppliers & Purchases (Phase 6)'**
  String get moduleSuppliers;

  /// No description provided for @moduleStockControl.
  ///
  /// In en, this message translates to:
  /// **'Stock Control (Phase 7)'**
  String get moduleStockControl;

  /// No description provided for @moduleShifts.
  ///
  /// In en, this message translates to:
  /// **'Shifts & Cash (Phase 8)'**
  String get moduleShifts;

  /// No description provided for @moduleUsers.
  ///
  /// In en, this message translates to:
  /// **'Users & PIN Security (Phase 10)'**
  String get moduleUsers;

  /// No description provided for @moduleBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup & Restore (Phase 10)'**
  String get moduleBackup;

  /// No description provided for @moduleSync.
  ///
  /// In en, this message translates to:
  /// **'Sync Service (Phase 11)'**
  String get moduleSync;

  /// No description provided for @errorLoadingData.
  ///
  /// In en, this message translates to:
  /// **'Could not load local data: {details}'**
  String errorLoadingData(String details);

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @scanOrSearchProductsHint.
  ///
  /// In en, this message translates to:
  /// **'Scan barcode or search name'**
  String get scanOrSearchProductsHint;

  /// No description provided for @addProduct.
  ///
  /// In en, this message translates to:
  /// **'ADD PRODUCT'**
  String get addProduct;

  /// No description provided for @cameraScan.
  ///
  /// In en, this message translates to:
  /// **'SCAN'**
  String get cameraScan;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterLowStock.
  ///
  /// In en, this message translates to:
  /// **'Low stock'**
  String get filterLowStock;

  /// No description provided for @filterNoBarcode.
  ///
  /// In en, this message translates to:
  /// **'No barcode'**
  String get filterNoBarcode;

  /// No description provided for @filterActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get filterActive;

  /// No description provided for @filterInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get filterInactive;

  /// No description provided for @allCategories.
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get allCategories;

  /// No description provided for @categoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categoriesTitle;

  /// No description provided for @bulkPriceEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Bulk Price Edit'**
  String get bulkPriceEditTitle;

  /// No description provided for @importExportTitle.
  ///
  /// In en, this message translates to:
  /// **'Import / Export'**
  String get importExportTitle;

  /// No description provided for @duplicateCleanupTitle.
  ///
  /// In en, this message translates to:
  /// **'Duplicate Cleanup'**
  String get duplicateCleanupTitle;

  /// No description provided for @stockLabel.
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get stockLabel;

  /// No description provided for @minStockLabel.
  ///
  /// In en, this message translates to:
  /// **'Min stock'**
  String get minStockLabel;

  /// No description provided for @sellPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Sell price'**
  String get sellPriceLabel;

  /// No description provided for @buyPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Buy price (optional)'**
  String get buyPriceLabel;

  /// No description provided for @taxRateLabel.
  ///
  /// In en, this message translates to:
  /// **'Tax % (optional)'**
  String get taxRateLabel;

  /// No description provided for @categoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get categoryLabel;

  /// No description provided for @noCategory.
  ///
  /// In en, this message translates to:
  /// **'No category'**
  String get noCategory;

  /// No description provided for @unitLabel.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get unitLabel;

  /// No description provided for @batchLabel.
  ///
  /// In en, this message translates to:
  /// **'Batch (optional)'**
  String get batchLabel;

  /// No description provided for @expiryDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Expiry date (optional)'**
  String get expiryDateLabel;

  /// No description provided for @pickDateButton.
  ///
  /// In en, this message translates to:
  /// **'Pick date'**
  String get pickDateButton;

  /// No description provided for @imagePathLabel.
  ///
  /// In en, this message translates to:
  /// **'Image path (optional)'**
  String get imagePathLabel;

  /// No description provided for @pickImageButton.
  ///
  /// In en, this message translates to:
  /// **'Choose image'**
  String get pickImageButton;

  /// No description provided for @clearButton.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearButton;

  /// No description provided for @activeLabel.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get activeLabel;

  /// No description provided for @inactiveBadge.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get inactiveBadge;

  /// No description provided for @lowStockBadge.
  ///
  /// In en, this message translates to:
  /// **'Low stock'**
  String get lowStockBadge;

  /// No description provided for @noBarcodeLabel.
  ///
  /// In en, this message translates to:
  /// **'No barcode'**
  String get noBarcodeLabel;

  /// No description provided for @barcodesSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Barcodes & Pack Sizes'**
  String get barcodesSectionTitle;

  /// No description provided for @barcodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Barcode'**
  String get barcodeLabel;

  /// No description provided for @packSizeLabel.
  ///
  /// In en, this message translates to:
  /// **'Pack size'**
  String get packSizeLabel;

  /// No description provided for @barcodeLabelHint.
  ///
  /// In en, this message translates to:
  /// **'Label (e.g. Single, Box)'**
  String get barcodeLabelHint;

  /// No description provided for @addBarcodeRow.
  ///
  /// In en, this message translates to:
  /// **'Add barcode'**
  String get addBarcodeRow;

  /// No description provided for @noProductsFound.
  ///
  /// In en, this message translates to:
  /// **'No matching products'**
  String get noProductsFound;

  /// No description provided for @itemsCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String itemsCountLabel(int count);

  /// No description provided for @quickAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick Add'**
  String get quickAddTitle;

  /// No description provided for @newProductTitle.
  ///
  /// In en, this message translates to:
  /// **'New Product'**
  String get newProductTitle;

  /// No description provided for @editProductTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Product'**
  String get editProductTitle;

  /// No description provided for @saveButton.
  ///
  /// In en, this message translates to:
  /// **'SAVE'**
  String get saveButton;

  /// No description provided for @cancelButton.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelButton;

  /// No description provided for @deleteButton.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteButton;

  /// No description provided for @confirmDeleteProductTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete product?'**
  String get confirmDeleteProductTitle;

  /// No description provided for @confirmDeleteProductMessage.
  ///
  /// In en, this message translates to:
  /// **'Hide \"{name}\" from active products while keeping sales and stock history?'**
  String confirmDeleteProductMessage(String name);

  /// No description provided for @alreadyExistsMessage.
  ///
  /// In en, this message translates to:
  /// **'Already exists'**
  String get alreadyExistsMessage;

  /// No description provided for @openExistingProductButton.
  ///
  /// In en, this message translates to:
  /// **'Open existing product'**
  String get openExistingProductButton;

  /// No description provided for @lookingUpBarcode.
  ///
  /// In en, this message translates to:
  /// **'Checking product name...'**
  String get lookingUpBarcode;

  /// No description provided for @nameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get nameLabel;

  /// No description provided for @nameRequiredError.
  ///
  /// In en, this message translates to:
  /// **'Enter a product name'**
  String get nameRequiredError;

  /// No description provided for @invalidSellPriceError.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid sell price'**
  String get invalidSellPriceError;

  /// No description provided for @invalidBuyPriceError.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid buy price'**
  String get invalidBuyPriceError;

  /// No description provided for @invalidTaxError.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid tax % (0-100)'**
  String get invalidTaxError;

  /// No description provided for @invalidQuantityError.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid quantity'**
  String get invalidQuantityError;

  /// No description provided for @invalidBarcodeError.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid barcode'**
  String get invalidBarcodeError;

  /// No description provided for @productSavedMessage.
  ///
  /// In en, this message translates to:
  /// **'Product saved'**
  String get productSavedMessage;

  /// No description provided for @productDeletedMessage.
  ///
  /// In en, this message translates to:
  /// **'Product removed'**
  String get productDeletedMessage;

  /// No description provided for @newCategoryHint.
  ///
  /// In en, this message translates to:
  /// **'Category name'**
  String get newCategoryHint;

  /// No description provided for @addCategoryButton.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addCategoryButton;

  /// No description provided for @categoryExistsError.
  ///
  /// In en, this message translates to:
  /// **'Already exists'**
  String get categoryExistsError;

  /// No description provided for @renameCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename category'**
  String get renameCategoryTitle;

  /// No description provided for @noCategoriesYet.
  ///
  /// In en, this message translates to:
  /// **'No categories yet'**
  String get noCategoriesYet;

  /// No description provided for @bulkScopeLabel.
  ///
  /// In en, this message translates to:
  /// **'Apply to'**
  String get bulkScopeLabel;

  /// No description provided for @bulkAllActive.
  ///
  /// In en, this message translates to:
  /// **'All active products'**
  String get bulkAllActive;

  /// No description provided for @bulkByCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get bulkByCategory;

  /// No description provided for @bulkSelectedOnly.
  ///
  /// In en, this message translates to:
  /// **'Selected ({count})'**
  String bulkSelectedOnly(int count);

  /// No description provided for @bulkModePercent.
  ///
  /// In en, this message translates to:
  /// **'Percent (%)'**
  String get bulkModePercent;

  /// No description provided for @bulkModeFixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed amount'**
  String get bulkModeFixed;

  /// No description provided for @bulkDirectionIncrease.
  ///
  /// In en, this message translates to:
  /// **'Increase (+)'**
  String get bulkDirectionIncrease;

  /// No description provided for @bulkDirectionDecrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease (-)'**
  String get bulkDirectionDecrease;

  /// No description provided for @bulkValueLabel.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get bulkValueLabel;

  /// No description provided for @bulkUpdateBuyPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Also update buy price'**
  String get bulkUpdateBuyPriceLabel;

  /// No description provided for @bulkApplyButton.
  ///
  /// In en, this message translates to:
  /// **'APPLY ({count})'**
  String bulkApplyButton(int count);

  /// No description provided for @bulkUpdatedMessage.
  ///
  /// In en, this message translates to:
  /// **'Updated prices for {count} products'**
  String bulkUpdatedMessage(int count);

  /// No description provided for @exportCsvButton.
  ///
  /// In en, this message translates to:
  /// **'Export CSV'**
  String get exportCsvButton;

  /// No description provided for @exportExcelButton.
  ///
  /// In en, this message translates to:
  /// **'Export Excel (.xlsx)'**
  String get exportExcelButton;

  /// No description provided for @importFileButton.
  ///
  /// In en, this message translates to:
  /// **'Import CSV / Excel'**
  String get importFileButton;

  /// No description provided for @importReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Import Report'**
  String get importReportTitle;

  /// No description provided for @importedCountLabel.
  ///
  /// In en, this message translates to:
  /// **'Imported: {count}'**
  String importedCountLabel(int count);

  /// No description provided for @skippedDuplicatesLabel.
  ///
  /// In en, this message translates to:
  /// **'Skipped duplicates: {count}'**
  String skippedDuplicatesLabel(int count);

  /// No description provided for @skippedInvalidLabel.
  ///
  /// In en, this message translates to:
  /// **'Skipped invalid rows: {count}'**
  String skippedInvalidLabel(int count);

  /// No description provided for @exportedSuccessMessage.
  ///
  /// In en, this message translates to:
  /// **'Exported to {path}'**
  String exportedSuccessMessage(String path);

  /// No description provided for @noSimilarProductsFound.
  ///
  /// In en, this message translates to:
  /// **'No similar duplicate products found.'**
  String get noSimilarProductsFound;

  /// No description provided for @keepThisProduct.
  ///
  /// In en, this message translates to:
  /// **'Keep this & merge'**
  String get keepThisProduct;

  /// No description provided for @mergeConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Merge duplicate products?'**
  String get mergeConfirmTitle;

  /// No description provided for @mergeConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Move all barcodes, stock movements, and sales history from \"{source}\" into \"{target}\"?'**
  String mergeConfirmMessage(String source, String target);

  /// No description provided for @mergedSuccessMessage.
  ///
  /// In en, this message translates to:
  /// **'Merged \"{source}\" into \"{target}\"'**
  String mergedSuccessMessage(String source, String target);

  /// No description provided for @selectProductsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Select for bulk edit'**
  String get selectProductsTooltip;

  /// No description provided for @cameraScannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan Barcode'**
  String get cameraScannerTitle;

  /// No description provided for @sellScanHint.
  ///
  /// In en, this message translates to:
  /// **'Scan barcode or search (F1)'**
  String get sellScanHint;

  /// No description provided for @readyToScanTitle.
  ///
  /// In en, this message translates to:
  /// **'Ready to scan'**
  String get readyToScanTitle;

  /// No description provided for @readyToScanSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Scan a barcode, scale label, or search by name.'**
  String get readyToScanSubtitle;

  /// No description provided for @holdAction.
  ///
  /// In en, this message translates to:
  /// **'HOLD (F2)'**
  String get holdAction;

  /// No description provided for @recallAction.
  ///
  /// In en, this message translates to:
  /// **'RECALL ({count})'**
  String recallAction(int count);

  /// No description provided for @discountAction.
  ///
  /// In en, this message translates to:
  /// **'DISCOUNT (F4)'**
  String get discountAction;

  /// No description provided for @customerAction.
  ///
  /// In en, this message translates to:
  /// **'CUSTOMER (F5)'**
  String get customerAction;

  /// No description provided for @payAction.
  ///
  /// In en, this message translates to:
  /// **'PAY (F9)'**
  String get payAction;

  /// No description provided for @voidCartAction.
  ///
  /// In en, this message translates to:
  /// **'VOID'**
  String get voidCartAction;

  /// No description provided for @noteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get noteLabel;

  /// No description provided for @subtotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get subtotalLabel;

  /// No description provided for @discountLabel.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get discountLabel;

  /// No description provided for @taxLabel.
  ///
  /// In en, this message translates to:
  /// **'Tax'**
  String get taxLabel;

  /// No description provided for @totalLabel.
  ///
  /// In en, this message translates to:
  /// **'TOTAL'**
  String get totalLabel;

  /// No description provided for @reprintLastReceipt.
  ///
  /// In en, this message translates to:
  /// **'Reprint last'**
  String get reprintLastReceipt;

  /// No description provided for @zeroStockWarning.
  ///
  /// In en, this message translates to:
  /// **'Zero/low stock'**
  String get zeroStockWarning;

  /// No description provided for @belowCostWarning.
  ///
  /// In en, this message translates to:
  /// **'Below cost'**
  String get belowCostWarning;

  /// No description provided for @priceOverrideTitle.
  ///
  /// In en, this message translates to:
  /// **'Override Price'**
  String get priceOverrideTitle;

  /// No description provided for @weightInputTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter Weight'**
  String get weightInputTitle;

  /// No description provided for @weightKgLabel.
  ///
  /// In en, this message translates to:
  /// **'Weight (kg)'**
  String get weightKgLabel;

  /// No description provided for @lineDiscountTitle.
  ///
  /// In en, this message translates to:
  /// **'Line Discount'**
  String get lineDiscountTitle;

  /// No description provided for @saleDiscountTitle.
  ///
  /// In en, this message translates to:
  /// **'Sale Discount'**
  String get saleDiscountTitle;

  /// No description provided for @adminPinRequiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Admin PIN Required'**
  String get adminPinRequiredTitle;

  /// No description provided for @enterAdminPinLabel.
  ///
  /// In en, this message translates to:
  /// **'Enter Admin PIN'**
  String get enterAdminPinLabel;

  /// No description provided for @invalidPinError.
  ///
  /// In en, this message translates to:
  /// **'Invalid PIN'**
  String get invalidPinError;

  /// No description provided for @discountExceedsRoleLimit.
  ///
  /// In en, this message translates to:
  /// **'Exceeds cashier discount limit. Enter Admin PIN.'**
  String get discountExceedsRoleLimit;

  /// No description provided for @heldSalesTitle.
  ///
  /// In en, this message translates to:
  /// **'Held Sales'**
  String get heldSalesTitle;

  /// No description provided for @resumeButton.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resumeButton;

  /// No description provided for @discardButton.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discardButton;

  /// No description provided for @payTitle.
  ///
  /// In en, this message translates to:
  /// **'Pay'**
  String get payTitle;

  /// No description provided for @totalDueLabel.
  ///
  /// In en, this message translates to:
  /// **'Total Due'**
  String get totalDueLabel;

  /// No description provided for @cashMethod.
  ///
  /// In en, this message translates to:
  /// **'CASH'**
  String get cashMethod;

  /// No description provided for @cardMethod.
  ///
  /// In en, this message translates to:
  /// **'CARD'**
  String get cardMethod;

  /// No description provided for @creditMethod.
  ///
  /// In en, this message translates to:
  /// **'CREDIT'**
  String get creditMethod;

  /// No description provided for @splitMethod.
  ///
  /// In en, this message translates to:
  /// **'SPLIT'**
  String get splitMethod;

  /// No description provided for @amountReceivedLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount received'**
  String get amountReceivedLabel;

  /// No description provided for @cashPaidLabel.
  ///
  /// In en, this message translates to:
  /// **'Cash paid'**
  String get cashPaidLabel;

  /// No description provided for @cardPaidLabel.
  ///
  /// In en, this message translates to:
  /// **'Card paid'**
  String get cardPaidLabel;

  /// No description provided for @creditAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Credit (on account)'**
  String get creditAmountLabel;

  /// No description provided for @changeLabel.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get changeLabel;

  /// No description provided for @confirmPayButton.
  ///
  /// In en, this message translates to:
  /// **'PAY & PRINT'**
  String get confirmPayButton;

  /// No description provided for @savingLabel.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get savingLabel;

  /// No description provided for @creditRequiresCustomerError.
  ///
  /// In en, this message translates to:
  /// **'Attach a customer for credit sales'**
  String get creditRequiresCustomerError;

  /// No description provided for @creditLimitExceededError.
  ///
  /// In en, this message translates to:
  /// **'Credit limit exceeded'**
  String get creditLimitExceededError;

  /// No description provided for @insufficientPaymentError.
  ///
  /// In en, this message translates to:
  /// **'Payment does not cover total'**
  String get insufficientPaymentError;

  /// No description provided for @saleCompletedNotice.
  ///
  /// In en, this message translates to:
  /// **'Sale {receipt} saved'**
  String saleCompletedNotice(String receipt);

  /// No description provided for @salePrintFailedNotice.
  ///
  /// In en, this message translates to:
  /// **'Sale {receipt} saved, print failed: {error}'**
  String salePrintFailedNotice(String receipt, String error);

  /// No description provided for @reprintButton.
  ///
  /// In en, this message translates to:
  /// **'REPRINT'**
  String get reprintButton;

  /// No description provided for @printerSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Printer & Receipt Settings'**
  String get printerSettingsTitle;

  /// No description provided for @printerConnectionLabel.
  ///
  /// In en, this message translates to:
  /// **'Printer connection'**
  String get printerConnectionLabel;

  /// No description provided for @printerNone.
  ///
  /// In en, this message translates to:
  /// **'Off (No printer)'**
  String get printerNone;

  /// No description provided for @printerNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network (TCP 9100)'**
  String get printerNetwork;

  /// No description provided for @printerDevicePath.
  ///
  /// In en, this message translates to:
  /// **'Device / Share path'**
  String get printerDevicePath;

  /// No description provided for @printerIpLabel.
  ///
  /// In en, this message translates to:
  /// **'Printer IP'**
  String get printerIpLabel;

  /// No description provided for @printerPortLabel.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get printerPortLabel;

  /// No description provided for @printerPathLabel.
  ///
  /// In en, this message translates to:
  /// **'Path (e.g. \\\\localhost\\POS80)'**
  String get printerPathLabel;

  /// No description provided for @openDrawerOnCashLabel.
  ///
  /// In en, this message translates to:
  /// **'Open cash drawer on cash sales'**
  String get openDrawerOnCashLabel;

  /// No description provided for @receiptFooterLabel.
  ///
  /// In en, this message translates to:
  /// **'Receipt footer'**
  String get receiptFooterLabel;

  /// No description provided for @receiptShowQrLabel.
  ///
  /// In en, this message translates to:
  /// **'Print QR code on receipt'**
  String get receiptShowQrLabel;

  /// No description provided for @testPrintButton.
  ///
  /// In en, this message translates to:
  /// **'TEST PRINT'**
  String get testPrintButton;

  /// No description provided for @openDrawerButton.
  ///
  /// In en, this message translates to:
  /// **'OPEN DRAWER'**
  String get openDrawerButton;

  /// No description provided for @printSuccessNotice.
  ///
  /// In en, this message translates to:
  /// **'Sent to printer'**
  String get printSuccessNotice;

  /// No description provided for @returnsTitle.
  ///
  /// In en, this message translates to:
  /// **'Returns'**
  String get returnsTitle;

  /// No description provided for @findReceiptHint.
  ///
  /// In en, this message translates to:
  /// **'Enter or scan receipt #'**
  String get findReceiptHint;

  /// No description provided for @findButton.
  ///
  /// In en, this message translates to:
  /// **'Find'**
  String get findButton;

  /// No description provided for @saleNotFoundError.
  ///
  /// In en, this message translates to:
  /// **'Sale not found'**
  String get saleNotFoundError;

  /// No description provided for @refundCash.
  ///
  /// In en, this message translates to:
  /// **'Refund Cash'**
  String get refundCash;

  /// No description provided for @refundCredit.
  ///
  /// In en, this message translates to:
  /// **'Refund to Customer Credit'**
  String get refundCredit;

  /// No description provided for @reasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get reasonLabel;

  /// No description provided for @processReturnButton.
  ///
  /// In en, this message translates to:
  /// **'PROCESS RETURN'**
  String get processReturnButton;

  /// No description provided for @returnSavedMessage.
  ///
  /// In en, this message translates to:
  /// **'Return processed & stock restored'**
  String get returnSavedMessage;

  /// No description provided for @customersTitle.
  ///
  /// In en, this message translates to:
  /// **'Customers & Credit'**
  String get customersTitle;

  /// No description provided for @addCustomerButton.
  ///
  /// In en, this message translates to:
  /// **'ADD CUSTOMER'**
  String get addCustomerButton;

  /// No description provided for @phoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phoneLabel;

  /// No description provided for @creditLimitLabel.
  ///
  /// In en, this message translates to:
  /// **'Credit limit'**
  String get creditLimitLabel;

  /// No description provided for @balanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get balanceLabel;

  /// No description provided for @owesFilter.
  ///
  /// In en, this message translates to:
  /// **'With balance only'**
  String get owesFilter;

  /// No description provided for @recordPaymentButton.
  ///
  /// In en, this message translates to:
  /// **'PAY DEBT'**
  String get recordPaymentButton;

  /// No description provided for @statementButton.
  ///
  /// In en, this message translates to:
  /// **'Statement'**
  String get statementButton;

  /// No description provided for @printStatementButton.
  ///
  /// In en, this message translates to:
  /// **'Print statement'**
  String get printStatementButton;

  /// No description provided for @exportStatementButton.
  ///
  /// In en, this message translates to:
  /// **'Export statement'**
  String get exportStatementButton;

  /// No description provided for @customerSavedMessage.
  ///
  /// In en, this message translates to:
  /// **'Customer saved'**
  String get customerSavedMessage;

  /// No description provided for @paymentRecordedMessage.
  ///
  /// In en, this message translates to:
  /// **'Payment recorded'**
  String get paymentRecordedMessage;

  /// No description provided for @suppliersTitle.
  ///
  /// In en, this message translates to:
  /// **'Suppliers & Purchases'**
  String get suppliersTitle;

  /// No description provided for @addSupplierButton.
  ///
  /// In en, this message translates to:
  /// **'ADD SUPPLIER'**
  String get addSupplierButton;

  /// No description provided for @newPurchaseButton.
  ///
  /// In en, this message translates to:
  /// **'NEW PURCHASE'**
  String get newPurchaseButton;

  /// No description provided for @reorderListButton.
  ///
  /// In en, this message translates to:
  /// **'REORDER LIST'**
  String get reorderListButton;

  /// No description provided for @supplierLabel.
  ///
  /// In en, this message translates to:
  /// **'Supplier'**
  String get supplierLabel;

  /// No description provided for @unitCostLabel.
  ///
  /// In en, this message translates to:
  /// **'Unit cost'**
  String get unitCostLabel;

  /// No description provided for @payNowLabel.
  ///
  /// In en, this message translates to:
  /// **'Pay now'**
  String get payNowLabel;

  /// No description provided for @completePurchaseButton.
  ///
  /// In en, this message translates to:
  /// **'SAVE PURCHASE'**
  String get completePurchaseButton;

  /// No description provided for @purchaseSavedMessage.
  ///
  /// In en, this message translates to:
  /// **'Purchase saved & stock updated'**
  String get purchaseSavedMessage;

  /// No description provided for @stockControlTitle.
  ///
  /// In en, this message translates to:
  /// **'Stock Control'**
  String get stockControlTitle;

  /// No description provided for @stockAdjustmentTab.
  ///
  /// In en, this message translates to:
  /// **'Adjust / Waste'**
  String get stockAdjustmentTab;

  /// No description provided for @stockCountTab.
  ///
  /// In en, this message translates to:
  /// **'Stock Count'**
  String get stockCountTab;

  /// No description provided for @expiryReportTab.
  ///
  /// In en, this message translates to:
  /// **'Expiry (7/30d)'**
  String get expiryReportTab;

  /// No description provided for @wasteReason.
  ///
  /// In en, this message translates to:
  /// **'Waste / Damage'**
  String get wasteReason;

  /// No description provided for @adjustmentReason.
  ///
  /// In en, this message translates to:
  /// **'Adjustment'**
  String get adjustmentReason;

  /// No description provided for @countedQtyLabel.
  ///
  /// In en, this message translates to:
  /// **'Counted'**
  String get countedQtyLabel;

  /// No description provided for @expectedQtyLabel.
  ///
  /// In en, this message translates to:
  /// **'Expected'**
  String get expectedQtyLabel;

  /// No description provided for @varianceLabel.
  ///
  /// In en, this message translates to:
  /// **'Variance'**
  String get varianceLabel;

  /// No description provided for @applyStockCountButton.
  ///
  /// In en, this message translates to:
  /// **'APPLY COUNT'**
  String get applyStockCountButton;

  /// No description provided for @stockUpdatedMessage.
  ///
  /// In en, this message translates to:
  /// **'Stock movements recorded'**
  String get stockUpdatedMessage;

  /// No description provided for @expiring7Days.
  ///
  /// In en, this message translates to:
  /// **'Expiring in 7 days'**
  String get expiring7Days;

  /// No description provided for @expiring30Days.
  ///
  /// In en, this message translates to:
  /// **'Expiring in 30 days'**
  String get expiring30Days;

  /// No description provided for @shiftsTitle.
  ///
  /// In en, this message translates to:
  /// **'Shifts & Cash'**
  String get shiftsTitle;

  /// No description provided for @openShiftButton.
  ///
  /// In en, this message translates to:
  /// **'OPEN SHIFT'**
  String get openShiftButton;

  /// No description provided for @closeShiftButton.
  ///
  /// In en, this message translates to:
  /// **'CLOSE SHIFT'**
  String get closeShiftButton;

  /// No description provided for @startingCashLabel.
  ///
  /// In en, this message translates to:
  /// **'Starting cash'**
  String get startingCashLabel;

  /// No description provided for @countedCashLabel.
  ///
  /// In en, this message translates to:
  /// **'Counted cash'**
  String get countedCashLabel;

  /// No description provided for @expectedCashLabel.
  ///
  /// In en, this message translates to:
  /// **'Expected cash'**
  String get expectedCashLabel;

  /// No description provided for @differenceLabel.
  ///
  /// In en, this message translates to:
  /// **'Difference'**
  String get differenceLabel;

  /// No description provided for @cashInButton.
  ///
  /// In en, this message translates to:
  /// **'Cash In'**
  String get cashInButton;

  /// No description provided for @cashOutButton.
  ///
  /// In en, this message translates to:
  /// **'Cash Out'**
  String get cashOutButton;

  /// No description provided for @printZReportButton.
  ///
  /// In en, this message translates to:
  /// **'Print Z-Report'**
  String get printZReportButton;

  /// No description provided for @shiftOpenStatus.
  ///
  /// In en, this message translates to:
  /// **'Shift Open'**
  String get shiftOpenStatus;

  /// No description provided for @shiftClosedStatus.
  ///
  /// In en, this message translates to:
  /// **'No Open Shift'**
  String get shiftClosedStatus;

  /// No description provided for @reportsToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get reportsToday;

  /// No description provided for @reportsWeek.
  ///
  /// In en, this message translates to:
  /// **'7 Days'**
  String get reportsWeek;

  /// No description provided for @reportsMonth.
  ///
  /// In en, this message translates to:
  /// **'30 Days'**
  String get reportsMonth;

  /// No description provided for @totalSalesMetric.
  ///
  /// In en, this message translates to:
  /// **'Total Sales'**
  String get totalSalesMetric;

  /// No description provided for @estimatedProfitMetric.
  ///
  /// In en, this message translates to:
  /// **'Est. Profit'**
  String get estimatedProfitMetric;

  /// No description provided for @salesCountMetric.
  ///
  /// In en, this message translates to:
  /// **'Sales Count'**
  String get salesCountMetric;

  /// No description provided for @avgBasketMetric.
  ///
  /// In en, this message translates to:
  /// **'Avg Basket'**
  String get avgBasketMetric;

  /// No description provided for @stockValueCostMetric.
  ///
  /// In en, this message translates to:
  /// **'Stock (Cost)'**
  String get stockValueCostMetric;

  /// No description provided for @stockValueRetailMetric.
  ///
  /// In en, this message translates to:
  /// **'Stock (Retail)'**
  String get stockValueRetailMetric;

  /// No description provided for @customerDebtMetric.
  ///
  /// In en, this message translates to:
  /// **'Customer Debt'**
  String get customerDebtMetric;

  /// No description provided for @supplierDebtMetric.
  ///
  /// In en, this message translates to:
  /// **'Supplier Debt'**
  String get supplierDebtMetric;

  /// No description provided for @topProductsTitle.
  ///
  /// In en, this message translates to:
  /// **'Top Products'**
  String get topProductsTitle;

  /// No description provided for @slowProductsTitle.
  ///
  /// In en, this message translates to:
  /// **'Slow-Moving Products'**
  String get slowProductsTitle;

  /// No description provided for @paymentBreakdownTitle.
  ///
  /// In en, this message translates to:
  /// **'By Payment Method'**
  String get paymentBreakdownTitle;

  /// No description provided for @exportPdfButton.
  ///
  /// In en, this message translates to:
  /// **'PDF'**
  String get exportPdfButton;

  /// No description provided for @exportXlsxButton.
  ///
  /// In en, this message translates to:
  /// **'Excel'**
  String get exportXlsxButton;

  /// No description provided for @pinLoginTitle.
  ///
  /// In en, this message translates to:
  /// **'Cashier PIN Login'**
  String get pinLoginTitle;

  /// No description provided for @enterPinPrompt.
  ///
  /// In en, this message translates to:
  /// **'Enter 4+ digit PIN'**
  String get enterPinPrompt;

  /// No description provided for @loginButton.
  ///
  /// In en, this message translates to:
  /// **'UNLOCK'**
  String get loginButton;

  /// No description provided for @switchUserButton.
  ///
  /// In en, this message translates to:
  /// **'Switch User'**
  String get switchUserButton;

  /// No description provided for @lockScreenButton.
  ///
  /// In en, this message translates to:
  /// **'Lock POS'**
  String get lockScreenButton;

  /// No description provided for @usersAndRolesTitle.
  ///
  /// In en, this message translates to:
  /// **'Users & Roles'**
  String get usersAndRolesTitle;

  /// No description provided for @addUserButton.
  ///
  /// In en, this message translates to:
  /// **'ADD USER'**
  String get addUserButton;

  /// No description provided for @pinLabel.
  ///
  /// In en, this message translates to:
  /// **'PIN'**
  String get pinLabel;

  /// No description provided for @roleLabel.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get roleLabel;

  /// No description provided for @permissionsLabel.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get permissionsLabel;

  /// No description provided for @backupRestoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup & Restore'**
  String get backupRestoreTitle;

  /// No description provided for @createBackupButton.
  ///
  /// In en, this message translates to:
  /// **'CREATE ENCRYPTED BACKUP'**
  String get createBackupButton;

  /// No description provided for @restoreBackupButton.
  ///
  /// In en, this message translates to:
  /// **'RESTORE ENCRYPTED BACKUP'**
  String get restoreBackupButton;

  /// No description provided for @backupPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Encryption passphrase'**
  String get backupPasswordLabel;

  /// No description provided for @backupReminderBanner.
  ///
  /// In en, this message translates to:
  /// **'No backup in the last 24 hours. Create a backup now.'**
  String get backupReminderBanner;

  /// No description provided for @backupCreatedNotice.
  ///
  /// In en, this message translates to:
  /// **'Encrypted backup saved'**
  String get backupCreatedNotice;

  /// No description provided for @backupRestoredNotice.
  ///
  /// In en, this message translates to:
  /// **'Backup restored'**
  String get backupRestoredNotice;

  /// No description provided for @syncTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync & Owner API'**
  String get syncTitle;

  /// No description provided for @syncNowButton.
  ///
  /// In en, this message translates to:
  /// **'SYNC NOW'**
  String get syncNowButton;

  /// No description provided for @syncServerUrlLabel.
  ///
  /// In en, this message translates to:
  /// **'Sync server URL'**
  String get syncServerUrlLabel;

  /// No description provided for @syncStatusSynced.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get syncStatusSynced;

  /// No description provided for @syncStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending ({count})'**
  String syncStatusPending(int count);

  /// No description provided for @syncStatusError.
  ///
  /// In en, this message translates to:
  /// **'Sync Error'**
  String get syncStatusError;

  /// No description provided for @labelsTitle.
  ///
  /// In en, this message translates to:
  /// **'Barcode & Shelf Labels'**
  String get labelsTitle;

  /// No description provided for @printShelfLabelButton.
  ///
  /// In en, this message translates to:
  /// **'PRINT LABEL (80mm)'**
  String get printShelfLabelButton;

  /// No description provided for @exportLabelsPdfButton.
  ///
  /// In en, this message translates to:
  /// **'EXPORT LABELS PDF'**
  String get exportLabelsPdfButton;

  /// No description provided for @userGuideTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick User Guide'**
  String get userGuideTitle;

  /// No description provided for @userGuideBody.
  ///
  /// In en, this message translates to:
  /// **'1. SELL (Home): Scan barcode or search name (F1). Press F2 to hold, F3 to recall, F4 for discount, F5 for customer, F9 to pay.\n2. QUICK ADD: Unknown barcodes open Quick Add automatically and add straight to cart.\n3. RETURNS & SHIFTS: Open Admin More menu for Returns, Credit Book, Purchases, Stock Count, Shifts, Backup, and Sync.'**
  String get userGuideBody;

  /// No description provided for @scaleSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Scale & Rounding Settings'**
  String get scaleSettingsTitle;

  /// No description provided for @scalePrefixLabel.
  ///
  /// In en, this message translates to:
  /// **'Scale barcode prefix'**
  String get scalePrefixLabel;

  /// No description provided for @scaleModePrice.
  ///
  /// In en, this message translates to:
  /// **'Embedded price'**
  String get scaleModePrice;

  /// No description provided for @scaleModeWeight.
  ///
  /// In en, this message translates to:
  /// **'Embedded weight (g)'**
  String get scaleModeWeight;

  /// No description provided for @roundingRuleLabel.
  ///
  /// In en, this message translates to:
  /// **'Rounding step (minor units, 0 = off)'**
  String get roundingRuleLabel;

  /// No description provided for @returnPinLimitLabel.
  ///
  /// In en, this message translates to:
  /// **'Return PIN threshold (cents)'**
  String get returnPinLimitLabel;

  /// No description provided for @cashierDiscountLimitLabel.
  ///
  /// In en, this message translates to:
  /// **'Cashier max discount (%)'**
  String get cashierDiscountLimitLabel;

  /// No description provided for @autoLockMinutesLabel.
  ///
  /// In en, this message translates to:
  /// **'Auto-lock idle minutes (0 = off)'**
  String get autoLockMinutesLabel;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ckb', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ckb':
      return AppLocalizationsCkb();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
