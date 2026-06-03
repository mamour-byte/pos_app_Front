import '../../../core/error/exceptions.dart';
import '../../../core/error/failures.dart';
import '../../../core/utils/either.dart';
import '../../../domain/entities/product_category.dart';
import '../../../domain/repositories/product_category_repository.dart';
import '../../datasources/product_category/product_category_remote_datasource.dart';

class ProductCategoryRepositoryImpl implements ProductCategoryRepository {
  final ProductCategoryRemoteDataSource _remote;

  ProductCategoryRepositoryImpl(this._remote);

  @override
  Future<Either<Failure, List<ProductCategory>>> getCategories() async {
    try {
      final models = await _remote.getCategories();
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
  Future<Either<Failure, ProductCategory>> createCategory(String name) async {
    try {
      final model = await _remote.createCategory(name);
      return Either.right(model.toEntity());
    } on ValidationException catch (e) {
      return Either.left(ValidationFailure(e.message, statusCode: e.statusCode));
    } on AuthException catch (e) {
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      return Either.left(NetworkFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Either.left(UnknownFailure('$e'));
    }
  }

  @override
  Future<Either<Failure, ProductCategory>> updateCategory(String id, String name) async {
    try {
      final model = await _remote.updateCategory(id, name);
      return Either.right(model.toEntity());
    } on ValidationException catch (e) {
      return Either.left(ValidationFailure(e.message, statusCode: e.statusCode));
    } on AuthException catch (e) {
      return Either.left(AuthFailure(e.message, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      return Either.left(NetworkFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Either.left(UnknownFailure('$e'));
    }
  }

  @override
  Future<Either<Failure, void>> deleteCategory(String id) async {
    try {
      await _remote.deleteCategory(id);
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
}
