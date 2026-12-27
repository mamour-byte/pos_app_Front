import '../../../core/error/exceptions.dart';
import '../../../core/error/failures.dart';
import '../../../core/utils/either.dart';
import '../../../domain/entities/product.dart';
import '../../../domain/repositories/product_repository.dart';
import '../../datasources/product/product_remote_datasource.dart';

class ProductRepositoryImpl implements ProductRepository {
  final ProductRemoteDataSource _remote;

  ProductRepositoryImpl(this._remote);

  @override
  Future<Either<Failure, List<Product>>> getProducts({
    int page = 1,
    int limit = 20,
    String? search,
    bool? isActive,
  }) async {
    try {
      final models = await _remote.getProducts();
      return Either.right(models.map((e) => e.toEntity()).toList());
    } on AuthException catch (e) {
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      return Either.left(NetworkFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Either.left(UnknownFailure('$e'));
    }
  }

  @override
  Future<Either<Failure, Product>> getProductById(String id) async {
    try {
      final model = await _remote.getProductById(id);
      return Either.right(model.toEntity());
    } on ResourceException catch (e) {
      return Either.left(ResourceFailure(e.message, statusCode: e.statusCode));
    } on AuthException catch (e) {
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      return Either.left(NetworkFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Either.left(UnknownFailure('$e'));
    }
  }

  @override
  Future<Either<Failure, Product>> createProduct({
    required String name,
    required double price,
    double? costPrice,
    int? stock,
    String? sku,
    String? barcode,
    String? branchId,
    String? categoryId,
    bool? trackStock,
  }) async {
    try {
      final model = await _remote.createProduct(
        name: name,
        price: price,
        costPrice: costPrice,
        stock: stock,
        sku: sku,
        barcode: barcode,
        branchId: branchId,
        categoryId: categoryId,
        trackStock: trackStock,
      );
      return Either.right(model.toEntity());
    } on ValidationException catch (e) {
      return Either.left(
        ValidationFailure(e.message, statusCode: e.statusCode),
      );
    } on AuthException catch (e) {
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      return Either.left(NetworkFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Either.left(UnknownFailure('$e'));
    }
  }

  @override
  Future<Either<Failure, Product>> updateProduct(Product product) async {
    try {
      final model = await _remote.updateProduct(product.id, {
        'name': product.name,
        'price': product.price,
        'stock': product.stock,
        if (product.sku != null) 'sku': product.sku,
        if (product.barcode != null) 'barcode': product.barcode,
        if (product.categoryId != null) 'categoryId': product.categoryId,
        'trackStock': product.trackStock,
      });
      return Either.right(model.toEntity());
    } on ResourceException catch (e) {
      return Either.left(ResourceFailure(e.message, statusCode: e.statusCode));
    } on ValidationException catch (e) {
      return Either.left(
        ValidationFailure(e.message, statusCode: e.statusCode),
      );
    } on AuthException catch (e) {
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      return Either.left(NetworkFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Either.left(UnknownFailure('$e'));
    }
  }

  @override
  Future<Either<Failure, void>> archiveProduct(String productId) async {
    try {
      await _remote.archiveProduct(productId);
      return Either.right(null);
    } on ResourceException catch (e) {
      return Either.left(ResourceFailure(e.message, statusCode: e.statusCode));
    } on AuthException catch (e) {
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      return Either.left(NetworkFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Either.left(UnknownFailure('$e'));
    }
  }

  @override
  Future<Either<Failure, List<Product>>> getTopSellingProducts({
    int limit = 10,
  }) async {
    try {
      final tops = await _remote.getTopProducts();
      // L'API retourne productId/name/totalSold — on construit des entités légères
      return Either.right(
        tops
            .map(
              (t) => Product(
                id: t.productId,
                name: t.name,
                price: 0,
                stock: 0,
                companyId: '',
              ),
            )
            .toList(),
      );
    } on AuthException catch (e) {
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      return Either.left(NetworkFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Either.left(UnknownFailure('$e'));
    }
  }

  @override
  Future<Either<Failure, int>> getProductCount() async {
    try {
      final count = await _remote.getProductCount();
      return Either.right(count);
    } on AuthException catch (e) {
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      return Either.left(NetworkFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Either.left(UnknownFailure('$e'));
    }
  }

  @override
  Future<Either<Failure, void>> adjustStock({
    required String productId,
    required String branchId,
    required int quantity,
    required String type,
    String? description,
  }) async {
    try {
      await _remote.adjustStock(
        productId: productId,
        branchId: branchId,
        quantity: quantity,
        type: type,
        description: description,
      );
      return Either.right(null);
    } on ValidationException catch (e) {
      return Either.left(
        ValidationFailure(e.message, statusCode: e.statusCode),
      );
    } on AuthException catch (e) {
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      return Either.left(NetworkFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Either.left(UnknownFailure('$e'));
    }
  }

  @override
  Future<Either<Failure, List<Map<String, dynamic>>>> getStockMovements(
    String productId, {
    String? branchId,
  }) async {
    try {
      final movements = await _remote.getStockMovements(
        productId,
        branchId: branchId,
      );
      return Either.right(movements);
    } on AuthException catch (e) {
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      return Either.left(NetworkFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Either.left(UnknownFailure('$e'));
    }
  }
}
