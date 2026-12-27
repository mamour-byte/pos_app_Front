import '../models/api_response.dart';
import '../models/product.dart';
import '../models/sale.dart' hide Product;
import '../models/saleData.dart';
import 'http_service.dart';

class AuthenticationException implements Exception {
  final String message;

  AuthenticationException(this.message);

  @override
  String toString() => 'AuthenticationException: $message';
}

class NetworkException implements Exception {
  final String message;

  NetworkException(this.message);

  @override
  String toString() => 'NetworkException: $message';
}

class ApiException implements Exception {
  final String message;

  ApiException(this.message);

  @override
  String toString() => 'ApiException: $message';
}

Future<List<Sale>> fetchSales() async {
  try {
    final response = await HttpService().get('/sales');

    switch (response.statusCode) {
      case 200:
        final data = response.data;
        final List<dynamic> salesList;
        if (data is List) {
          salesList = data;
        } else if (data is Map<String, dynamic> && data['data'] is List) {
          salesList = data['data'] as List<dynamic>;
        } else {
          throw ApiException(
            'Erreur de format JSON : liste de ventes attendue.',
          );
        }

        final sales = salesList
            .map((json) => Sale.fromJson(json as Map<String, dynamic>))
            .toList();

        sales.sort((a, b) => b.date.compareTo(a.date));
        return sales;
      case 401:
        throw AuthenticationException(
          'Session expirée. Veuillez vous reconnecter.',
        );
      default:
        throw ApiException(
          HttpService.extractErrorMessage(
            response.data,
            fallback: 'Erreur ${response.statusCode}',
          ),
        );
    }
  } on HttpServiceException catch (error) {
    throw NetworkException(error.message);
  }
}

Future<bool> submitSale(List<Product> cartItems) async {
  final products = cartItems
      .map(
        (item) => {
          'productId': item.id,
          'quantity': item.quantity,
          'price': item.price,
        },
      )
      .toList();

  try {
    final response = await HttpService().post(
      '/sales',
      data: {'products': products},
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return true;
    }

    if (response.statusCode == 401) {
      throw AuthenticationException('Non autorisé à enregistrer la vente.');
    }

    throw ApiException(
      HttpService.extractErrorMessage(
        response.data,
        fallback: 'Erreur lors de la soumission.',
      ),
    );
  } on HttpServiceException catch (error) {
    throw NetworkException(error.message);
  }
}

Future<SalesData> getTodayTotalRevenue() async {
  try {
    final response = await HttpService().get('/sales/today-total');

    switch (response.statusCode) {
      case 200:
        final data = response.data;
        if (data == null) {
          return SalesData(total: 0.0, count: 0);
        }
        if (data is! Map<String, dynamic>) {
          throw ApiException("Erreur de format JSON (Today).");
        }
        return SalesData.fromJson(data);
      case 404:
        return SalesData(total: 0.0, count: 0);
      case 401:
        throw AuthenticationException(
          'Non autorisé (Today). Token invalide ou expiré.',
        );
      default:
        throw ApiException(
          HttpService.extractErrorMessage(
            response.data,
            fallback: 'Erreur serveur (Today) ${response.statusCode}',
          ),
        );
    }
  } on HttpServiceException catch (error) {
    throw NetworkException(error.message);
  }
}

Future<SalesData> getMonthlyTotalRevenue() async {
  try {
    final response = await HttpService().get('/sales/monthly-total');

    switch (response.statusCode) {
      case 200:
        final data = response.data;
        if (data == null) {
          return SalesData(total: 0.0, count: 0);
        }
        if (data is! Map<String, dynamic>) {
          throw ApiException('Erreur de format JSON (Month).');
        }
        return SalesData.fromJson(data);
      case 404:
        return SalesData(total: 0.0, count: 0);
      case 401:
        throw AuthenticationException(
          'Non autorisé (Month). Token invalide ou expiré.',
        );
      default:
        throw ApiException(
          HttpService.extractErrorMessage(
            response.data,
            fallback: 'Erreur serveur (Month) ${response.statusCode}',
          ),
        );
    }
  } on HttpServiceException catch (error) {
    throw NetworkException(error.message);
  }
}

Future<APIResponse> getWeeklySalesSummary() async {
  final apiResponse = APIResponse();

  try {
    final response = await HttpService().get('/sales/weekly-summary');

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

Future<APIResponse> getMonthlyRevenueSummary() async {
  final apiResponse = APIResponse();

  try {
    final response = await HttpService().get('/sales/monthly-revenue-summary');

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

Future<APIResponse> getMarginSummary() async {
  final apiResponse = APIResponse();

  try {
    final response = await HttpService().get('/sales/margin-summary');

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
