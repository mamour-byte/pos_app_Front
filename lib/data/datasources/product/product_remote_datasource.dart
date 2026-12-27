import '../../../core/config/api_config.dart';
import '../../../core/error/exceptions.dart';
import '../../../services/http_service.dart';
import '../../models/product_model.dart';

class ProductRemoteDataSource {
  final HttpService _http;

  ProductRemoteDataSource(this._http);

  Future<List<ProductModel>> getProducts() async {
    final response = await _http.get(ApiEndpoints.products);
    _assertSuccess(response.statusCode, response.data);
    return (response.data as List<dynamic>)
        .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ProductModel> getProductById(String id) async {
    final response = await _http.get(ApiEndpoints.product(id));
    _assertSuccess(response.statusCode, response.data);
    return ProductModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<ProductModel> createProduct({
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
    final response = await _http.post(
      ApiEndpoints.products,
      data: {
        'name': name,
        'price': price,
        if (costPrice != null) 'costPrice': costPrice,
        'stock': stock ?? 0,
        'trackStock': trackStock ?? false,
        if (sku != null) 'sku': sku,
        if (barcode != null) 'barcode': barcode,
        if (branchId != null) 'branchId': branchId,
        if (categoryId != null) 'categoryId': categoryId,
      },
    );
    _assertSuccess(response.statusCode, response.data);
    return ProductModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<ProductModel> updateProduct(
    String id,
    Map<String, dynamic> fields,
  ) async {
    final response = await _http.patch(ApiEndpoints.product(id), data: fields);
    _assertSuccess(response.statusCode, response.data);
    return ProductModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> archiveProduct(String id) async {
    final response = await _http.patch(ApiEndpoints.archiveProduct(id));
    _assertSuccess(response.statusCode, response.data);
  }

  Future<List<TopProductModel>> getTopProducts() async {
    final response = await _http.get(ApiEndpoints.topProducts);
    _assertSuccess(response.statusCode, response.data);
    return (response.data as List<dynamic>)
        .map((e) => TopProductModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<int> getProductCount() async {
    final response = await _http.get(ApiEndpoints.productCount);
    _assertSuccess(response.statusCode, response.data);
    return (response.data as Map<String, dynamic>)['total'] as int;
  }

  Future<void> adjustStock({
    required String productId,
    required String branchId,
    required int quantity,
    required String type,
    String? description,
  }) async {
    final response = await _http.post(
      ApiEndpoints.adjustStock(productId),
      data: {
        'branchId': branchId,
        'quantity': quantity,
        'type': type,
        if (description != null) 'description': description,
      },
    );
    _assertSuccess(response.statusCode, response.data);
  }

  Future<List<Map<String, dynamic>>> getStockMovements(
    String productId, {
    String? branchId,
  }) async {
    final response = await _http.get(
      ApiEndpoints.stockMovements(productId),
      queryParameters: branchId != null ? {'branchId': branchId} : null,
    );
    _assertSuccess(response.statusCode, response.data);
    return (response.data as List<dynamic>).cast<Map<String, dynamic>>();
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
        throw ResourceException.notFound('Produit');
      case 400:
        throw ValidationException(message, statusCode: 400);
      default:
        throw NetworkException.serverError(
          statusCode: statusCode,
          message: message,
        );
    }
  }
}
