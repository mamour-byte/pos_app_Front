import '../../../core/error/failures.dart';
import '../../../core/utils/either.dart';
import '../../entities/product_category.dart';
import '../../repositories/product_category_repository.dart';

class GetCategories {
  final ProductCategoryRepository repository;

  GetCategories(this.repository);

  Future<Either<Failure, List<ProductCategory>>> call() {
    return repository.getCategories();
  }
}
