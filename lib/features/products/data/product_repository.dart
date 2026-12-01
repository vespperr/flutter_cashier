import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/normalization.dart';
import '../domain/product_models.dart';

/// Offline-first product catalog repository supporting multi-barcode packs,
/// movement-based stock calculation, duplicate protection, bulk pricing, and merges.
class ProductRepository {
  ProductRepository(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  /// Watches filtered products using SQLite aggregation so 50k+ rows stay fast.
  Stream<List<ProductListItem>> watchCatalog({
    required ProductFilter filter,
    int limit = 250,
  }) {
    final whereClauses = <String>['p.deleted_at IS NULL'];
    final variables = <Variable<Object>>[];

    if (filter.activeFilter != null) {
      whereClauses.add('p.is_active = ?');
      variables.add(Variable<int>(filter.activeFilter! ? 1 : 0));
    }

    if (filter.categoryId != null) {
      whereClauses.add('p.category_id = ?');
      variables.add(Variable<String>(filter.categoryId!));
    }

    if (filter.noBarcodeOnly) {
      whereClauses.add(
        'NOT EXISTS (SELECT 1 FROM product_barcodes pb '
        'WHERE pb.product_id = p.id AND pb.deleted_at IS NULL)',
      );
    }

    final normQuery = normalizeProductName(filter.query);
    final rawBarcodeQuery = normalizeBarcode(filter.query)?.toLowerCase();
    if (normQuery.isNotEmpty) {
      final nameLike = '%${_escapeLike(normQuery)}%';
      final barcodeLike = '%${_escapeLike(rawBarcodeQuery ?? normQuery)}%';
      whereClauses.add(
        "(p.normalized_name LIKE ? ESCAPE '\\' OR EXISTS ("
        'SELECT 1 FROM product_barcodes pb '
        'WHERE pb.product_id = p.id AND pb.deleted_at IS NULL '
        "AND LOWER(pb.barcode) LIKE ? ESCAPE '\\'"
        '))',
      );
      variables.add(Variable<String>(nameLike));
      variables.add(Variable<String>(barcodeLike));
    }

    const stockSubquery =
        'COALESCE((SELECT SUM(sm.quantity_change_milli) FROM stock_movements sm '
        'WHERE sm.product_id = p.id AND sm.deleted_at IS NULL), 0)';

    if (filter.lowStockOnly) {
      whereClauses.add('$stockSubquery <= p.min_stock_milli');
    }

    variables.add(Variable<int>(limit));

    final sql =
        '''
      SELECT p.*, $stockSubquery AS stock_milli
      FROM products p
      WHERE ${whereClauses.join(' AND ')}
      ORDER BY p.normalized_name ASC
      LIMIT ?
    ''';

    return _db
        .customSelect(
          sql,
          variables: variables,
          readsFrom: {
            _db.products,
            _db.productBarcodes,
            _db.stockMovements,
            _db.categories,
            _db.units,
          },
        )
        .watch()
        .asyncMap(_hydrateQueryRows);
  }

  Future<List<ProductListItem>> getAllActiveProductsForExport() async {
    const stockSubquery =
        'COALESCE((SELECT SUM(sm.quantity_change_milli) FROM stock_movements sm '
        'WHERE sm.product_id = p.id AND sm.deleted_at IS NULL), 0)';

    final rows = await _db.customSelect('''
      SELECT p.*, $stockSubquery AS stock_milli
      FROM products p
      WHERE p.deleted_at IS NULL
      ORDER BY p.normalized_name ASC
      ''').get();

    return _hydrateQueryRows(rows);
  }

  Future<List<ProductListItem>> _hydrateQueryRows(List<QueryRow> rows) async {
    if (rows.isEmpty) return const [];

    final products = <Product>[];
    final stockByProduct = <String, int>{};

    for (final row in rows) {
      final product = _db.products.map(row.data);
      products.add(product);
      stockByProduct[product.id] = row.read<int>('stock_milli');
    }

    final productIds = products.map((p) => p.id).toList();
    final barcodes =
        await (_db.select(_db.productBarcodes)
              ..where(
                (t) => t.productId.isIn(productIds) & t.deletedAt.isNull(),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.packSizeMilli)]))
            .get();

