part of '../app_database.dart';

extension ProductDao on AppDatabase {
  Future<void> cacheProducts(List<ProductsCompanion> rows) async {
    await batch((b) {
      b.deleteWhere(products, (_) => const Constant(true));
      b.insertAllOnConflictUpdate(products, rows);
    });
  }

  Future<void> cacheCategories(List<ProductCategoriesCompanion> rows) async {
    await batch((b) {
      b.deleteWhere(productCategories, (_) => const Constant(true));
      b.insertAllOnConflictUpdate(productCategories, rows);
    });
  }

  // Cache des stocks — appelé après GET /products
  Future<void> cacheStocks(List<ProductStocksCompanion> rows) async {
    await batch((b) {
      b.deleteWhere(productStocks, (_) => const Constant(true));
      b.insertAllOnConflictUpdate(productStocks, rows);
    });
  }

  // Décrémente le stock localement après une vente offline
  Future<void> decrementStock(
    String productId,
    String branchId,
    int quantity,
  ) async {
    final current = await _currentStock(productId, branchId);
    print(
      '[DEBUG] ProductDao.decrementStock: id=$productId, branch=$branchId, current=$current, decrement=$quantity',
    );
    await (update(productStocks)..where(
          (s) => s.productId.equals(productId) & s.branchId.equals(branchId),
        ))
        .write(
          ProductStocksCompanion(
            stock: Value(current - quantity),
            updatedAt: Value(DateTime.now()),
          ),
        );
  }

  Future<int> _currentStock(String productId, String branchId) async {
    final row =
        await (select(productStocks)..where(
              (s) =>
                  s.productId.equals(productId) & s.branchId.equals(branchId),
            ))
            .getSingleOrNull();
    return row?.stock ?? 0;
  }

  Future<int> getStock(String productId, String branchId) =>
      _currentStock(productId, branchId);

  // Vérifie si on peut vendre (stock local)
  Future<bool> canSell(String productId, String branchId, int quantity) async {
    final stock = await _currentStock(productId, branchId);
    return stock >= quantity;
  }

  Future<List<Product>> getActiveProducts({String? categoryId}) {
    final query = select(products)..where((p) => p.isActive.equals(true));
    if (categoryId == 'none') {
      query.where((p) => p.categoryId.isNull());
    } else if (categoryId != null) {
      query.where((p) => p.categoryId.equals(categoryId));
    }
    return query.get();
  }

  Stream<List<Product>> watchProducts({String? categoryId}) {
    final query = select(products)..where((p) => p.isActive.equals(true));
    if (categoryId == 'none') {
      query.where((p) => p.categoryId.isNull());
    } else if (categoryId != null) {
      query.where((p) => p.categoryId.equals(categoryId));
    }
    return query.watch();
  }

  Stream<List<ProductCategory>> watchCategories() => (select(
    productCategories,
  )..orderBy([(c) => OrderingTerm.asc(c.name)])).watch();

  // Insérer un stock initial pour un produit
  Future<void> insertInitialStock(
    String productId,
    String branchId,
    int stock,
  ) async {
    await into(productStocks).insertOnConflictUpdate(
      ProductStocksCompanion.insert(
        productId: productId,
        branchId: branchId,
        stock: Value(stock),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }
}
