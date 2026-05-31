import '../../../core/config/api_config.dart';
import '../../../core/error/exceptions.dart';
import '../../../services/http_service.dart';
import '../../models/sale_model.dart';

class SaleRemoteDataSource {
  final HttpService _http;

  SaleRemoteDataSource(this._http);

  Future<List<SaleModel>> getSales({
    int page = 1,
    int limit = 20,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final response = await _http.get(
      ApiEndpoints.sales,
      queryParameters: {
        'page': page,
        'limit': limit,
        if (startDate != null) 'startDate': startDate.toIso8601String(),
        if (endDate != null) 'endDate': endDate.toIso8601String(),
      },
    );
    _assertSuccess(response.statusCode, response.data);
    final data = response.data as Map<String, dynamic>;
    return (data['data'] as List<dynamic>)
        .map((e) => SaleModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<SaleModel> getSaleById(String id) async {
    final response = await _http.get(ApiEndpoints.sale(id));
    _assertSuccess(response.statusCode, response.data);
    return SaleModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<SaleModel> createSale({
    required List<SaleItemModel> items,
    required String paymentMethod,
    String? branchId,
    String? offlineId,
  }) async {
    final response = await _http.post(
      ApiEndpoints.sales,
      data: {
        'products': items.map((e) => e.toJson()).toList(),
        'paymentMethod': paymentMethod,
        if (branchId != null) 'branchId': branchId,
        if (offlineId != null) 'offlineId': offlineId,
      },
    );
    _assertSuccess(response.statusCode, response.data);
    return SaleModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<SaleModel>> syncOfflineSales(
      List<Map<String, dynamic>> sales) async {
    final response = await _http.post(
      ApiEndpoints.salesSync,
      data: {'sales': sales},
    );
    _assertSuccess(response.statusCode, response.data);
    return (response.data as List<dynamic>)
        .map((e) => SaleModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Map<String, dynamic>> getTodayTotal() async {
    final response = await _http.get(ApiEndpoints.salesTodayTotal);
    _assertSuccess(response.statusCode, response.data);
    return response.data as Map<String, dynamic>;
  }

  Future<double> getMonthlyTotal() async {
    final response = await _http.get(ApiEndpoints.salesMonthlyTotal);
    _assertSuccess(response.statusCode, response.data);
    return ((response.data as Map<String, dynamic>)['total'] as num).toDouble();
  }

  Future<List<Map<String, dynamic>>> getWeeklySummary() async {
    final response = await _http.get(ApiEndpoints.salesWeeklySummary);
    _assertSuccess(response.statusCode, response.data);
    return (response.data as List<dynamic>).cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> getMonthlyRevenueSummary() async {
    final response = await _http.get(ApiEndpoints.salesMonthlyRevenue);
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
        throw ResourceException.notFound('Vente');
      case 400:
        throw ValidationException(message, statusCode: 400);
      case 402:
        throw NetworkException.serverError(
            statusCode: 402, message: 'Abonnement requis');
      default:
        throw NetworkException.serverError(statusCode: statusCode, message: message);
    }
  }
}