    final barcodesByProduct = <String, List<ProductBarcode>>{};
    for (final bc in barcodes) {
      barcodesByProduct.putIfAbsent(bc.productId, () => []).add(bc);
    }

    final categories = await (_db.select(
      _db.categories,
    )..where((t) => t.deletedAt.isNull())).get();
    final categoryMap = {for (final c in categories) c.id: c};

    final units = await (_db.select(
      _db.units,
    )..where((t) => t.deletedAt.isNull())).get();
    final unitMap = {for (final u in units) u.id: u};

    return [
      for (final p in products)
        ProductListItem(
          product: p,
          category: p.categoryId != null ? categoryMap[p.categoryId!] : null,
          unit: p.unitId != null ? unitMap[p.unitId!] : null,
          barcodes: barcodesByProduct[p.id] ?? const [],
          stockMilli: stockByProduct[p.id] ?? 0,
        ),
    ];
  }

  Future<ProductListItem?> getProductById(String id) async {
    const stockSubquery =
        'COALESCE((SELECT SUM(sm.quantity_change_milli) FROM stock_movements sm '
        'WHERE sm.product_id = p.id AND sm.deleted_at IS NULL), 0)';

    final rows = await _db
        .customSelect(
          '''
      SELECT p.*, $stockSubquery AS stock_milli
      FROM products p
      WHERE p.id = ? AND p.deleted_at IS NULL
      LIMIT 1
      ''',
          variables: [Variable<String>(id)],
        )
        .get();

    if (rows.isEmpty) return null;
    final hydrated = await _hydrateQueryRows(rows);
    return hydrated.firstOrNull;
  }

  Future<ProductListItem?> findByBarcode(String rawBarcode) async {
    final res = await findProductAndPackByBarcode(rawBarcode);
    return res?.item;
  }

  Future<({ProductListItem item, int packSizeMilli, String barcode})?>
  findProductAndPackByBarcode(String rawBarcode) async {
    final normalized = normalizeBarcode(rawBarcode);
    if (normalized == null) return null;

    final barcodeRow =
        await (_db.select(_db.productBarcodes)
              ..where(
                (t) => t.barcode.equals(normalized) & t.deletedAt.isNull(),
              )
              ..limit(1))
            .getSingleOrNull();
    if (barcodeRow == null) return null;

    final item = await getProductById(barcodeRow.productId);
    if (item == null) return null;
    return (
      item: item,
      packSizeMilli: barcodeRow.packSizeMilli,
      barcode: barcodeRow.barcode,
    );
  }

  Future<ProductListItem?> findByScaleItemCode(String itemCode) async {
    final norm = normalizeBarcode(itemCode);
    if (norm == null) return null;
    final row =
        await (_db.select(_db.productBarcodes)
              ..where((t) => t.barcode.like('$norm%') & t.deletedAt.isNull())
              ..limit(1))
            .getSingleOrNull();
    if (row == null) return null;
    return getProductById(row.productId);
  }

  Future<ProductListItem?> findByName(
    String rawName, {
    String? excludeProductId,
  }) async {
    final norm = normalizeProductName(rawName);
    if (norm.isEmpty) return null;

    final query = _db.select(_db.products)
      ..where((t) {
        final match = t.normalizedName.equals(norm) & t.deletedAt.isNull();
        if (excludeProductId == null) return match;
        return match & t.id.isNotValue(excludeProductId);
      })
      ..limit(1);

    final row = await query.getSingleOrNull();
    if (row == null) return null;
    return getProductById(row.id);
  }

  /// Creates or updates a product, syncs barcodes, adjusts stock via
  /// `stock_movements`, and writes an `audit_logs` record.
  Future<SaveProductResult> saveProduct({
    String? id,
    required String name,
    String? categoryId,
    String? unitId,
    required int sellPrice,
    int? buyPrice,
    int taxRateBps = 0,
    int minStockMilli = 5000,
    required int targetStockMilli,
    String? batchNumber,
    DateTime? expiryDate,
    String? imagePath,
    bool isActive = true,
    required List<ProductBarcodeDraft> barcodes,
    String? userId,
  }) async {
    final cleanName = cleanProductName(name);
    final normName = normalizeProductName(name);
    if (cleanName.isEmpty) {
      return const ProductValidationError('name_required');
    }
    if (sellPrice < 0) {
      return const ProductValidationError('invalid_sell_price');
    }
    if (buyPrice != null && buyPrice < 0) {
      return const ProductValidationError('invalid_buy_price');
    }
    if (taxRateBps < 0 || taxRateBps > 10000) {
      return const ProductValidationError('invalid_tax');
    }

    // Deduplicate/normalize submitted barcodes cleanly.
    final normalizedBarcodes = <ProductBarcodeDraft>[];
    final seenInInput = <String>{};
    for (final draft in barcodes) {
      final normBc = normalizeBarcode(draft.barcode);
      if (normBc == null) continue;
      if (!seenInInput.add(normBc)) {
        return const ProductValidationError('duplicate_barcode_in_form');
      }
      normalizedBarcodes.add(
        ProductBarcodeDraft(
          id: draft.id,
          barcode: normBc,
          packSizeMilli: draft.packSizeMilli <= 0 ? 1000 : draft.packSizeMilli,
          label: cleanProductName(draft.label ?? '').isEmpty
              ? null
              : cleanProductName(draft.label!),
        ),
      );
    }

    final cleanBatch = cleanProductName(batchNumber ?? '');
    final cleanImage = (imagePath ?? '').trim();

    try {
      return await _db.transaction(() async {
        // 1. Check duplicate normalized name.
        final existingByName = await findByName(
          cleanName,
          excludeProductId: id,
        );
        if (existingByName != null) {
          return DuplicateProductName(existingByName);
        }

        // 2. Check duplicate barcodes across other active products.
        for (final bc in normalizedBarcodes) {
          final existingBc =
              await (_db.select(_db.productBarcodes)
                    ..where(
                      (t) =>
                          t.barcode.equals(bc.barcode) & t.deletedAt.isNull(),
                    )
                    ..limit(1))
                  .getSingleOrNull();
          if (existingBc != null && existingBc.productId != id) {
            final owner = await getProductById(existingBc.productId);
            if (owner != null) {
              return DuplicateProductBarcode(owner, bc.barcode);
            }
          }
        }

        final now = utcNow();
        late final String productId;
        Product? previousProduct;

        if (id == null) {
          productId = _uuid.v4();
          await _db
              .into(_db.products)
              .insert(
                ProductsCompanion.insert(
                  id: productId,
                  createdAt: now,
                  updatedAt: now,
                  name: cleanName,
                  normalizedName: normName,
                  categoryId: Value(categoryId),
                  unitId: Value(unitId),
                  sellPrice: sellPrice,
                  buyPrice: Value(buyPrice),
                  taxRateBps: Value(taxRateBps),
                  minStockMilli: Value(minStockMilli),
                  batchNumber: Value(cleanBatch.isEmpty ? null : cleanBatch),
                  expiryDate: Value(expiryDate?.toUtc()),
                  imagePath: Value(cleanImage.isEmpty ? null : cleanImage),
                  isActive: Value(isActive),
                ),
              );
        } else {
          productId = id;
          previousProduct =
              await (_db.select(_db.products)
                    ..where((t) => t.id.equals(id) & t.deletedAt.isNull())
                    ..limit(1))
                  .getSingleOrNull();
          if (previousProduct == null) {
            return const ProductValidationError('not_found');
          }

          await (_db.update(_db.products)..where((t) => t.id.equals(id))).write(
            ProductsCompanion(
              name: Value(cleanName),
              normalizedName: Value(normName),
              categoryId: Value(categoryId),
              unitId: Value(unitId),
              sellPrice: Value(sellPrice),
              buyPrice: Value(buyPrice),
              taxRateBps: Value(taxRateBps),
              minStockMilli: Value(minStockMilli),
              batchNumber: Value(cleanBatch.isEmpty ? null : cleanBatch),
              expiryDate: Value(expiryDate?.toUtc()),
              imagePath: Value(cleanImage.isEmpty ? null : cleanImage),
              isActive: Value(isActive),
              updatedAt: Value(now),
              isSynced: const Value(false),
            ),
          );
        }

        // 3. Sync product_barcodes (soft-delete removed, update existing, insert new).
        final existingBarcodes =
            await (_db.select(_db.productBarcodes)..where(
                  (t) => t.productId.equals(productId) & t.deletedAt.isNull(),
                ))
                .get();
        final existingByCode = {for (final b in existingBarcodes) b.barcode: b};
        final desiredCodes = {for (final b in normalizedBarcodes) b.barcode};

        for (final old in existingBarcodes) {
          if (!desiredCodes.contains(old.barcode)) {
            await (_db.update(
              _db.productBarcodes,
            )..where((t) => t.id.equals(old.id))).write(
              ProductBarcodesCompanion(
                deletedAt: Value(now),
                updatedAt: Value(now),
                isSynced: const Value(false),
              ),
            );
          }
        }

        for (final draft in normalizedBarcodes) {
          final existing = existingByCode[draft.barcode];
          if (existing != null) {
            await (_db.update(
              _db.productBarcodes,
            )..where((t) => t.id.equals(existing.id))).write(
              ProductBarcodesCompanion(
                packSizeMilli: Value(draft.packSizeMilli),
                label: Value(draft.label),
                updatedAt: Value(now),
                isSynced: const Value(false),
              ),
            );
          } else {
            await _db
                .into(_db.productBarcodes)
                .insert(
                  ProductBarcodesCompanion.insert(
                    id: _uuid.v4(),
                    createdAt: now,
                    updatedAt: now,
                    productId: productId,
                    barcode: draft.barcode,
                    packSizeMilli: Value(draft.packSizeMilli),
                    label: Value(draft.label),
                  ),
                );
          }
        }

        // 4. Stock = sum of movements. Write delta movement if target changed.
        final currentStockMilli = await _getCurrentStockMilli(productId);
        final deltaMilli = targetStockMilli - currentStockMilli;
        if (deltaMilli != 0) {
          await _db
              .into(_db.stockMovements)
              .insert(
                StockMovementsCompanion.insert(
                  id: _uuid.v4(),
                  createdAt: now,
                  updatedAt: now,
                  productId: productId,
                  quantityChangeMilli: deltaMilli,
                  reason: 'adjustment',
                  userId: Value(userId),
                  note: Value(
                    id == null ? 'Initial stock' : 'Product edit adjustment',
                  ),
                ),
              );
        }

        // 5. Write audit log for creation, price changes, or stock adjustment.
        if (previousProduct == null) {
          await _writeAudit(
            userId: userId,
            action: 'product.created',
            entityType: 'product',
            entityId: productId,
            details: 'name=$cleanName; sellPrice=$sellPrice',
            now: now,
          );
        } else if (previousProduct.sellPrice != sellPrice ||
            previousProduct.buyPrice != buyPrice) {
          await _writeAudit(
            userId: userId,
            action: 'product.price_changed',
            entityType: 'product',
            entityId: productId,
            details:
                'sell: ${previousProduct.sellPrice}->$sellPrice; buy: ${previousProduct.buyPrice}->$buyPrice',
            now: now,
          );
        }
        if (previousProduct != null && deltaMilli != 0) {
          await _writeAudit(
            userId: userId,
            action: 'stock.adjusted',
            entityType: 'product',
            entityId: productId,
            details: 'deltaMilli=$deltaMilli',
            now: now,
          );
        }

        final saved = await getProductById(productId);
        return ProductSaved(saved!);
      });
    } catch (error) {
      if (_isUniqueConstraintError(error)) {
        final byName = await findByName(cleanName, excludeProductId: id);
        if (byName != null) return DuplicateProductName(byName);
        for (final bc in normalizedBarcodes) {
          final byBc = await findByBarcode(bc.barcode);
          if (byBc != null && byBc.product.id != id) {
            return DuplicateProductBarcode(byBc, bc.barcode);
          }
        }
      }
      rethrow;
    }
  }

  Future<void> softDeleteProduct(String productId, {String? userId}) async {
    final now = utcNow();
    await _db.transaction(() async {
      await (_db.update(
        _db.products,
      )..where((t) => t.id.equals(productId))).write(
        ProductsCompanion(
          deletedAt: Value(now),
          isActive: const Value(false),
          updatedAt: Value(now),
          isSynced: const Value(false),
        ),
      );
      await (_db.update(
            _db.productBarcodes,
          )..where((t) => t.productId.equals(productId) & t.deletedAt.isNull()))
          .write(
            ProductBarcodesCompanion(
              deletedAt: Value(now),
              updatedAt: Value(now),
              isSynced: const Value(false),
            ),
          );
      await _writeAudit(
        userId: userId,
        action: 'product.deleted',
        entityType: 'product',
        entityId: productId,
        details: 'Soft deleted product',
        now: now,
      );
    });
  }

  // ---- Categories & Units ----

  Stream<List<Category>> watchCategories() {
    return (_db.select(_db.categories)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.normalizedName)]))
        .watch();
  }

  Future<List<Category>> getCategories() {
    return (_db.select(_db.categories)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.normalizedName)]))
        .get();
  }

  Future<CategorySaveResult> createCategory(String rawName) async {
    final clean = cleanProductName(rawName);
    final norm = normalizeProductName(rawName);
    final existing =
        await (_db.select(_db.categories)
              ..where(
                (t) => t.normalizedName.equals(norm) & t.deletedAt.isNull(),
              )
              ..limit(1))
            .getSingleOrNull();
    if (existing != null) {
      return DuplicateCategoryName(existing);
    }

    final now = utcNow();
    final id = _uuid.v4();
    await _db
        .into(_db.categories)
        .insert(
          CategoriesCompanion.insert(
            id: id,
            createdAt: now,
            updatedAt: now,
            name: clean,
            normalizedName: norm,
          ),
        );
    final created = await (_db.select(
      _db.categories,
    )..where((t) => t.id.equals(id))).getSingle();
    return CategorySaved(created);
  }

  Future<CategorySaveResult> renameCategory(String id, String rawName) async {
    final clean = cleanProductName(rawName);
    final norm = normalizeProductName(rawName);
    final existing =
        await (_db.select(_db.categories)
              ..where(
                (t) =>
                    t.normalizedName.equals(norm) &
                    t.deletedAt.isNull() &
                    t.id.isNotValue(id),
              )
              ..limit(1))
            .getSingleOrNull();
    if (existing != null) {
      return DuplicateCategoryName(existing);
    }

    final now = utcNow();
    await (_db.update(_db.categories)..where((t) => t.id.equals(id))).write(
      CategoriesCompanion(
        name: Value(clean),
        normalizedName: Value(norm),
        updatedAt: Value(now),
        isSynced: const Value(false),
      ),
    );
    final updated = await (_db.select(
      _db.categories,
    )..where((t) => t.id.equals(id))).getSingle();
    return CategorySaved(updated);
  }

  Future<void> softDeleteCategory(String id) async {
    final now = utcNow();
    await _db.transaction(() async {
      await (_db.update(
        _db.products,
      )..where((t) => t.categoryId.equals(id))).write(
        ProductsCompanion(
          categoryId: const Value(null),
          updatedAt: Value(now),
          isSynced: const Value(false),
        ),
      );
      await (_db.update(_db.categories)..where((t) => t.id.equals(id))).write(
        CategoriesCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
          isSynced: const Value(false),
        ),
      );
    });
  }

  Stream<List<Unit>> watchUnits() {
    return (_db.select(_db.units)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .watch();
  }

  Future<List<Unit>> getUnits() {
    return (_db.select(_db.units)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .get();
  }

  // ---- Bulk Price Edit ----

  Future<int> countBulkTargets(BulkPriceEditRequest request) async {
    final targets = await _findBulkTargetProducts(request);
    return targets.length;
  }

  Future<int> applyBulkPriceEdit(
    BulkPriceEditRequest request, {
    String? userId,
  }) async {
    final targets = await _findBulkTargetProducts(request);
    if (targets.isEmpty) return 0;

    final now = utcNow();
    await _db.transaction(() async {
      for (final product in targets) {
        final newSell = _computeNewPrice(
          product.sellPrice,
          isPercent: request.isPercent,
          signedValue: request.signedValue,
        );
        final newBuy = (request.includeBuyPrice && product.buyPrice != null)
            ? _computeNewPrice(
                product.buyPrice!,
                isPercent: request.isPercent,
                signedValue: request.signedValue,
              )
            : product.buyPrice;

        if (newSell == product.sellPrice && newBuy == product.buyPrice) {
          continue;
        }

        await (_db.update(
          _db.products,
        )..where((t) => t.id.equals(product.id))).write(
          ProductsCompanion(
            sellPrice: Value(newSell),
            buyPrice: Value(newBuy),
            updatedAt: Value(now),
            isSynced: const Value(false),
          ),
        );

        await _writeAudit(
          userId: userId,
          action: 'product.bulk_price_changed',
          entityType: 'product',
          entityId: product.id,
          details:
              'sell: ${product.sellPrice}->$newSell; buy: ${product.buyPrice}->$newBuy',
          now: now,
        );
      }
    });

    return targets.length;
  }

  int _computeNewPrice(
    int original, {
    required bool isPercent,
    required int signedValue,
  }) {
    if (isPercent) {
      return Money.applyPercentDelta(original, signedValue);
    }
    final next = original + signedValue;
    return next < 0 ? 0 : next;
  }

  Future<List<Product>> _findBulkTargetProducts(BulkPriceEditRequest request) {
    final query = _db.select(_db.products)
      ..where((t) {
        Expression<bool> expr = t.deletedAt.isNull() & t.isActive.equals(true);
        if (request.productIds != null && request.productIds!.isNotEmpty) {
          expr = expr & t.id.isIn(request.productIds!.toList());
        } else if (request.categoryId != null) {
          expr = expr & t.categoryId.equals(request.categoryId!);
        }
        return expr;
      });
    return query.get();
  }

  // ---- Duplicate Cleanup Tool (Admin) ----

  Future<List<DuplicateProductPair>> findSimilarProducts() async {
    final all = await getAllActiveProductsForExport();
    final pairs = <DuplicateProductPair>[];

    for (var i = 0; i < all.length; i++) {
      for (var j = i + 1; j < all.length; j++) {
        final a = all[i];
        final b = all[j];
        if (_areNamesSimilar(
          a.product.normalizedName,
          b.product.normalizedName,
        )) {
          pairs.add(DuplicateProductPair(first: a, second: b));
        }
      }
    }
    return pairs;
  }

  /// Merges [sourceProductId] into [targetProductId], transferring barcodes,
  /// sale items, and stock movements, then soft-deleting the source product.
  Future<void> mergeProducts({
    required String sourceProductId,
    required String targetProductId,
    String? userId,
  }) async {
    if (sourceProductId == targetProductId) {
      throw ArgumentError('Source and target product IDs must differ.');
    }

    final now = utcNow();
    await _db.transaction(() async {
      final source =
          await (_db.select(_db.products)
                ..where(
                  (t) => t.id.equals(sourceProductId) & t.deletedAt.isNull(),
                )
                ..limit(1))
              .getSingleOrNull();
      final target =
          await (_db.select(_db.products)
                ..where(
                  (t) => t.id.equals(targetProductId) & t.deletedAt.isNull(),
                )
                ..limit(1))
              .getSingleOrNull();
      if (source == null || target == null) {
        throw StateError('Both source and target products must exist.');
      }

      // 1. Move barcodes from source to target.
      await (_db.update(_db.productBarcodes)..where(
            (t) => t.productId.equals(sourceProductId) & t.deletedAt.isNull(),
          ))
          .write(
            ProductBarcodesCompanion(
              productId: Value(targetProductId),
              updatedAt: Value(now),
              isSynced: const Value(false),
            ),
          );

      // 2. Move stock movements from source to target.
      await (_db.update(_db.stockMovements)..where(
            (t) => t.productId.equals(sourceProductId) & t.deletedAt.isNull(),
          ))
          .write(
            StockMovementsCompanion(
              productId: Value(targetProductId),
              updatedAt: Value(now),
              isSynced: const Value(false),
            ),
          );

      // 3. Move sale_items safely respecting unique (sale_id, product_id).
      final sourceSaleItems =
          await (_db.select(_db.saleItems)..where(
                (t) =>
                    t.productId.equals(sourceProductId) & t.deletedAt.isNull(),
              ))
              .get();
      for (final sourceItem in sourceSaleItems) {
        final targetItem =
            await (_db.select(_db.saleItems)
                  ..where(
                    (t) =>
                        t.saleId.equals(sourceItem.saleId) &
                        t.productId.equals(targetProductId) &
                        t.deletedAt.isNull(),
                  )
                  ..limit(1))
                .getSingleOrNull();

        if (targetItem == null) {
          await (_db.update(
            _db.saleItems,
          )..where((t) => t.id.equals(sourceItem.id))).write(
            SaleItemsCompanion(
              productId: Value(targetProductId),
              updatedAt: Value(now),
              isSynced: const Value(false),
            ),
          );
        } else {
          await (_db.update(
            _db.saleItems,
          )..where((t) => t.id.equals(targetItem.id))).write(
            SaleItemsCompanion(
              quantityMilli: Value(
                targetItem.quantityMilli + sourceItem.quantityMilli,
              ),
              discountAmount: Value(
                targetItem.discountAmount + sourceItem.discountAmount,
              ),
              taxAmount: Value(targetItem.taxAmount + sourceItem.taxAmount),
              lineTotal: Value(targetItem.lineTotal + sourceItem.lineTotal),
              updatedAt: Value(now),
              isSynced: const Value(false),
            ),
          );
          await (_db.update(
            _db.saleItems,
          )..where((t) => t.id.equals(sourceItem.id))).write(
            SaleItemsCompanion(
              deletedAt: Value(now),
              updatedAt: Value(now),
              isSynced: const Value(false),
            ),
          );
        }
      }

      // 4. Soft-delete source product.
      await (_db.update(
        _db.products,
      )..where((t) => t.id.equals(sourceProductId))).write(
        ProductsCompanion(
          deletedAt: Value(now),
          isActive: const Value(false),
          updatedAt: Value(now),
          isSynced: const Value(false),
        ),
      );

      // 5. Audit log.
      await _writeAudit(
        userId: userId,
        action: 'product.merged',
        entityType: 'product',
        entityId: targetProductId,
        details:
            'Merged source=$sourceProductId (${source.name}) into ${target.name}',
        now: now,
      );
    });
  }

  // ---- Internal Helpers ----

  Future<int> _getCurrentStockMilli(String productId) async {
    final sumExp = _db.stockMovements.quantityChangeMilli.sum();
    final row =
        await (_db.selectOnly(_db.stockMovements)
              ..addColumns([sumExp])
              ..where(
                _db.stockMovements.productId.equals(productId) &
                    _db.stockMovements.deletedAt.isNull(),
              ))
            .getSingle();
    return row.read(sumExp) ?? 0;
  }

  Future<void> _writeAudit({
    required String? userId,
    required String action,
    required String entityType,
    required String entityId,
    required String details,
    required DateTime now,
  }) {
    return _db
        .into(_db.auditLogs)
        .insert(
          AuditLogsCompanion.insert(
            id: _uuid.v4(),
            createdAt: now,
            updatedAt: now,
            userId: Value(userId),
            action: action,
            entityType: entityType,
            entityId: entityId,
            details: Value(details),
          ),
        );
  }

  bool _isUniqueConstraintError(Object error) {
    final text = error.toString();
    return text.contains('UNIQUE constraint failed') || text.contains('2067');
  }

  String _escapeLike(String input) {
    return input
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
  }

  bool _areNamesSimilar(String a, String b) {
    if (a == b) return true;
    final compactA = a.replaceAll(' ', '');
    final compactB = b.replaceAll(' ', '');
    if (compactA == compactB) return true;

    final tokensA = a.split(' ').where((t) => t.isNotEmpty).toList()..sort();
    final tokensB = b.split(' ').where((t) => t.isNotEmpty).toList()..sort();
    if (tokensA.length > 1 &&
        tokensA.length == tokensB.length &&
        tokensA.join(' ') == tokensB.join(' ')) {
      return true;
    }

    if (a.length >= 5 && b.length >= 5) {
      final dist = _levenshtein(a, b);
      if (dist <= 2) return true;
    }
    return false;
  }

  int _levenshtein(String s, String t) {
    final m = s.length;
    final n = t.length;
    var prev = List<int>.generate(n + 1, (j) => j);
    var curr = List<int>.filled(n + 1, 0);

    for (var i = 1; i <= m; i++) {
      curr[0] = i;
      for (var j = 1; j <= n; j++) {
        final cost = s.codeUnitAt(i - 1) == t.codeUnitAt(j - 1) ? 0 : 1;
        final del = prev[j] + 1;
        final ins = curr[j - 1] + 1;
        final sub = prev[j - 1] + cost;
        var best = del < ins ? del : ins;
        if (sub < best) best = sub;
        curr[j] = best;
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }
    return prev[n];
  }
}
