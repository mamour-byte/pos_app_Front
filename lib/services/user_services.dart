import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constant.dart';
import '../models/api_response.dart';
import '../models/dashboard_summary.dart';
import '../models/saleData.dart';
import '../models/user.dart';
import 'auth_storage.dart';
import 'http_service.dart';
import 'sale_service.dart';

Future<APIResponse> login(String email, String password) async {
  final apiResponse = APIResponse();

  try {
    final response = await HttpService().post(
      '/auth/login',
      data: {
        'email': email,
        'password': password,
      },
      options: Options(
        contentType: Headers.formUrlEncodedContentType,
      ),
    );

    switch (response.statusCode) {
      case 200:
      case 201:
        final data = response.data;
        if (data is Map<String, dynamic>) {
          final user = User.fromJson(data);
          apiResponse.data = user;

          final prefs = await SharedPreferences.getInstance();
          if (user.token != null && user.token!.isNotEmpty) {
            await AuthStorage.setToken(user.token!);
          }
          if (user.id != null && user.id!.isNotEmpty) {
            await prefs.setString('UserId', user.id!);
          }
        } else {
          apiResponse.error = somethingWentWrong;
        }
        break;
      case 422:
      case 403:
        apiResponse.error = HttpService.extractErrorMessage(response.data);
        break;
      default:
        apiResponse.error = HttpService.extractErrorMessage(
          response.data,
          fallback: somethingWentWrong,
        );
        break;
    }
  } on HttpServiceException catch (error) {
    apiResponse.error = error.message;
  }

  return apiResponse;
}

Future<APIResponse> registerUser({
  required String name,
  required String email,
  required String password,
  required String companyName,
  required String companyEmail,
  required String companyAddress,
  required String companyPhone,
  required bool acceptedTerms,
}) async {
  final apiResponse = APIResponse();

  try {
    final response = await HttpService().post(
      '/auth/register',
      data: {
        'name': name,
        'email': email,
        'password': password,
        'companyName': companyName,
        'companyEmail': companyEmail,
        'companyAddress': companyAddress,
        'companyPhone': companyPhone,
        'acceptedTerms': acceptedTerms,
      },
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      apiResponse.data = response.data;

      final data = response.data;
      if (data is Map<String, dynamic>) {
        final token = data['access_token'] ?? data['token'];
        final user = data['user'];

        if (token is String && token.isNotEmpty) {
          await AuthStorage.setToken(token);
        }

        final prefs = await SharedPreferences.getInstance();
        if (user is Map<String, dynamic> && user['id'] is String) {
          await prefs.setString('UserId', user['id'] as String);
        }
      }
    } else {
      apiResponse.error = HttpService.extractErrorMessage(
        response.data,
        fallback: "Erreur d'inscription",
      );
    }
  } on HttpServiceException catch (error) {
    apiResponse.error = error.message;
  }

  return apiResponse;
}

Future<APIResponse> getUserDetail() async {
  final apiResponse = APIResponse();

  try {
    final response = await HttpService().get('/auth/me');

    if (response.statusCode == 200) {
      final data = response.data;
      if (data is Map<String, dynamic>) {
        apiResponse.data = User.fromJsonWithoutToken(data);
      } else {
        apiResponse.error = "Réponse JSON inattendue";
      }
    } else {
      apiResponse.error = HttpService.extractErrorMessage(
        response.data,
        fallback: somethingWentWrong,
      );
    }
  } on HttpServiceException catch (error) {
    apiResponse.error = error.message;
  }

  return apiResponse;
}

Future<String> getToken() async {
  return (await AuthStorage.getToken()) ?? '';
}

Future<String> getId() async {
  final pref = await SharedPreferences.getInstance();
  return pref.getString('UserId') ?? '';
}

Future<bool> logout() async {
  await AuthStorage.clearSession();
  return true;
}

Future<APIResponse> getDashboardSummary() async {
  final apiResponse = APIResponse();

  try {
    final results = await Future.wait([
      getUserDetail(),
      getTodayTotalRevenue(),
      getMonthlyTotalRevenue(),
    ]);

    final userResponse = results[0] as APIResponse;
    final todayData = results[1] as SalesData;
    final monthlyData = results[2] as SalesData;

    if (userResponse.error != null) {
      apiResponse.error = userResponse.error;
      return apiResponse;
    }

    final user = userResponse.data;
    if (user is! User) {
      apiResponse.error = "Reponse utilisateur inattendue";
      return apiResponse;
    }

    apiResponse.data = DashboardSummary(
      user: user,
      today: todayData,
      monthly: monthlyData,
    );
  } catch (error) {
    apiResponse.error = error.toString();
  }

  return apiResponse;
}

Future<bool> updateUserProfile({
  required String name,
  required String email,
  required String companyName,
  required String companyAddress,
}) async {
  final token = await AuthStorage.getToken();
  if (token == null || token.isEmpty) return false;

  try {
    final response = await HttpService().patch(
      '/auth/update',
      data: {
        'name': name,
        'email': email,
        'companyName': companyName,
        'companyAddress': companyAddress,
      },
    );

    return response.statusCode == 200;
  } on HttpServiceException {
    return false;
  }
}
