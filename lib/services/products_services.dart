import '../models/api_response.dart';
import '../models/product.dart';
import 'http_service.dart';

Future<APIResponse> getProducts() async {
  final apiResponse = APIResponse();

  try {
    final response = await HttpService().getWithCache(
      '/products',
      cacheDuration: const Duration(minutes: 30),
    );

    if (response.statusCode == 200 && response.data is List) {
      final allProducts = (response.data as List<dynamic>)
          .map((item) => Product.fromJson(item as Map<String, dynamic>))
          .toList();

      apiResponse.data = allProducts
          .where((product) => product.isActive == true)
          .toList();
    } else {
      apiResponse.error = HttpService.extractErrorMessage(
        response.data,
        fallback: 'Erreur serveur',
      );
    }
  } on HttpServiceException catch (error) {
    apiResponse.error = error.message;
  }

  return apiResponse;
}

Future<APIResponse> createProduct(
  String name,
  double price,
  int? stock, {
  String? categoryId,
  bool? trackStock,
}) async {
  final apiResponse = APIResponse();

  try {
    final response = await HttpService().post(
      '/products',
      data: {
        'name': name,
        'price': price,
        if (stock != null) 'stock': stock,
        if (categoryId != null) 'categoryId': categoryId,
        'trackStock': trackStock ?? false,
      },
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      await HttpService.invalidateGetCache('/products');
      apiResponse.data = response.data;
    } else {
      apiResponse.error = HttpService.extractErrorMessage(
        response.data,
        fallback: 'Erreur serveur',
      );
    }
  } on HttpServiceException catch (error) {
    apiResponse.error = error.message;
  }

  return apiResponse;
}

Future<bool> updateProduct(Product product) async {
  try {
    final response = await HttpService().patch(
      '/products/${product.id}',
      data: {
        'name': product.name,
        'price': product.price,
        'stock': product.stock,
        if (product.categoryId != null) 'categoryId': product.categoryId,
        'trackStock': product.trackStock,
      },
    );

    if (response.statusCode == 200) {
      await HttpService.invalidateGetCache('/products');
    }

    return response.statusCode == 200;
  } on HttpServiceException {
    return false;
  }
}

Future<bool> archiveProduct(String productId) async {
  try {
    final response = await HttpService().patch('/products/$productId/archive');

    if (response.statusCode == 200) {
      await HttpService.invalidateGetCache('/products');
    }

    return response.statusCode == 200;
  } on HttpServiceException {
    return false;
  }
}

Future<APIResponse> getTopSellingProducts() async {
  final apiResponse = APIResponse();

  try {
    final response = await HttpService().get('/products/top-products');

    if (response.statusCode == 200) {
      apiResponse.data = response.data;
    } else {
      apiResponse.error = HttpService.extractErrorMessage(
        response.data,
        fallback: 'Erreur ${response.statusCode}',
      );
    }
  } on HttpServiceException catch (error) {
    apiResponse.error = error.message;
  }

  return apiResponse;
}

Future<int> getProductCount() async {
  try {
    final response = await HttpService().get('/products/count');

    if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
      final json = response.data as Map<String, dynamic>;
      return json['total'] as int? ?? 0;
    }
  } on HttpServiceException {
    return 0;
  }

  return 0;
}

Future<APIResponse> getStockSummary() async {
  final apiResponse = APIResponse();

  try {
    final response = await HttpService().get('/products/stock-summary');

    if (response.statusCode == 200) {
      apiResponse.data = response.data;
    } else {
      apiResponse.error = HttpService.extractErrorMessage(
        response.data,
        fallback: 'Erreur serveur',
      );
    }
  } on HttpServiceException catch (error) {
    apiResponse.error = error.message;
  }

  return apiResponse;
}

Future<APIResponse> getProfitabilityKPIs({
  String? branchId,
  String? from,
  String? to,
}) async {
  final apiResponse = APIResponse();

  try {
    final queryParameters = <String, dynamic>{};
    if (branchId != null) queryParameters['branchId'] = branchId;
    if (from != null) queryParameters['from'] = from;
    if (to != null) queryParameters['to'] = to;

    final response = await HttpService().get(
      '/products/profitability-kpis',
      queryParameters: queryParameters.isNotEmpty ? queryParameters : null,
    );

    if (response.statusCode == 200) {
      apiResponse.data = response.data;
    } else {
      apiResponse.error = HttpService.extractErrorMessage(
        response.data,
        fallback: 'Erreur serveur',
      );
    }
  } on HttpServiceException catch (error) {
    apiResponse.error = error.message;
  }

  return apiResponse;
}

Future<APIResponse> getProductProfitability({
  String? branchId,
  int limit = 20,
}) async {
  final apiResponse = APIResponse();

  try {
    final queryParameters = <String, dynamic>{'limit': limit};
    if (branchId != null) queryParameters['branchId'] = branchId;

    final response = await HttpService().get(
      '/products/product-profitability',
      queryParameters: queryParameters,
    );

    if (response.statusCode == 200) {
      apiResponse.data = response.data;
    } else {
      apiResponse.error = HttpService.extractErrorMessage(
        response.data,
        fallback: 'Erreur serveur',
      );
    }
  } on HttpServiceException catch (error) {
    apiResponse.error = error.message;
  }

  return apiResponse;
}
