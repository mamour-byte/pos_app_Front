import '../../../core/config/api_config.dart';
import '../../../core/error/exceptions.dart';
import '../../../services/http_service.dart';
import '../../models/product_category_model.dart';

class ProductCategoryRemoteDataSource {
  final HttpService _http;

  ProductCategoryRemoteDataSource(this._http);

  Future<List<ProductCategoryModel>> getCategories() async {
    final response = await _http.get(ApiEndpoints.productCategories);
    _assertSuccess(response.statusCode, response.data);
    return (response.data as List<dynamic>)
        .map((e) => ProductCategoryModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ProductCategoryModel> createCategory(String name) async {
    final response = await _http.post(
      ApiEndpoints.productCategories,
      data: {'name': name},
    );
    _assertSuccess(response.statusCode, response.data);
    return ProductCategoryModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<ProductCategoryModel> updateCategory(String id, String name) async {
    final response = await _http.patch(
      ApiEndpoints.productCategory(id),
      data: {'name': name},
    );
    _assertSuccess(response.statusCode, response.data);
    return ProductCategoryModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> deleteCategory(String id) async {
    final response = await _http.delete(ApiEndpoints.productCategory(id));
    _assertSuccess(response.statusCode, response.data);
  }

  void _assertSuccess(int? statusCode, dynamic data) {
    if (HttpService.isSuccessStatus(statusCode)) return;
    final message = HttpService.extractErrorMessage(data);
    switch (statusCode) {
      case 401:
        throw AuthException.unauthorized();
      case 403:
        throw AuthException.forbidden();
      case 404:
        throw ResourceException.notFound('Catégorie');
      case 400:
        throw ValidationException(message, statusCode: 400);
      default:
        throw NetworkException.serverError(statusCode: statusCode, message: message);
    }
  }
}
